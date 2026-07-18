import core.AppModel.Route;
import core.Routes;
import utest.Assert;

class TestRoutes extends utest.Test {
  function testEveryRouteSurvivesARoundTrip() {
    var all:Array<Route> = [
      Feed, Serendipity, Archive, Trash, Settings, Signin, Signup, Detail('card-123')
    ];
    for (route in all)
      Assert.isTrue(Type.enumEq(Routes.parse(Routes.print(route)), route), Std.string(route));
  }

  function testRootFormsAllMeanFeed() {
    for (hash in ['', '#', '#/', '/', '#/////'])
      Assert.isTrue(Routes.parse(hash).match(Feed), hash);
  }

  function testUnknownPathFallsBackToFeed() {
    Assert.isTrue(Routes.parse('#/nowhere').match(Feed));
  }

  function testDetailCarriesTheId() {
    switch Routes.parse('#/card/abc-def') {
      case Detail(id): Assert.equals('abc-def', id);
      case other: Assert.fail('expected Detail, got ' + other);
    }
  }

  function testDetailWithoutAnIdIsNotADeadRoute() {
    Assert.isTrue(Routes.parse('#/card/').match(Feed));
  }

  function testTrailingSlashIsIgnored() {
    Assert.isTrue(Routes.parse('#/archive/').match(Archive));
  }
}
