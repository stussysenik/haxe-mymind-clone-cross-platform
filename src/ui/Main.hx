package ui;

import coconut.ui.Renderer;
import core.AppModel;
import core.Routes;
import js.Browser;
import ui.Platform.BrowserStorage;
import ui.Platform.FetchHttp;

class Main {
  static function main() {
    var model = new AppModel({
      http: new FetchHttp(),
      storage: new BrowserStorage(),
      baseUrl: Platform.apiBaseUrl()
    });
    model.restore();

    bindHash(model);
    bindTheme(model);
    bindKeys(model);
    bindPolling(model);
    Renderer.mount(Browser.document.getElementById('app'), '<Shell model={model}/>');
  }

  /**
    The `dark:` variants every view carries key off a class on <html>. The
    inline script in index.html sets it before first paint; this keeps it
    true for the rest of the session.
  **/
  static function bindTheme(model:AppModel) {
    model.observables.dark.bind(dark -> {
      Browser.document.documentElement.classList.toggle('dark', dark);
    });
  }

  /** Esc closes the detail overlay; Cmd/Ctrl+A opens the add box — except while typing, where it must stay
      select-all. Guests can look but not capture. */
  static function bindKeys(model:AppModel) {
    Browser.window.addEventListener('keydown', (e:js.html.KeyboardEvent) -> {
      if (e.key == 'Escape' && model.route.match(Detail(_))) {
        model.closeDetail();
        return;
      }
      if (!(e.metaKey || e.ctrlKey) || e.key.toLowerCase() != 'a') return;
      var focus = Browser.document.activeElement;
      var typing = focus != null && (focus.nodeName == 'INPUT' || focus.nodeName == 'TEXTAREA');
      if (typing || !model.signedIn) return;
      e.preventDefault();
      model.openAdd();
    });
  }

  /**
    Enrichment loop per design D4: every 2s re-fetch the cards this session
    captured that are still pending, and give up on any card after 60s —
    `pollWatched` itself settles tiles in place and drops the done ones.
  **/
  static function bindPolling(model:AppModel) {
    var ticks = new Map<String, Int>();
    Browser.window.setInterval(() -> {
      if (model.watched.length == 0) {
        ticks.clear();
        return;
      }
      for (id in model.watched) {
        var n = (ticks.exists(id) ? ticks[id] : 0) + 1;
        ticks[id] = n;
        if (n > MAX_POLLS) model.stopWatching(id);
      }
      model.pollWatched();
    }, POLL_MS);
  }

  static inline var POLL_MS = 2000;
  static inline var MAX_POLLS = 30; // 30 × 2s = the 60s cap

  /**
    The hash and `model.route` mirror each other. Both directions are guarded
    by an equality check, so neither can drive the other into a loop.
  **/
  static function bindHash(model:AppModel) {
    function fromHash()
      model.go(Routes.parse(Browser.location.hash));

    Browser.window.addEventListener('hashchange', _ -> fromHash());
    fromHash();

    model.observables.route.bind(route -> {
      var wanted = Routes.print(route);
      if (Browser.location.hash != wanted) Browser.location.hash = wanted;
    });
  }
}
