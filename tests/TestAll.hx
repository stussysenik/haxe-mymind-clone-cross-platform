import utest.Assert;
import utest.Runner;
import utest.ui.Report;

class TestAll {
  static function main() {
    var runner = new Runner();
    runner.addCase(new TestScaffold());
    Report.create(runner);
    runner.run();
  }
}

class TestScaffold extends utest.Test {
  function testHarnessRuns() {
    Assert.isTrue(true);
  }
}
