import core.Decode;
import core.Fixtures;
import core.Model;
import utest.Assert;

/**
  The generator feeds the perf baseline, so these tests guard two things: that
  its output survives the real decode path, and that its card mix is varied
  enough to reflow like a real feed. A uniform mix would measure fast and prove
  nothing.
**/
class TestFixtures extends utest.Test {
  function testGeneratedPageDecodesThroughTheRealDecoder() {
    var page = Decode.cardPage(Fixtures.cardsJson(50));
    Assert.equals(50, page.cards.length);
    Assert.equals(50, page.total);
  }

  /** A committed baseline is meaningless if the fixtures drift between runs. */
  function testSameSeedYieldsIdenticalBytes() {
    Assert.equals(Fixtures.cardsJson(30, 7), Fixtures.cardsJson(30, 7));
    Assert.notEquals(Fixtures.cardsJson(30, 7), Fixtures.cardsJson(30, 8));
  }

  /** Load-more appends a genuinely new page; colliding ids would fake the work. */
  function testPagesDoNotOverlap() {
    var first = ids(Fixtures.cardsJson(40, 1, 0));
    var second = ids(Fixtures.cardsJson(40, 1, 40));
    for (id in second) Assert.isFalse(first.indexOf(id) >= 0, 'page 2 reused $id');
  }

  /** Tile height is what makes masonry expensive — it has to vary. */
  function testCardMixVariesTileHeight() {
    var cards = Decode.cardPage(Fixtures.cardsJson(200)).cards.toArray();

    var withImage = cards.filter(c -> c.imageUrl != null).length;
    Assert.isTrue(withImage > 40, 'only $withImage of 200 cards carry an image');
    Assert.isTrue(withImage < 180, '$withImage of 200 carry an image — too uniform');

    var ratios = distinct([
      for (c in cards)
        if (c.metadata.imageHeight != null)
          '${c.metadata.imageWidth}x${c.metadata.imageHeight}'
    ]);
    Assert.isTrue(ratios > 3, 'only $ratios distinct aspect ratios');

    var lengths = distinct([for (c in cards) Std.string(Std.int(c.displayTitle().length / 20))]);
    Assert.isTrue(lengths > 2, 'title lengths cluster into $lengths buckets');
  }

  /** Every tile must render something even when the generator omits a title. */
  function testEveryGeneratedCardHasSomethingToRender() {
    for (c in Decode.cardPage(Fixtures.cardsJson(100)).cards)
      Assert.isTrue(c.displayTitle().length > 0, 'card ${c.id} renders nothing');
  }

  /** Pending tiles shimmer and skip tags — that branch must be exercised. */
  function testMixExercisesEveryEnrichmentState() {
    var cards = Decode.cardPage(Fixtures.cardsJson(300)).cards.toArray();
    for (state in [Pending, Done, Failed])
      Assert.isTrue(cards.filter(c -> c.enrichment == state).length > 0, 'no $state cards');
  }

  static function ids(json:String):Array<String> {
    return [for (c in Decode.cardPage(json).cards) c.id];
  }

  static function distinct(values:Array<String>):Int {
    var seen = new Map<String, Bool>();
    for (v in values) seen.set(v, true);
    return [for (k in seen.keys()) k].length;
  }
}
