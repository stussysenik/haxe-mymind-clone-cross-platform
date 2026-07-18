import core.AppModel;
import core.Model;
import core.Storage.MemoryStorage;
import utest.Assert;
import TestApi.MockHttp;

/** Headless auth-surface coverage: every transition the auth gate calls. */
class TestAppModel extends utest.Test {
  static inline var TOKEN_KEY = 'mymind-token';

  static function modelReturning(status:Int, body:String) {
    var storage = new MemoryStorage();
    var model = new AppModel({
      http: new MockHttp(_ -> {status: status, body: body}),
      storage: storage,
      baseUrl: 'https://api.test'
    });
    return {model: model, storage: storage};
  }

  function testRestoreWithPersistedTokenSignsIn() {
    var t = modelReturning(200, '{}');
    t.storage.set(TOKEN_KEY, 'jwt-persisted');
    t.storage.set('mymind-theme', 'dark');
    t.model.restore();
    Assert.same(SignedIn('jwt-persisted'), t.model.auth);
    Assert.isTrue(t.model.dark);
  }

  function testRestoreWithoutTokenStaysSignedOut() {
    var t = modelReturning(200, '{}');
    t.model.restore();
    Assert.same(SignedOut, t.model.auth);
    Assert.isFalse(t.model.dark);
  }

  function testSignInSuccessPersistsTokenAndRoutesToFeed() {
    var t = modelReturning(200, '{"token":"jwt-fresh"}');
    t.model.go(Signin);
    t.model.signIn('a@b.c', 'secret');
    Assert.same(SignedIn('jwt-fresh'), t.model.auth);
    Assert.equals('jwt-fresh', t.storage.get(TOKEN_KEY));
    Assert.same(Feed, t.model.route);
    Assert.isNull(t.model.error);
  }

  function testSignInFailureSetsErrorAndStoresNothing() {
    var t = modelReturning(401, 'bad credentials');
    t.model.go(Signin);
    t.model.signIn('a@b.c', 'wrong');
    Assert.same(SignedOut, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
    Assert.notNull(t.model.error);
  }

  function testSignUpSuccessPersistsTokenAndRoutesToFeed() {
    var t = modelReturning(200, '{"token":"jwt-new"}');
    t.model.signUp('new@b.c', 'secret');
    Assert.same(SignedIn('jwt-new'), t.model.auth);
    Assert.equals('jwt-new', t.storage.get(TOKEN_KEY));
    Assert.same(Feed, t.model.route);
  }

  function testSignOutDropsTokenAndRoutesToSignin() {
    var t = modelReturning(200, '{"token":"jwt"}');
    t.model.signIn('a@b.c', 'secret');
    t.model.signOut();
    Assert.same(SignedOut, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
  }

  function testUnauthorizedLoadExpiresSession() {
    var t = modelReturning(401, 'unauthorized');
    t.storage.set(TOKEN_KEY, 'stale');
    t.model.restore();
    t.model.load();
    Assert.same(SessionExpired, t.model.auth);
    Assert.isNull(t.storage.get(TOKEN_KEY));
    Assert.same(Signin, t.model.route);
  }

  function testContinueAsGuestBrowsesWithoutToken() {
    var t = modelReturning(200, '{}');
    t.model.continueAsGuest();
    Assert.same(Guest, t.model.auth);
    Assert.isTrue(t.model.isGuest);
    Assert.isNull(t.storage.get(TOKEN_KEY));
  }
}
