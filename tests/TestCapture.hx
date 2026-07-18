import core.Capture;
import utest.Assert;

class TestCapture extends utest.Test {
  function testBareUrlBecomesALink() {
    var draft = Capture.detect('  https://example.com/article  ');
    Assert.same(core.Model.CardType.Article, draft.type);
    Assert.equals('https://example.com/article', draft.url);
    Assert.isNull(draft.content);
  }

  function testImageUrlBecomesAnImage() {
    var draft = Capture.detect('https://cdn.example.com/pic.JPG?w=800#frag');
    Assert.same(core.Model.CardType.Image, draft.type);
    Assert.equals('https://cdn.example.com/pic.JPG?w=800#frag', draft.imageUrl);
    Assert.isNull(draft.url);
  }

  function testProseMentioningAUrlStaysANote() {
    var draft = Capture.detect('read https://example.com later');
    Assert.same(core.Model.CardType.Note, draft.type);
    Assert.equals('read https://example.com later', draft.content);
  }

  function testPlainTextBecomesANote() {
    var draft = Capture.detect('an idea worth keeping');
    Assert.same(core.Model.CardType.Note, draft.type);
    Assert.equals('an idea worth keeping', draft.content);
  }
}
