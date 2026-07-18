package core;

import tink.core.Promise;

typedef HttpRequest = {
  final method:String;
  final url:String;
  final headers:Map<String, String>;
  final ?body:String;
}

typedef HttpResponse = {
  final status:Int;
  final body:String;
}

/**
  The only seam between `core/` and the outside world. The app build supplies
  a fetch-backed implementation; tests supply a recorder. Keeping this an
  interface is what lets every Api test run headless under Node.
**/
interface Http {
  function request(req:HttpRequest):Promise<HttpResponse>;
}
