import core.Api;
import core.Http;
import core.Model;
import utest.Assert;

/** Records what the client asked for and replays a canned response. */
class MockHttp implements Http {
  public var calls:Array<HttpRequest> = [];
  var reply:HttpRequest->HttpResponse;

  public function new(reply:HttpRequest->HttpResponse) {
    this.reply = reply;
  }

  public function request(req:HttpRequest):tink.core.Promise<HttpResponse> {
    calls.push(req);
    return reply(req);
  }

  public var last(get, never):HttpRequest;

  function get_last():HttpRequest
    return calls[calls.length - 1];
}

class TestApi extends utest.Test {
  static final OK_PAGE = '{"cards":[],"total":0}';

  static function apiReturning(status:Int, body:String, ?token:String) {
    var http = new MockHttp(_ -> {status: status, body: body});
    return {http: http, api: new Api('https://api.test', http, token)};
  }

  function testBuildsFeedQueryFromFilters() {
    var t = apiReturning(200, OK_PAGE, 'tok');
    t.api.cards({view: Active, type: Image, tag: 'nature', limit: 24, offset: 48});
    var url = t.http.last.url;
    Assert.stringContains('https://api.test/v1/cards?', url);
    Assert.stringContains('view=active', url);
    Assert.stringContains('type=image', url);
    Assert.stringContains('tag=nature', url);
    Assert.stringContains('limit=24', url);
    Assert.stringContains('offset=48', url);
  }

  function testOmitsAbsentFilters() {
    var t = apiReturning(200, OK_PAGE, 'tok');
    t.api.cards({view: Archived});
    Assert.stringContains('view=archived', t.http.last.url);
    Assert.isFalse(t.http.last.url.indexOf('type=') >= 0);
    Assert.isFalse(t.http.last.url.indexOf('tag=') >= 0);
  }

  function testSendsBearerTokenWhenSignedIn() {
    var t = apiReturning(200, OK_PAGE, 'tok-123');
    t.api.cards({view: Active});
    Assert.equals('Bearer tok-123', t.http.last.headers['Authorization']);
  }

  function testSendsNoAuthorizationHeaderWhenSignedOut() {
    var t = apiReturning(200, OK_PAGE);
    t.api.publicFeed();
    Assert.isNull(t.http.last.headers['Authorization']);
    Assert.stringContains('/v1/public/feed', t.http.last.url);
  }

  function testLifecycleRoutesAndVerbs() {
    var t = apiReturning(200, '{}', 'tok');
    t.api.archive('abc');
    Assert.equals('POST', t.http.last.method);
    Assert.stringContains('/v1/cards/abc/archive', t.http.last.url);

    t.api.restore('abc');
    Assert.stringContains('/v1/cards/abc/restore', t.http.last.url);

    t.api.delete('abc');
    Assert.equals('DELETE', t.http.last.method);
    Assert.stringContains('/v1/cards/abc', t.http.last.url);
  }

  function testPatchSendsOnlyChangedFields() {
    var t = apiReturning(200, '{}', 'tok');
    t.api.update('abc', {title: 'New title'});
    Assert.equals('PATCH', t.http.last.method);
    Assert.equals('{"title":"New title"}', t.http.last.body);
  }

  function testUnauthorizedMapsToSessionExpiry() {
    var t = apiReturning(401, 'unauthorized', 'stale');
    var captured:Null<ApiError> = null;
    t.api.cards({view: Active}).handle(o -> switch o {
      case Failure(e): captured = e.data;
      case Success(_): Assert.fail('401 must not resolve successfully');
    });
    Assert.same(Unauthorized, captured);
  }

  function testServerErrorCarriesStatusAndBody() {
    var t = apiReturning(500, 'boom', 'tok');
    var captured:Null<ApiError> = null;
    t.api.cards({view: Active}).handle(o -> switch o {
      case Failure(e): captured = e.data;
      case Success(_): Assert.fail('500 must not resolve successfully');
    });
    Assert.same(Status(500, 'boom'), captured);
  }

  function testDecodesSuccessfulResponse() {
    var t = apiReturning(200, '{"cards":[],"total":7}', 'tok');
    var total = -1;
    t.api.cards({view: Active}).handle(o -> switch o {
      case Success(page): total = page.total;
      case Failure(e): Assert.fail('unexpected failure: $e');
    });
    Assert.equals(7, total);
  }

  function testSigninPostsCredentialsAndReturnsToken() {
    var t = apiReturning(200, '{"token":"jwt-here"}');
    var got = null;
    t.api.signin('a@b.c', 'secret').handle(o -> switch o {
      case Success(token): got = token;
      case Failure(e): Assert.fail('unexpected failure: $e');
    });
    Assert.equals('jwt-here', got);
    Assert.equals('POST', t.http.last.method);
    Assert.stringContains('/v1/auth/signin', t.http.last.url);
    Assert.stringContains('secret', t.http.last.body);
  }
}
