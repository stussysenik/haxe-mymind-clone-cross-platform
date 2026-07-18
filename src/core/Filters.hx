package core;

import core.Model;
import tink.pure.List;

/** A view onto the corpus. Empty everywhere means "show everything". */
typedef Filter = {
  final ?type:CardType;
  final tags:List<String>;
  final ?query:String;
}

class Filters {
  public static final none:Filter = {tags: ([] : List<String>)};

  public static function isEmpty(f:Filter):Bool
    return f.type == null && f.tags.length == 0 && (f.query == null || f.query == '');

  /** Filter dimensions AND together: type AND every selected tag AND query. */
  public static function matches(card:Card, f:Filter):Bool {
    if (f.type != null && !sameType(card.type, f.type)) return false;
    for (tag in f.tags)
      if (!hasTag(card, tag)) return false;
    if (f.query != null && f.query != '' && !mentions(card, f.query)) return false;
    return true;
  }

  public static function apply(cards:Array<Card>, f:Filter):Array<Card>
    return cards.filter(c -> matches(c, f));

  public static function withTagToggled(f:Filter, tag:String):Filter {
    var tags = f.tags.toArray();
    if (!tags.remove(tag)) tags.push(tag);
    return {type: f.type, tags: tags, query: f.query};
  }

  public static function withType(f:Filter, ?type:CardType):Filter
    return {type: type, tags: f.tags, query: f.query};

  public static function ofSpace(space:Space):Filter
    return {type: space.type, tags: space.tags, query: space.query};

  /** Tags across a set of cards, most frequent first — drives the filter bar. */
  public static function tagCloud(cards:Array<Card>, limit = 20):Array<String> {
    var counts = new Map<String, Int>();
    for (card in cards)
      for (tag in card.tags)
        counts[tag] = (counts.exists(tag) ? counts[tag] : 0) + 1;
    var tags = [for (t in counts.keys()) t];
    tags.sort((a, b) -> counts[b] - counts[a]);
    return tags.slice(0, limit);
  }

  /** Exact matches first, then the semantic tail in server order. */
  public static function rankSearch(result:SearchResult):Array<Card> {
    var cards = result.cards.toArray();
    var exact = cards.filter(c -> result.isExact(c.id));
    return exact.concat(cards.filter(c -> !result.isExact(c.id)));
  }

  /**
    Serendipity: a shuffled deck that never repeats a card until the deck is
    exhausted, and never opens a fresh deck on the card it just closed with.
    Seeded so the behaviour is testable.
  **/
  public static function shuffle<T>(items:Array<T>, seed:Int):Array<T> {
    var deck = items.copy();
    var rng = seed;
    var i = deck.length;
    while (i > 1) {
      // xorshift: deterministic and good enough for shuffling a feed
      rng ^= rng << 13;
      rng ^= rng >>> 17;
      rng ^= rng << 5;
      var j = (rng < 0 ? -rng : rng) % i;
      i--;
      var tmp = deck[i];
      deck[i] = deck[j];
      deck[j] = tmp;
    }
    return deck;
  }

  public static function reshuffleAvoiding(cards:Array<Card>, seed:Int, ?lastShown:Card):Array<Card> {
    var deck = shuffle(cards, seed);
    if (lastShown != null && deck.length > 1 && deck[0].id == lastShown.id) {
      deck.push(deck.shift());
    }
    return deck;
  }

  static function sameType(a:CardType, b:CardType):Bool
    return Api.typeParam(a) == Api.typeParam(b);

  static function hasTag(card:Card, tag:String):Bool {
    var wanted = tag.toLowerCase();
    for (t in card.tags)
      if (t.toLowerCase() == wanted) return true;
    return false;
  }

  static function mentions(card:Card, query:String):Bool {
    var q = query.toLowerCase();
    inline function hit(s:Null<String>)
      return s != null && s.toLowerCase().indexOf(q) >= 0;
    if (hit(card.title) || hit(card.content) || hit(card.url)) return true;
    for (t in card.tags)
      if (t.toLowerCase().indexOf(q) >= 0) return true;
    return false;
  }
}
