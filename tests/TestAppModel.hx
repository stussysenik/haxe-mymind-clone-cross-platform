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

  function testLoadPopulatesCardsAndSettlesLoading() {
    var t = pagedModel(3);
    Assert.isTrue(t.model.loading);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    Assert.equals(2, t.model.cards.length);
    Assert.equals(3, t.model.total);
    Assert.isFalse(t.model.loading);
  }

  function testLoadMoreAppendsUntilTotalThenStopsCallingOut() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.loadMore();
    Assert.equals(3, t.model.cards.length);
    Assert.stringContains('offset=2', t.http.last.url);

    var callsBefore = t.http.calls.length;
    t.model.loadMore();
    Assert.equals(callsBefore, t.http.calls.length);
  }

  /** Mock backend: signin plus a 2-then-1 card feed of `total` cards. */
  static function pagedModel(total:Int) {
    var http = new MockHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      var page = req.url.indexOf('offset=0') >= 0
        ? [cardJson('c1'), cardJson('c2')]
        : [cardJson('c3')];
      return {status: 200, body: '{"cards":[' + page.join(',') + '],"total":$total}'};
    });
    var storage = new MemoryStorage();
    return {
      http: http,
      storage: storage,
      model: new AppModel({http: http, storage: storage, baseUrl: 'https://api.test'})
    };
  }

  static function cardJson(id:String):String
    return '{"id":"$id","user_id":"u","type":"note","content":"note $id",'
      + '"enrichment_status":"done","created_at":"t","updated_at":"t"}';

  function testApplyTypeRefetchesWithTypeParam() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    t.model.applyType(Image);
    Assert.stringContains('type=image', t.http.last.url);
    Assert.stringContains('offset=0', t.http.last.url);
    Assert.isFalse(t.model.loading);
  }

  function testApplyTagToggleAndClearRoundTrip() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.applyTagToggle('nature');
    Assert.stringContains('tag=nature', t.http.last.url);

    t.model.applyClearFilter();
    Assert.isFalse(t.http.last.url.indexOf('tag=') >= 0);
    Assert.isFalse(t.http.last.url.indexOf('type=') >= 0);
  }

  function testCaptureReplacesOptimisticCardAndWatchesPendingOne() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"srv1","user_id":"u","type":"note","content":"kept",'
          + '"enrichment_status":"pending","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'kept'});

    Assert.equals(1, model.cards.length);
    switch model.cards.first() {
      case Some(c): Assert.equals('srv1', c.id);
      case None: Assert.fail('captured card missing');
    }
    Assert.equals(1, model.total);
    Assert.isTrue(model.watched.exists(id -> id == 'srv1'));
  }

  function testCaptureRollsBackAndToastsOnFailure() {
    var t = pagedModel(3);
    t.model.signIn('a@b.c', 'secret');
    t.model.load();
    var before = t.model.cards.length;

    var failing = new AppModel({
      http: new MockHttp(req -> req.url.indexOf('/auth/') >= 0
        ? {status: 200, body: '{"token":"t"}'}
        : {status: 500, body: 'boom'}),
      storage: new MemoryStorage(),
      baseUrl: 'https://api.test'
    });
    failing.signIn('a@b.c', 'secret');
    failing.capture({type: Note, content: 'lost'});
    Assert.equals(0, failing.cards.length);
    Assert.notNull(failing.toast);
    Assert.equals(before, t.model.cards.length);
  }

  function testPollSettlesEnrichedCardInPlaceAndStopsWatchingIt() {
    var enriched = false;
    var http = new MockHttp(req -> {
      if (req.url.indexOf('/auth/') >= 0) return {status: 200, body: '{"token":"t"}'};
      var status = enriched ? 'done' : 'pending';
      var body = '{"id":"srv1","user_id":"u","type":"note","content":"kept",'
        + '"enrichment_status":"$status","created_at":"t","updated_at":"t"}';
      return {status: 200, body: body};
    });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'kept'});

    model.pollWatched();
    Assert.equals(1, model.watched.length);

    enriched = true;
    model.pollWatched();
    Assert.equals(0, model.watched.length);
    switch model.cards.first() {
      case Some(c): Assert.same(core.Model.Enrichment.Done, c.enrichment);
      case None: Assert.fail('card vanished during poll');
    }

    var calls = http.calls.length;
    model.pollWatched();
    Assert.equals(calls, http.calls.length);
  }

  function testStopWatchingGivesUpOnACard() {
    var http = new MockHttp(req -> req.url.indexOf('/auth/') >= 0
      ? {status: 200, body: '{"token":"t"}'}
      : {
        status: 200,
        body: '{"id":"p1","user_id":"u","type":"note","content":"c",'
          + '"enrichment_status":"pending","created_at":"t","updated_at":"t"}'
      });
    var model = new AppModel({http: http, storage: new MemoryStorage(), baseUrl: 'https://api.test'});
    model.signIn('a@b.c', 'secret');
    model.capture({type: Note, content: 'c'});
    Assert.equals(1, model.watched.length);
    model.stopWatching('p1');
    Assert.equals(0, model.watched.length);
  }

  function testContinueAsGuestBrowsesWithoutToken() {
    var t = modelReturning(200, '{}');
    t.model.continueAsGuest();
    Assert.same(Guest, t.model.auth);
    Assert.isTrue(t.model.isGuest);
    Assert.isNull(t.storage.get(TOKEN_KEY));
  }
}
