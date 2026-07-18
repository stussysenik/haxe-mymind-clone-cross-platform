package ui;

import core.Http;
import core.Model.ApiError;
import core.Storage;
import js.Browser;
import tink.core.Promise;

/**
  The browser end of the two seams `core/` declares. Nothing else in `ui/`
  talks to the network or to persistence.
**/
class FetchHttp implements Http {
  public function new() {}

  public function request(req:HttpRequest):Promise<HttpResponse> {
    var headers = {};
    for (name => value in req.headers)
      Reflect.setField(headers, name, value);

    return Promise.irreversible((resolve, reject) -> {
      Browser.window.fetch(req.url, {
        method: req.method,
        headers: cast headers,
        body: req.body
      })
        .then(res -> res.text().then(body -> resolve(({status: res.status, body: body} : HttpResponse))))
        .catchError(e -> reject(
          tink.core.Error.withData('Network request failed', ApiError.Network(Std.string(e)))
        ));
    });
  }
}

class BrowserStorage implements Storage {
  public function new() {}

  public function get(key:String):Null<String>
    return Browser.getLocalStorage().getItem(key);

  public function set(key:String, value:String):Void
    Browser.getLocalStorage().setItem(key, value);

  public function remove(key:String):Void
    Browser.getLocalStorage().removeItem(key);
}

class Platform {
  /**
    Vite substitutes `__MYMIND_API_URL__` at build time — empty during `dev`,
    where requests go through the `/v1` proxy instead of cross-origin.
  **/
  public static function apiBaseUrl():String {
    var url:String = js.Syntax.code('(typeof __MYMIND_API_URL__ === "string" ? __MYMIND_API_URL__ : "")');
    return url;
  }
}
