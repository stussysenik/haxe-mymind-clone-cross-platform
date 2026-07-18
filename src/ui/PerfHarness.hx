package ui;

import coconut.ui.Renderer;
import core.AppModel;
import core.Fixtures;
import core.Http;
import core.Model;
import core.Storage;
import js.Browser;
import tink.core.Promise;

/**
  Mounts the real `FeedView` against generated fixtures.

  The seam used here is the one the app already has: `AppModel` takes an
  injected `Http`, so the harness replaces the *transport* and nothing else.
  `FeedView`, `CardTile`, and the masonry CSS under measurement are the shipped
  ones — a harness that forked the view would measure a view nobody runs.

  Query params: `?n=` corpus size (default 400), `?seed=` fixture seed,
  `?guest=1` to drop FilterBar/SpacesRow.

  Read `www/perf.html` for how to drive it.
**/
class PerfHarness {
  static function main() {
    var q = params();
    var corpus = intParam(q, 'n', 400);
    var seed = intParam(q, 'seed', 1);

    var storage = new MemoryStorage();
    // Seeded rather than signed-in through the API: auth latency is not part of
    // the frame budget, and the signed-in feed is the one with the most chrome.
    if (!q.exists('guest')) storage.set('mymind-token', 'perf-harness-token');

    var model = new AppModel({
      http: new FixtureHttp(corpus, seed),
      storage: storage,
      baseUrl: 'http://perf.invalid'
    });
    model.restore();
    if (q.exists('guest')) model.continueAsGuest();

    Renderer.mount(Browser.document.getElementById('app'), '<FeedView model={model}/>');
    expose(model, corpus);
  }

  /**
    The trace script drives the feed through these rather than through synthetic
    clicks, so an interaction's cost is not confounded by hit-testing or by the
    button scrolling out of view at high card counts.
  **/
  static function expose(model:AppModel, corpus:Int) {
    var api:Dynamic = {};
    api.loadMore = () -> model.loadMore();
    api.toggleTag = (t:String) -> model.applyTagToggle(t);
    api.cardCount = () -> model.cards.length;
    api.corpus = corpus;
    // Frame timing is read after the DOM settles; the driver polls this.
    api.settled = () -> !model.loading;
    Reflect.setField(Browser.window, 'perf', api);
  }

  static function params():Map<String, String> {
    var out = new Map<String, String>();
    var search = Browser.location.search;
    if (search.length < 2) return out;
    for (pair in search.substr(1).split('&')) {
      var kv = pair.split('=');
      if (kv[0].length > 0) out[kv[0]] = kv.length > 1 ? kv[1] : '1';
    }
    return out;
  }

  static function intParam(q:Map<String, String>, key:String, fallback:Int):Int {
    var raw = q[key];
    if (raw == null) return fallback;
    var n = Std.parseInt(raw);
    return n != null && n > 0 ? n : fallback;
  }
}

/**
  Serves generated pages with no network and no latency.

  Resolving immediately is deliberate: this change measures frame cost, and
  holding response time at zero keeps a slow fixture from being mistaken for a
  slow render. Feed behaviour under a slow API is explicitly out of scope.
**/
private class FixtureHttp implements Http {
  final corpus:Int;
  final seed:Int;

  public function new(corpus:Int, seed:Int) {
    this.corpus = corpus;
    this.seed = seed;
  }

  public function request(req:HttpRequest):Promise<HttpResponse> {
    return Promise.resolve({status: 200, body: body(req.url)});
  }

  function body(url:String):String {
    if (url.indexOf('/search') >= 0) {
      // Search ranking is a `core` concern with its own tests; the feed harness
      // only needs the shape to be valid so the view can render it.
      return '{"cards":[],"exact_ids":[]}';
    }
    var offset = queryInt(url, 'offset', 0);
    var limit = queryInt(url, 'limit', 40);
    var remaining = corpus - offset;
    var count = remaining < 0 ? 0 : (remaining < limit ? remaining : limit);
    return Fixtures.cardsJson(count, seed, offset, corpus);
  }

  static function queryInt(url:String, key:String, fallback:Int):Int {
    var at = url.indexOf('$key=');
    if (at < 0) return fallback;
    var rest = url.substr(at + key.length + 1);
    var end = rest.indexOf('&');
    var n = Std.parseInt(end < 0 ? rest : rest.substr(0, end));
    return n != null ? n : fallback;
  }
}
