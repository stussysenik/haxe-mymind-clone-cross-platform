package core;

/**
  Deterministic card generation for the perf harness.

  Emits *wire JSON* rather than `Card` values on purpose: the harness must
  drive the same `Decode` path the network drives, or it measures a pipeline
  that does not ship.

  What is varied is what makes masonry expensive — tile height. Image presence,
  aspect ratio, title and body length, and tag count all move a tile's height,
  so a generated page reflows like a real one. Uniform cards would produce a
  flattering baseline.

  Deliberate omission: real API cards carry a 1536-float `embedding` the client
  never reads. It is excluded here, so measured load-more decode cost is a
  *floor*, not a ceiling. Stated rather than silently assumed, because the
  omission flatters the result.
**/
class Fixtures {
  /**
    `count` cards as an API list page. `start` offsets ids so successive pages
    never collide — load-more must append genuinely new cards. Same `seed` and
    `start` always yield byte-identical output.

    `total` reports the corpus size the page is a window into; it defaults to
    "this page is everything". The harness passes the real corpus size so the
    feed keeps offering Load more.
  **/
  public static function cardsJson(count:Int, seed:Int = 1, start:Int = 0, ?total:Int):String {
    var rng = new Rng(seed + start);
    return haxe.Json.stringify({
      cards: [for (i in 0...count) card(start + i, rng)],
      total: total != null ? total : start + count
    });
  }

  static function card(index:Int, rng:Rng):Dynamic {
    var kind = TYPES[rng.upTo(TYPES.length)];
    var hasImage = kind == 'image' || kind == 'video' || rng.upTo(100) < 45;
    var isNote = kind == 'note' && !hasImage;
    var id = 'fixture-${StringTools.hex(index, 8).toLowerCase()}';

    var o:Dynamic = {
      id: id,
      user_id: 'fixture-user',
      type: kind,
      title: isNote ? null : title(rng),
      content: body(rng, isNote),
      tags: [for (t in 0...rng.upTo(7)) TAGS[rng.upTo(TAGS.length)]],
      dupe_count: rng.upTo(20) == 0 ? 2 : 1,
      enrichment_status: switch rng.upTo(100) {
        case n if (n < 8): 'pending';
        case n if (n < 11): 'failed';
        default: 'done';
      },
      created_at: stamp(index),
      updated_at: stamp(index)
    };

    // A note has no link and no media: it renders as pure typography, which is
    // the cheapest tile and must stay represented in the mix.
    if (!isNote) {
      var domain = DOMAINS[rng.upTo(DOMAINS.length)];
      o.url = 'https://$domain/$id';
      o.metadata = {domain: domain, favicon: 'https://$domain/favicon.ico'};
      if (hasImage) {
        var ratio = RATIOS[rng.upTo(RATIOS.length)];
        o.image_url = 'https://$domain/i/$id.jpg';
        o.metadata.image_width = ratio[0];
        o.metadata.image_height = ratio[1];
      }
    }
    return o;
  }

  static function title(rng:Rng):String {
    return words(rng, 2 + rng.upTo(7));
  }

  /** Body length is the dominant driver of tile height for text-led cards. */
  static function body(rng:Rng, isNote:Bool):String {
    return words(rng, isNote ? 8 + rng.upTo(60) : 6 + rng.upTo(34));
  }

  static function words(rng:Rng, n:Int):String {
    return [for (_ in 0...n) LEXICON[rng.upTo(LEXICON.length)]].join(' ');
  }

  /** Descending, so generated pages sort newest-first like the API's. */
  static function stamp(index:Int):String {
    var t = Date.fromTime(EPOCH - index * 3600.0 * 1000);
    return DateTools.format(t, '%Y-%m-%dT%H:%M:%SZ');
  }

  static final EPOCH = 1752796800000.0; // 2025-07-18T00:00:00Z, fixed for determinism

  static final TYPES = ['article', 'image', 'note', 'product', 'book', 'video', 'social'];

  static final DOMAINS = [
    'example.com', 'images.unsplash.com', 'news.ycombinator.com',
    'arxiv.org', 'github.com', 'youtube.com'
  ];

  /** Real-world aspect ratios, including the tall ones that stretch a column. */
  static final RATIOS = [
    [1600, 900], [1200, 800], [1080, 1080], [800, 1200], [1600, 2400], [1920, 1080]
  ];

  static final TAGS = [
    'nature', 'design', 'code', 'reading', 'travel', 'food', 'music',
    'research', 'ideas', 'archive', 'work', 'inspiration'
  ];

  static final LEXICON = [
    'quiet', 'lake', 'signal', 'render', 'frame', 'budget', 'column',
    'memory', 'gradient', 'harbor', 'system', 'threshold', 'paper',
    'orbit', 'lantern', 'draft', 'meridian', 'compile', 'texture', 'slate'
  ];
}

/**
  xorshift32. Haxe's `Random` cannot be seeded portably, and a committed
  baseline is worthless if the fixtures differ between runs.
**/
private class Rng {
  var state:Int;

  public function new(seed:Int) {
    // A zero state is a fixed point for xorshift — it would emit only zeros.
    this.state = seed == 0 ? 0x9e3779b9 : seed;
  }

  public function upTo(n:Int):Int {
    state ^= state << 13;
    state ^= state >>> 17;
    state ^= state << 5;
    return (state >>> 1) % n;
  }
}
