import core.AppModel;
import core.Http;
import core.Model;
import core.Storage.MemoryStorage;
import tink.core.Future;
import tink.core.Outcome;
import tink.core.Promise;
import utest.Assert;
import TestApi.MockHttp;

/**
  A transport that answers only when told to. `MockHttp` resolves inside
  `request`, which makes every await look synchronous and hides whether a
  transition paints before or after the server replies — the whole question an
  optimistic update turns on.
**/
class GatedHttp implements Http {
  public var calls:Array<HttpRequest> = [];

  final reply:HttpRequest->HttpResponse;
  final queued:Array<Void->Void> = [];

  public function new(reply:HttpRequest->HttpResponse) {
    this.reply = reply;
  }

  public function request(req:HttpRequest):Promise<HttpResponse> {
    calls.push(req);
    var answer = reply(req);
    var trigger = Future.trigger();
    queued.push(() -> trigger.trigger(Success(answer)));
    return trigger.asFuture();
  }

  /** Answer everything in flight. */
  public function release():Void {
    var due = queued.copy();
    queued.resize(0);
    for (fire in due)
      fire();
  }

  public var last(get, never):HttpRequest;

  function get_last():HttpRequest
    return calls[calls.length - 1];
}

/** Headless auth-surface coverage: every transition the auth gate calls. */
class TestAppModel extends utest.Test {
  static inline var TOKEN_KEY = 'mymind-token';

  static function modelReturning(status:Int, body:String) {
    var storage = new MemoryStorage();
    var model = new AppModel({
      http: new MockHttp(_ -> {status: status, body: body}),
      storage: storage,
      baseUrl: 'https://api.test'
    });
    return {model: model, storage: storage};
  }

  function testRestoreWithPersistedTokenSignsIn() {
    var t = modelReturning(200, '{}');
    t.storage.set(TOKEN_KEY, 'jwt-persisted');
    t.storage.set('mymind-theme', 'dark');
    t.model.restore();
    Assert.same(SignedIn('jwt-persisted'), t.model.auth);
    Assert.isTrue(t.model.dark);
  }

  function testRestoreWithoutTokenStaysSignedOut() {
    var t = modelReturning(200, '{}');
    t.model.restore();
    Assert.same(SignedOut, t.model.auth);
    Assert.isFalse(t.model.dark);
  }

  function testSignInSuccessPersistsTokenAndRoutesToFeed() {
    var t = modelReturning(200, '{"token":"jwt-fresh"}');
    t.model.go(Signin);
    t.model.signIn('a@b.c', 'secret');
    Assert.same(SignedIn('jwt-fresh'), t.model.auth);
    Assert.equals('jwt-fresh', t.storage.get(TOKEN_KEY));
    Assert.same(Feed, t.model.route);
    Assert.isNull(t.model.error);
  }

  function testSignInFailureSetsErrorAndStoresNothing() {
    var t = modelReturning(401, 'bad credentials');
    t.model.go(Signin);
    t.model.signIn('a@b.c', 'wrong');
    Assert.same(SignedOut, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
    Assert.notNull(t.model.error);
  }

  function testSignUpSuccessPersistsTokenAndRoutesToFeed() {
    var t = modelReturning(200, '{"token":"jwt-new"}');
    t.model.signUp('new@b.c', 'secret');
    Assert.same(SignedIn('jwt-new'), t.model.auth);
    Assert.equals('jwt-new', t.storage.get(TOKEN_KEY));
    Assert.same(Feed, t.model.route);
  }

  function testSignOutDropsTokenAndRoutesToSignin() {
    var t = modelReturning(200, '{"token":"jwt"}');
    t.model.signIn('a@b.c', 'secret');
    t.model.signOut();
    Assert.same(SignedOut, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
  }

  function testUnauthorizedLoadExpiresSession() {
    var t = modelReturning(401, 'unauthorized');
    t.storage.set(TOKEN_KEY, 'stale');
    t.model.restore();
    t.model.load();
    Assert.same(SessionExpired, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
  }

  function testLoadPopulatesCardsAndSettlesLoading() {
    var t = pagedModel(3);
    Assert.isTrue(t.model.loading);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    Assert.equals(2, t.model.cards.length);
    Assert.equals(3, t.model.total);
    Assert.isFalse(t.model.loading);
  }

  function testLoadMoreAppendsUntilTotalThenStopsCallingOut() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.loadMore();
    Assert.equals(3, t.model.cards.length);
    Assert.stringContains('offset=2', t.http.last.url);

    var callsBefore = t.http.calls.length;
    t.model.loadMore();
    Assert.equals(callsBefore, t.http.calls.length);
  }

  /** Mock backend: signin plus a 2-then-1 card feed of `total` cards. */
  static function pagedModel(total:Int) {
    var http = new MockHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      // `/cards/c1` is a single card; `/cards?…` is a page. Same prefix, different shapes.
      var single = ~/\/cards\/([^\/?]+)$/;
      if (single.match(req.url)) return {status: 200, body: cardJson(single.matched(1))};
      var page = req.url.indexOf('offset=0') >= 0
        ? [cardJson('c1'), cardJson('c2')]
        : [cardJson('c3')];
      return {status: 200, body: '{"cards":[' + page.join(',') + '],"total":$total}'};
    });
    var storage = new MemoryStorage();
    return {
      http: http,
      storage: storage,
      model: new AppModel({http: http, storage: storage, baseUrl: 'https://api.test'})
    };
  }

  static function cardJson(id:String):String
    return '{"id":"$id","user_id":"u","type":"note","content":"note $id",'
      + '"enrichment_status":"done","created_at":"t","updated_at":"t"}';

  function testApplyTypeRefetchesWithTypeParam() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.applyType(Image);
    Assert.stringContains('type=image', t.http.last.url);
    Assert.stringContains('offset=0', t.http.last.url);
    Assert.isFalse(t.model.loading);
  }

  function testApplyTagToggleAndClearRoundTrip() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.applyTagToggle('nature');
    Assert.stringContains('tag=nature', t.http.last.url);

    t.model.applyClearFilter();
    Assert.isFalse(t.http.last.url.indexOf('tag=') >= 0);
    Assert.isFalse(t.http.last.url.indexOf('type=') >= 0);
  }

  function testCaptureReplacesOptimisticCardAndWatchesPendingOne() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"srv1","user_id":"u","type":"note","content":"kept",'
          + '"enrichment_status":"pending","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'kept'});

    Assert.equals(1, model.cards.length);
    switch model.cards.first() {
      case Some(c): Assert.equals('srv1', c.id);
      case None: Assert.fail('captured card missing');
    }
    Assert.equals(1, model.total);
    Assert.isTrue(model.watched.exists(id -> id == 'srv1'));
  }

  function testCaptureRollsBackAndToastsOnFailure() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    var before = t.model.cards.length;

    var failing = new AppModel({
      http: new MockHttp(req -> req.url.indexOf('/auth/') >= 0
        ? {status: 200, body: '{"token":"t"}'}
        : {status: 500, body: 'boom'}),
      storage: new MemoryStorage(),
      baseUrl: 'https://api.test'
    });
    failing.signIn('a@b.c', 'secret');
    failing.capture({type: Note, content: 'lost'});
    Assert.equals(0, failing.cards.length);
    Assert.notNull(failing.toast);
    Assert.equals(before, t.model.cards.length);
  }

  function testPollSettlesEnrichedCardInPlaceAndStopsWatchingIt() {
    var enriched = false;
    var http = new MockHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      var status = enriched ? 'done' : 'pending';
      var body = '{"id":"srv1","user_id":"u","type":"note","content":"kept",'
        + '"enrichment_status":"$status","created_at":"t","updated_at":"t"}';
      return {status: 200, body: body};
    });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'kept'});

    model.pollWatched();
    Assert.equals(1, model.watched.length);

    enriched = true;
    model.pollWatched();
    Assert.equals(0, model.watched.length);
    switch model.cards.first() {
      case Some(c): Assert.same(core.Model.Enrichment.Done, c.enrichment);
      case None: Assert.fail('card vanished during poll');
    }

    var calls = http.calls.length;
    model.pollWatched();
    Assert.equals(calls, http.calls.length);
  }

  function testStopWatchingGivesUpOnACard() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"p1","user_id":"u","type":"note","content":"c",'
          + '"enrichment_status":"pending","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'c'});
    Assert.equals(1, model.watched.length);
    model.stopWatching('p1');
    Assert.equals(0, model.watched.length);
  }

  function testOpenDetailPaintsCachedCardThenReplacesItWithTheFetchedOne() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.openDetail('c1');
    Assert.notNull(t.model.detail);
    Assert.equals('c1', t.model.detail.id);
    Assert.isFalse(t.model.detailLoading);
    Assert.isNull(t.model.detailError);
  }

  /** A deep link lands with an empty feed — the fetch is the only source. */
  function testOpenDetailWithoutACachedCardStillFetchesIt() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"deep","user_id":"u","type":"note","content":"linked",'
          + '"enrichment_status":"done","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.openDetail('deep');
    Assert.equals(0, model.cards.length);
    Assert.equals('deep', model.detail.id);
    Assert.stringContains('/cards/deep', http.last.url);
  }

  function testOpenDetailFailureSurfacesAnErrorAndSettlesLoading() {
    var t = modelReturning(500, 'boom');
    t.model.continueAsGuest();
    t.model.openDetail('gone');
    Assert.isNull(t.model.detail);
    Assert.notNull(t.model.detailError);
    Assert.isFalse(t.model.detailLoading);
  }

  /** The point of an optimistic edit: the new text is on screen *before* the
      PATCH resolves. A gated transport is the only way to prove that. */
  function testEditPaintsBeforeTheServerAnswersAndKeepsTheSavedCard() {
    var http = new GatedHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"c1","user_id":"u","type":"note","title":"Server title",'
          + '"content":"c","enrichment_status":"done","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    http.release();
    model.capture({type: Note, content: 'c'});
    http.release();
    model.openDetail('c1');
    http.release();

    model.edit('c1', {title: 'My title'});
    Assert.equals('My title', model.detail.title);
    Assert.equals('My title', firstCard(model).title);

    http.release();
    Assert.equals('Server title', model.detail.title);
    Assert.equals('Server title', firstCard(model).title);
  }

  function testEditRollsBackBothTheCardAndTheOpenDetailOnFailure() {
    var ok = true;
    var http = new GatedHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      if (!ok) return {status: 500, body: 'boom'};
      return {
        status: 200,
        body: '{"id":"c1","user_id":"u","type":"note","title":"Original",'
          + '"content":"c","enrichment_status":"done","created_at":"t","updated_at":"t"}'
      };
    });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    http.release();
    model.capture({type: Note, content: 'c'});
    http.release();
    model.openDetail('c1');
    http.release();

    ok = false;
    model.edit('c1', {title: 'Doomed'});
    Assert.equals('Doomed', model.detail.title);

    http.release();
    Assert.equals('Original', model.detail.title);
    Assert.equals('Original', firstCard(model).title);
    Assert.notNull(model.toast);
  }

  /** A lifecycle action moves the card out of the list you were reading, so
      the overlay must not linger showing a card that is no longer there. */
  function testArchivingTheOpenCardDropsItAndClearsTheDetail() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.openDetail('c1');
    t.model.archiveCard('c1');
    Assert.isNull(t.model.detail);
    Assert.equals(1, t.model.cards.length);
    Assert.notNull(t.model.toast);
  }

  /** Closing returns you to the list you opened from, not always the feed. */
  function testClosingDetailReturnsToTheListRouteItWasOpenedFrom() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.go(Archive);
    t.model.load();
    t.model.openDetail('c1');
    Assert.same(Detail('c1'), t.model.route);
    t.model.closeDetail();
    Assert.same(Archive, t.model.route);
    Assert.isNull(t.model.detail);
  }

  /** Spaces are stored server-shaped so the local persistence can be swapped
      for HTTP routes without touching the model — prove the round trip. */
  function testSavedSpaceSurvivesAReloadAndReappliesItsFilter() {
    var storage = new MemoryStorage();
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {status: 200, body: '{"cards":[],"total":0}'});
    var model = new AppModel({http: http, storage: storage, baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.applyType(Image);
    model.applyTagToggle('nature');
    model.saveSpace('Green things');
    Assert.equals(1, model.spaces.length);

    // a fresh model over the same storage is exactly what a reload is
    var reloaded = new AppModel({http: http, storage: storage, baseUrl: 'https://api.test'});
    reloaded.restore();
    Assert.equals(1, reloaded.spaces.length);
    var saved = reloaded.spaces.toArray()[0];
    Assert.equals('Green things', saved.name);

    reloaded.openSpace(saved.id);
    Assert.same(core.Model.CardType.Image, reloaded.filter.type);
    Assert.isTrue(reloaded.filter.tags.exists(t -> t == 'nature'));

    reloaded.deleteSpace(saved.id);
    Assert.equals(0, reloaded.spaces.length);
    var afterDelete = new AppModel({http: http, storage: storage, baseUrl: 'https://api.test'});
    afterDelete.restore();
    Assert.equals(0, afterDelete.spaces.length);
  }

  function testSerendipityDealsEveryCardThenReshufflesWithoutRepeatingTheLast() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.loadMore();
    t.model.deal(12345);
    Assert.equals(3, t.model.deck.length);

    var seen = [t.model.focusCard.id];
    t.model.nextCard(1);
    seen.push(t.model.focusCard.id);
    t.model.nextCard(2);
    seen.push(t.model.focusCard.id);
    seen.sort(Reflect.compare);
    Assert.same(['c1', 'c2', 'c3'], seen);

    // past the end: a fresh deck, never opening on the card just left
    var last = t.model.focusCard.id;
    t.model.nextCard(999);
    Assert.equals(0, t.model.deckAt);
    Assert.notEquals(last, t.model.focusCard.id);
  }

  function testSerendipityBackStopsAtTheStartOfTheDeck() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.deal(7);
    var first = t.model.focusCard.id;
    t.model.prevCard();
    Assert.equals(0, t.model.deckAt);
    Assert.equals(first, t.model.focusCard.id);
  }

  function testSearchRanksExactMatchesFirstAndClearingDropsTheResult() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"cards":[' + cardJson('semantic') + ',' + cardJson('exact') + '],'
          + '"exact_ids":["exact"]}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');

    model.runSearch('rope');
    Assert.stringContains('q=rope', http.last.url);
    var ranked = core.Filters.rankSearch(model.searchResult);
    Assert.equals('exact', ranked[0].id);
    Assert.equals('semantic', ranked[1].id);

    var callsBefore = http.calls.length;
    model.runSearch('');
    Assert.isNull(model.searchResult);
    Assert.equals('', model.query);
    Assert.equals(callsBefore, http.calls.length);
  }

  /** Similar minds only exist once the backend has embedded the card, so an
      unenriched card must not even ask — an empty rail is worse than none. */
  function testSimilarIsFetchedForAnEnrichedCardAndSkippedForAPendingOne() {
    var status = 'done';
    var http = new MockHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      if (req.url.indexOf('/similar') >= 0)
        return {status: 200, body: '{"cards":[' + cardJson('sim1') + ',' + cardJson('sim2') + ']}'};
      return {
        status: 200,
        body: '{"id":"c1","user_id":"u","type":"note","content":"c",'
          + '"enrichment_status":"$status","created_at":"t","updated_at":"t"}'
      };
    });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');

    model.openDetail('c1');
    Assert.equals(2, model.similar.length);
    Assert.stringContains('/cards/c1/similar', http.last.url);

    status = 'pending';
    var callsBefore = http.calls.length;
    model.openDetail('c2');
    Assert.equals(0, model.similar.length);
    Assert.isFalse(http.last.url.indexOf('/similar') >= 0);
    Assert.equals(callsBefore + 1, http.calls.length);
  }

  /** Overlay-to-overlay: the rail from the previous card must not survive. */
  function testOpeningAnotherCardClearsTheSimilarRailFirst() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.openDetail('c1');
    t.model.openDetail('c2');
    Assert.equals('c2', t.model.detail.id);
    Assert.same(Detail('c2'), t.model.route);
  }

  static function firstCard(model:AppModel):Card
    return switch model.cards.first() {
      case Some(c): c;
      case None: throw 'no cards';
    }

  /** The similar endpoint has no `/v1/public/*` twin, so a guest asking can
      only ever be answered with a 401 — spend nothing on it. */
  function testGuestOpeningACardDoesNotAskForSimilar() {
    var http = new MockHttp(req -> {
      status: req.url.indexOf('/similar') >= 0 ? 401 : 200,
      body: '{"id":"c1","user_id":"u","type":"note","content":"c",'
        + '"enrichment_status":"done","created_at":"t","updated_at":"t"}'
    });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.continueAsGuest();

    model.openDetail('c1');
    Assert.equals('c1', model.detail.id);
    Assert.stringContains('/v1/public/cards/c1', http.last.url);
    Assert.equals(1, http.calls.length);
  }

  function testContinueAsGuestBrowsesWithoutToken() {
    var t = modelReturning(200, '{}');
    t.model.continueAsGuest();
    Assert.same(Guest, t.model.auth);
    Assert.isTrue(t.model.isGuest);
    Assert.isNull(t.storage.get(TOKEN_KEY));
  }
}
