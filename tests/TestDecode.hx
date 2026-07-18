import core.Decode;
import core.Model;
import utest.Assert;

/** Decoding is tested only against JSON captured from the live API. */
class TestDecode extends utest.Test {
  static function fixture(name:String):String {
    return haxe.Resource.getString(name);
  }

  function testDecodesEveryCardInAListPage() {
    var page = Decode.cardPage(fixture('cards-list'));
    Assert.equals(3, page.cards.length);
    Assert.equals(3, page.total);
  }

  function testDecodesAnEnrichedImageCard() {
    var card = Decode.cardPage(fixture('cards-list')).cards.toArray().filter(c -> c.type == Image)[0];
    Assert.notNull(card);
    Assert.equals('Lake at Dusk', card.title);
    Assert.equals(Done, card.enrichment);
    Assert.isTrue(card.tags.length > 0);
    Assert.equals('images.unsplash.com', card.metadata.domain);
    Assert.notNull(card.imageUrl);
  }

  /** The API omits optional fields entirely rather than sending null. */
  function testToleratesAbsentOptionals() {
    var card = Decode.card(fixture('card-pending-minimal'));
    Assert.equals(Note, card.type);
    Assert.equals(Pending, card.enrichment);
    Assert.isNull(card.title);
    Assert.isNull(card.url);
    Assert.isNull(card.imageUrl);
    Assert.isNull(card.metadata.domain);
    Assert.equals(0, card.tags.length);
  }

  /** A card type the client does not know must survive as data, not crash. */
  function testUnknownTypeFallsBackToOther() {
    var card = Decode.card('{"id":"x","user_id":"u","type":"hologram","tags":[],"metadata":{},'
      + '"dupe_count":1,"enrichment_status":"done","created_at":"2026-01-01T00:00:00Z",'
      + '"updated_at":"2026-01-01T00:00:00Z"}');
    // Assert.same, not equals: parameterised enums need structural comparison
    Assert.same(Other('hologram'), card.type);
  }

  function testDecodesSearchWithExactIds() {
    var result = Decode.searchResult(fixture('search'));
    Assert.equals(2, result.cards.length);
    Assert.equals(1, result.exactIds.length);
    Assert.isTrue(result.isExact(result.exactIds.toArray()[0]));
    Assert.isFalse(result.isExact('nope'));
  }

  function testDecodesAuthToken() {
    Assert.stringContains('eyJ', Decode.token(fixture('auth-signin')));
  }

  /** Titles are optional on the wire; every card still renders something. */
  function testDisplayTitleFallsBackToContentThenDomain() {
    var minimal = Decode.card(fixture('card-pending-minimal'));
    Assert.stringContains('A plain note', minimal.displayTitle());
  }
}
