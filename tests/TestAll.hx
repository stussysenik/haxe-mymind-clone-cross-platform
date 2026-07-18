import utest.Assert;
import utest.Runner;
import utest.ui.Report;

class TestAll {
  static function main() {
    var runner = new Runner();
    runner.addCase(new TestDecode());
    runner.addCase(new TestApi());
    runner.addCase(new TestFilters());
    runner.addCase(new TestRoutes());
    runner.addCase(new TestAppModel());
    runner.addCase(new TestCapture());
    runner.addCase(new TestFixtures());
    Report.create(runner);
    runner.run();
  }
}

class TestScaffold extends utest.Test {
  function testHarnessRuns() {
    Assert.isTrue(true);
  }
}
