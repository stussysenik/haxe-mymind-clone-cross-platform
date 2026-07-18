import core.Filters;
import core.Model;
import utest.Assert;

class TestFilters extends utest.Test {
  static function card(id:String, type:CardType, tags:Array<String>, ?title:String):Card {
    return {
      id: id, userId: 'u', type: type, title: title, content: null, url: null,
      imageUrl: null, tags: tags, metadata: {}, dupeCount: 1, enrichment: Done,
      createdAt: '', updatedAt: '', archivedAt: null, deletedAt: null, score: null
    };
  }

  var corpus:Array<Card>;

  function setup() {
    corpus = [
      card('a', Image, ['nature', 'blue'], 'Lake'),
      card('b', Article, ['nature'], 'Forests'),
      card('c', Note, ['blue'], 'Ink'),
      card('d', Image, ['nature', 'blue'], 'Sky')
    ];
  }

  function testEmptyFilterKeepsEverything() {
    Assert.equals(4, Filters.apply(corpus, Filters.none).length);
    Assert.isTrue(Filters.isEmpty(Filters.none));
  }

  function testTypeAndTagsAndTogether() {
    var f:Filter = {type: Image, tags: ['nature', 'blue']};
    var kept = Filters.apply(corpus, f);
    Assert.equals(2, kept.length);
    Assert.same(['a', 'd'], kept.map(c -> c.id));
  }

  function testTagsIntersectRatherThanUnion() {
    var kept = Filters.apply(corpus, {tags: ['nature', 'blue']});
    Assert.same(['a', 'd'], kept.map(c -> c.id));
  }

  function testToggleAddsThenRemovesATag() {
    var f = Filters.withTagToggled(Filters.none, 'nature');
    Assert.same(['nature'], f.tags.toArray());
    Assert.same([], Filters.withTagToggled(f, 'nature').tags.toArray());
  }

  function testUnknownTypesStillFilterByTheirRawName() {
    var odd = card('e', Other('hologram'), []);
    Assert.equals(1, Filters.apply([odd], {type: Other('hologram'), tags: []}).length);
    Assert.equals(0, Filters.apply([odd], {type: Image, tags: []}).length);
  }

  function testTagCloudIsOrderedByFrequency() {
    Assert.same(['nature', 'blue'], Filters.tagCloud(corpus, 2));
  }

  function testExactSearchMatchesRankAboveSemanticOnes() {
    var result:SearchResult = {cards: corpus, exactIds: ['c']};
    Assert.same(['c', 'a', 'b', 'd'], Filters.rankSearch(result).map(c -> c.id));
  }

  function testShuffleIsAPermutationAndIsSeedStable() {
    var once = Filters.shuffle(corpus, 42).map(c -> c.id);
    var twice = Filters.shuffle(corpus, 42).map(c -> c.id);
    Assert.same(once, twice);
    once.sort(Reflect.compare);
    Assert.same(['a', 'b', 'c', 'd'], once);
  }

  function testShuffleDealsEveryCardOnceBeforeRepeating() {
    var seen = new Map<String, Int>();
    for (c in Filters.shuffle(corpus, 7))
      seen[c.id] = (seen.exists(c.id) ? seen[c.id] : 0) + 1;
    for (id in seen.keys())
      Assert.equals(1, seen[id], 'card $id was dealt more than once');
  }

  /** A fresh deck must not open on the card the last deck just closed with. */
  function testReshuffleNeverRepeatsTheCardOnScreen() {
    for (seed in 1...40) {
      var last = corpus[seed % corpus.length];
      var deck = Filters.reshuffleAvoiding(corpus, seed, last);
      Assert.notEquals(last.id, deck[0].id, 'seed $seed repeated ${last.id}');
    }
  }
}
