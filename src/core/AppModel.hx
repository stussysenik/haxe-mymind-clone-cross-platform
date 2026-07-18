package core;

import core.Api;
import core.Filters;
import core.Model;
import core.Storage;
import tink.core.Promise;
import tink.pure.List;

enum Route {
  Feed;
  Serendipity;
  Archive;
  Trash;
  Settings;
  Detail(id:String);
  Signin;
  Signup;
}

typedef Toast = {
  final message:String;
  final ?undo:Void->Void;
}

/**
  The single source of truth. Every view observes this and calls transitions;
  no view holds state of its own. Compiles and runs headless — nothing here
  touches the DOM.
**/
class AppModel implements coconut.data.Model {
  @:constant var http:Http;
  @:constant var storage:Storage;
  @:constant var baseUrl:String;

  @:observable var auth:AuthState = SignedOut;
  @:observable var route:Route = Feed;
  @:observable var cards:List<Card> = @byDefault [];
  @:observable var total:Int = 0;
  /** Starts true so the first paint is the skeleton, never a false empty-hero;
      every load/failure path settles it. */
  @:observable var loading:Bool = true;
  @:observable var error:Null<String> = null;
  @:observable var filter:Filter = Filters.none;
  @:observable var query:String = '';
  @:observable var searchResult:Null<SearchResult> = null;
  @:observable var spaces:List<Space> = @byDefault [];
  @:observable var toast:Null<Toast> = null;
  @:observable var addOpen:Bool = false;
  @:observable var dark:Bool = false;

  /** The card the overlay is reading. Separate from `cards` because a deep
      link opens a card the feed has never seen. */
  @:observable var detail:Null<Card> = null;
  @:observable var detailLoading:Bool = false;
  @:observable var detailError:Null<String> = null;

  /** Cards the backend thinks are adjacent to the open one. */
  @:observable var similar:List<Card> = @byDefault [];

  /** Serendipity's dealt deck and where you are in it. Held apart from
      `cards` so paging the feed never disturbs the run you are on. */
  @:observable var deck:List<Card> = @byDefault [];
  @:observable var deckAt:Int = 0;

  /** The list route the overlay was opened from, so closing it goes back
      where you were rather than always to the feed. */
  @:observable var listRoute:Route = Feed;

  /** Cards captured this session — the only ones worth polling for
      enrichment, so a big corpus never turns into a polling storm. */
  @:observable var watched:List<String> = @byDefault [];

  public var api(get, never):Api;

  function get_api():Api
    return new Api(baseUrl, http, switch auth {
      case SignedIn(token): token;
      default: null;
    });

  public var isGuest(get, never):Bool;

  function get_isGuest():Bool
    return auth.match(Guest);

  public var signedIn(get, never):Bool;

  function get_signedIn():Bool
    return auth.match(SignedIn(_));

  // --- session ---

  /** Restores a persisted session and theme at boot. */
  @:transition function restore() {
    var token = storage.get(TOKEN_KEY);
    return {
      auth: token != null ? SignedIn(token) : SignedOut,
      dark: storage.get(THEME_KEY) == 'dark',
      spaces: readSpaces()
    };
  }

  @:transition function signIn(email:String, password:String) {
    return authenticate(api.signin(email, password));
  }

  @:transition function signUp(email:String, password:String) {
    return authenticate(api.signup(email, password));
  }

  @:transition function continueAsGuest() {
    return {auth: Guest, route: Feed, loading: true};
  }

  @:transition function signOut() {
    storage.remove(TOKEN_KEY);
    return {auth: SignedOut, cards: noCards, total: 0, route: Signin, watched: noIds};
  }

  /** A 401 anywhere drops the session rather than leaving a dead token. */
  @:transition function expireSession() {
    storage.remove(TOKEN_KEY);
    return {auth: SessionExpired, cards: noCards, total: 0, route: Signin};
  }

  function authenticate(attempt:Promise<String>):Promise<Dynamic> {
    return attempt.next(token -> {
      storage.set(TOKEN_KEY, token);
      return {auth: SignedIn(token), route: Feed, error: null, loading: true};
    }).tryRecover(e -> Promise.resolve(({error: friendly(e)} : Dynamic)));
  }

  // --- feed ---

  @:transition function load(?view:View) {
    var v = view != null ? view : viewForRoute(route);
    return fetchPage(v, 0).next(page -> Promise.resolve(({
      cards: page.cards,
      total: page.total,
      loading: false,
      error: null
    } : Dynamic))).tryRecover(failure);
  }

  @:transition function loadMore() {
    if (loading || cards.length >= total) return Promise.resolve(({} : Dynamic));
    var existing = cards;
    return fetchPage(viewForRoute(route), existing.length)
      .next(page -> Promise.resolve(({
        cards: existing.concat(page.cards),
        total: page.total,
        loading: false
      } : Dynamic)))
      .tryRecover(failure);
  }

  function fetchPage(view:View, offset:Int):Promise<CardPage> {
    var q:CardQuery = {
      view: view,
      type: filter.type,
      tag: switch filter.tags.first() {
        case Some(t): t;
        case None: null;
      },
      limit: PAGE_SIZE,
      offset: offset
    };
    return isGuest ? api.publicFeed(PAGE_SIZE, offset) : api.cards(q);
  }

  // --- filtering & search ---

  @:transition function setFilter(f:Filter) {
    return {filter: f, cards: noCards, loading: true};
  }

  @:transition function toggleTag(tag:String) {
    return {filter: Filters.withTagToggled(filter, tag), cards: noCards, loading: true};
  }

  @:transition function setType(?type:CardType) {
    return {filter: Filters.withType(filter, type), cards: noCards, loading: true};
  }

  @:transition function clearFilter() {
    return {filter: Filters.none, cards: noCards, loading: true};
  }

  /** The one-call surface the filter bar uses: flip the filter (synchronous,
      skeleton shows) and refetch the page the server now describes. */
  public function applyType(?type:CardType):Void {
    setType(type);
    load();
  }

  public function applyTagToggle(tag:String):Void {
    toggleTag(tag);
    load();
  }

  public function applyClearFilter():Void {
    clearFilter();
    load();
  }

  public function applySpace(id:String):Void {
    openSpace(id);
    load();
  }

  @:transition function setQuery(q:String) {
    return q == '' ? {query: '', searchResult: null} : {query: q, searchResult: searchResult};
  }

  @:transition function runSearch(q:String) {
    if (q == '') return Promise.resolve(({query: '', searchResult: null} : Dynamic));
    var search = isGuest ? api.publicSearch(q) : api.search(q);
    return search.next(r -> Promise.resolve(({query: q, searchResult: r, error: null} : Dynamic))).tryRecover(failure);
  }

  // --- capture ---

  @:transition function openAdd() {
    return {addOpen: true};
  }

  @:transition function closeAdd() {
    return {addOpen: false};
  }

  /**
    Optimistic: the card appears instantly under a temporary id, is replaced
    by the server's card on success, and is rolled back on failure.
  **/
  @:transition function capture(draft:NewCard) {
    var optimistic = placeholder(draft);
    var withOptimistic = [optimistic].concat(cards.toArray());
    var rollback = cards;

    return api.create(draft)
      .next(saved -> {
        // typed local: the Dynamic cast below would smuggle a raw Array
        // into the List-typed observable and break every later List op
        var updated:List<Card> = withOptimistic.map(c -> c.id == optimistic.id ? saved : c);
        return Promise.resolve(({
          cards: updated,
          total: total + 1,
          watched: saved.enrichment == Pending ? watched.concat([saved.id]) : watched,
          toast: null
        } : Dynamic));
      })
      .tryRecover(e -> Promise.resolve(({
        cards: rollback,
        toast: ({message: 'Could not save that — ' + friendly(e)} : Toast)
      } : Dynamic)));
  }

  /** One enrichment sweep: re-fetch the cards still pending and settle them
      in place. The UI decides how often to call this. */
  @:transition function pollWatched() {
    if (watched.length == 0) return Promise.resolve(({} : Dynamic));
    var pending = watched.toArray();
    return Promise.inParallel([for (id in pending) api.card(id)])
      .next(fresh -> {
        var settled = [for (c in fresh) if (c.enrichment != Pending) c.id];
        var byId = new Map<String, Card>();
        for (c in fresh) byId[c.id] = c;
        var still:List<String> = pending.filter(id -> settled.indexOf(id) < 0);
        return Promise.resolve(({
          cards: cards.map(c -> byId.exists(c.id) ? byId[c.id] : c),
          watched: still
        } : Dynamic));
      })
      .tryRecover(_ -> Promise.resolve(({} : Dynamic)));
  }

  /** Give up on a card the backend never enriched. */
  @:transition function stopWatching(id:String) {
    return {watched: watched.filter(w -> w != id)};
  }

  // --- editing & lifecycle ---

  /**
    Optimistic in the literal sense: `applyEdit` is synchronous, so the new
    text is painted on this tick and the PATCH only ever confirms or undoes
    it. A single promise-returning transition could not do that — its result
    lands when the server answers, which is exactly the wait being hidden.
  **/
  public function edit(id:String, changes:CardEdit):Void {
    var rollback = {cards: cards, detail: detail};
    applyEdit(id, changes);
    commitEdit(id, changes, rollback);
  }

  @:transition function applyEdit(id:String, changes:CardEdit) {
    return {cards: cards.map(c -> c.id == id ? edited(c, changes) : c), detail: sameCard(id) ? edited(detail, changes) : detail};
  }

  @:transition function commitEdit(id:String, changes:CardEdit, rollback:{cards:List<Card>, detail:Null<Card>}) {
    return api.update(id, changes)
      .next(saved -> Promise.resolve(({
        cards: cards.map(c -> c.id == id ? saved : c),
        detail: sameCard(id) ? saved : detail
      } : Dynamic)))
      .tryRecover(e -> Promise.resolve(({
        cards: rollback.cards,
        detail: rollback.detail,
        toast: ({message: 'Edit did not stick — ' + friendly(e)} : Toast)
      } : Dynamic)));
  }

  /** `tags` is widened to a List only when present — the Array→List cast is
      eager, so passing an absent field straight through crashes on undefined
      instead of reading as "unchanged". */
  static function edited(c:Card, changes:CardEdit):Card {
    var tags:Null<List<String>> = changes.tags != null ? changes.tags : null;
    return c.with({title: changes.title, content: changes.content, tags: tags});
  }

  function sameCard(id:String):Bool
    return detail != null && detail.id == id;

  @:transition function archiveCard(id:String) {
    return removeLocally(id, api.archive(id), 'Archived');
  }

  @:transition function deleteCard(id:String) {
    return removeLocally(id, api.delete(id), 'Moved to trash');
  }

  @:transition function restoreCard(id:String) {
    return removeLocally(id, api.restore(id), 'Restored');
  }

  /** Lifecycle actions always move a card *out* of the list being viewed. */
  function removeLocally(id:String, action:Promise<tink.core.Noise>, label:String):Promise<Dynamic> {
    var rollback = cards;
    var without = cards.filter(c -> c.id != id);
    return action
      .next(_ -> Promise.resolve(({
        cards: without,
        total: total > 0 ? total - 1 : 0,
        // the card just left this collection; the overlay must not linger on it
        detail: sameCard(id) ? null : detail,
        toast: ({message: label} : Toast)
      } : Dynamic)))
      .tryRecover(e -> Promise.resolve(({
        cards: rollback,
        toast: ({message: '$label failed — ' + friendly(e)} : Toast)
      } : Dynamic)));
  }

  // --- serendipity ---

  /** The card serendipity is showing, or null before a deck is dealt. */
  public var focusCard(get, never):Null<Card>;

  function get_focusCard():Null<Card> {
    var dealt = deck.toArray();
    return deckAt >= 0 && deckAt < dealt.length ? dealt[deckAt] : null;
  }

  /** Seeded from the caller so the deal stays deterministic under test. */
  @:transition function deal(seed:Int) {
    return {deck: dealt(seed), deckAt: 0};
  }

  /** Running off the end deals a fresh deck rather than stopping — and never
      opens it on the card you just left. */
  @:transition function nextCard(seed:Int) {
    if (deckAt + 1 < deck.length) return {deck: deck, deckAt: deckAt + 1};
    return {deck: dealt(seed), deckAt: 0};
  }

  @:transition function prevCard() {
    return {deck: deck, deckAt: deckAt > 0 ? deckAt - 1 : 0};
  }

  /** Typed as a List up front: the Array→List cast is eager, and inferring
      the transition's return as an Array widens it to the wrong shape. */
  function dealt(seed:Int):List<Card> {
    var next:List<Card> = Filters.reshuffleAvoiding(cards.toArray(), seed, focusCard);
    return next;
  }

  // --- routing, spaces, theme ---

  @:transition function go(to:Route) {
    return {route: to, error: null, listRoute: isList(to) ? to : listRoute};
  }

  static function isList(r:Route):Bool
    return switch r {
      case Feed | Archive | Trash: true;
      default: false;
    }

  // --- detail ---

  /** Paint whatever the feed already knows (synchronously — a card you just
      clicked should never flash a spinner), then re-fetch, because the list
      copy can be a stale pre-enrichment snapshot. */
  public function openDetail(id:String):Void {
    beginDetail(id);
    fetchDetail(id).handle(_ -> if (!isGuest && detail != null && detail.enrichment == Done) fetchSimilar(id));
  }

  @:transition function beginDetail(id:String) {
    var cached = cards.toArray().filter(c -> c.id == id);
    return {
      route: Detail(id),
      detail: cached.length > 0 ? cached[0] : null,
      detailLoading: cached.length == 0,
      detailError: null,
      // the previous card's rail must never linger under a new one
      similar: noCards
    };
  }

  /** Best-effort: a missing rail is a quiet absence, not an error worth
      interrupting the card you came to read. */
  @:transition function fetchSimilar(id:String) {
    return api.similar(id)
      .next(found -> Promise.resolve(({similar: (found : List<Card>).filter(c -> c.id != id)} : Dynamic)))
      .tryRecover(_ -> Promise.resolve(({similar: noCards} : Dynamic)));
  }

  @:transition function fetchDetail(id:String) {
    return (isGuest ? api.publicCard(id) : api.card(id))
      .next(c -> Promise.resolve(({detail: c, detailLoading: false, detailError: null} : Dynamic)))
      .tryRecover(e -> Promise.resolve(({detailLoading: false, detailError: friendly(e)} : Dynamic)));
  }

  @:transition function closeDetail() {
    return {route: listRoute, detail: null, detailError: null, detailLoading: false, similar: noCards};
  }

  @:transition function saveSpace(name:String) {
    var space:Space = {
      id: 'space-' + Date.now().getTime(),
      name: name,
      type: filter.type,
      tags: filter.tags,
      query: filter.query
    };
    var next = spaces.concat([space]);
    writeSpaces(next);
    return {spaces: next};
  }

  @:transition function deleteSpace(id:String) {
    var next = spaces.filter(s -> s.id != id);
    writeSpaces(next);
    return {spaces: next};
  }

  @:transition function openSpace(id:String) {
    var found = spaces.toArray().filter(s -> s.id == id);
    return found.length == 0 ? {} : {filter: Filters.ofSpace(found[0]), cards: noCards, loading: true};
  }

  @:transition function setDark(on:Bool) {
    storage.set(THEME_KEY, on ? 'dark' : 'light');
    return {dark: on};
  }

  @:transition function dismissToast() {
    return {toast: null};
  }

  // --- helpers ---

  function failure(e:tink.core.Error):Promise<Dynamic> {
    if (isUnauthorized(e)) {
      storage.remove(TOKEN_KEY);
      return Promise.resolve(({auth: SessionExpired, loading: false, cards: noCards, route: Signin} : Dynamic));
    }
    return Promise.resolve(({loading: false, error: friendly(e)} : Dynamic));
  }

  static function isUnauthorized(e:tink.core.Error):Bool
    return e.data != null && Std.isOfType(e.data, ApiError) && (e.data : ApiError).match(Unauthorized);

  static function friendly(e:tink.core.Error):String
    return switch (Std.isOfType(e.data, ApiError) ? (e.data : ApiError) : null) {
      case Unauthorized: 'your session expired';
      case Network(m): 'no connection ($m)';
      case Status(code, _): 'the server said $code';
      case Malformed(_) | null: e.message;
    }

  static function placeholder(draft:NewCard):Card {
    return {
      id: 'pending-' + Date.now().getTime(),
      userId: '',
      type: draft.type,
      title: draft.title,
      content: draft.content,
      url: draft.url,
      imageUrl: draft.imageUrl,
      tags: [],
      metadata: {},
      dupeCount: 1,
      enrichment: Pending,
      createdAt: Date.now().toString(),
      updatedAt: Date.now().toString(),
      archivedAt: null,
      deletedAt: null,
      score: null
    };
  }

  static function viewForRoute(r:Route):View
    return switch r {
      case Archive: Archived;
      case Trash: Deleted;
      default: Active;
    }

  function readSpaces():List<Space> {
    var raw = storage.get(SPACES_KEY);
    if (raw == null) return noSpaces;
    return try {
      [
        for (s in (haxe.Json.parse(raw) : Array<Dynamic>))
          ({
            id: s.id,
            name: s.name,
            type: s.type != null ? Decode.cardType(s.type) : null,
            tags: s.tags != null ? s.tags : [],
            query: s.query
          } : Space)
      ];
    } catch (_:Dynamic) noSpaces;
  }

  function writeSpaces(next:List<Space>):Void {
    storage.set(SPACES_KEY, haxe.Json.stringify([
      for (s in next)
        {
          id: s.id,
          name: s.name,
          type: s.type != null ? Api.typeParam(s.type) : null,
          tags: s.tags,
          query: s.query
        }
    ]));
  }

  static final noSpaces:List<Space> = [];
  static final noCards:List<Card> = [];
  static final noIds:List<String> = [];

  static inline var TOKEN_KEY = 'mymind-token';
  static inline var THEME_KEY = 'mymind-theme';
  static inline var SPACES_KEY = 'mymind-spaces';
  static inline var PAGE_SIZE = 40;
}
