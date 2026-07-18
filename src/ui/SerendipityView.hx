package ui;

import core.AppModel;
import js.Browser;

/**
  One card at a time, in an order you did not choose. Arrows and swipes move
  through the dealt deck; running off the end deals a new one rather than
  ending, so the mode has no last page.
**/
class SerendipityView extends coconut.ui.View {
  @:attribute var model:AppModel;

  var touchX:Float = 0;

  function render() '
    <div class="flex flex-col items-center gap-4 py-6"
         ontouchstart={startSwipe} ontouchend={endSwipe}>
      <if {model.focusCard == null}>
        <section class="empty-hero">
          <if {model.loading}>
            <div class="w-full max-w-xl h-80 rounded-lg shimmer"/>
          <else>
            <h2 class="font-display text-xl m-0">Nothing to wander through yet</h2>
            <p class="font-sans text-sm m-0">Keep a few things first, then come back.</p>
          </if>
        </section>
      <else>
        <div class="w-full max-w-xl">
          <CardTile card={model.focusCard}
                    onOpen={c -> model.go(Detail(c.id))}
                    onTag={t -> if (!model.isGuest) model.applyTagToggle(t)}/>
        </div>
        <div class="flex items-center gap-3 font-sans text-sm">
          <button class="btn" onclick={model.prevCard()} disabled={model.deckAt == 0}
                  aria-label="Previous card">←</button>
          <span class="text-muted dark:text-muted-dark">{position}</span>
          <button class="btn" onclick={advance()} aria-label="Next card">→</button>
          <button class="btn ml-2" onclick={reshuffle()}>Reshuffle</button>
        </div>
      </if>
    </div>
  ';

  /** The deck is dealt from whatever the feed has already loaded. */
  function viewDidMount() {
    if (model.cards.length == 0) model.load();
    model.deal(seed());
    Browser.window.addEventListener('keydown', arrows);
  }

  function viewWillUnmount()
    Browser.window.removeEventListener('keydown', arrows);

  function arrows(e:js.html.KeyboardEvent) {
    if (e.key == 'ArrowRight') advance();
    else if (e.key == 'ArrowLeft') model.prevCard();
  }

  function advance()
    model.nextCard(seed());

  function reshuffle()
    model.deal(seed());

  function startSwipe(e:js.html.TouchEvent)
    touchX = e.changedTouches[0].clientX;

  /** A deliberate horizontal drag, not a tap or a scroll. */
  function endSwipe(e:js.html.TouchEvent) {
    var dx = e.changedTouches[0].clientX - touchX;
    if (dx < -SWIPE_PX) advance();
    else if (dx > SWIPE_PX) model.prevCard();
  }

  var position(get, never):String;

  function get_position():String
    return '${model.deckAt + 1} / ${model.deck.length}';

  /** Only the deal order is random; where it lands is the model's business. */
  static function seed():Int
    return Std.int(Date.now().getTime() % 2147483647) | 1;

  static inline var SWIPE_PX = 60;
}
