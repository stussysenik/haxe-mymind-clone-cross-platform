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
    Renderer.mount(Browser.document.getElementById('app'), '<Shell model={model}/>');
  }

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
