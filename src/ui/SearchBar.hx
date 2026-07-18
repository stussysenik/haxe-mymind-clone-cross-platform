package ui;

import core.AppModel;
import js.Browser;

/**
  Search-as-you-type over `/v1/search`. The text is view-local so keystrokes
  never wait on the network; only the debounced query reaches the model, which
  is what `model.query` then means — the search actually run, not what is
  being typed.
**/
class SearchBar extends coconut.ui.View {
  @:attribute var model:AppModel;

  @:state var text:String = '';

  var timer:Null<Int> = null;

  function render() '
    <div class="relative mb3">
      <input class="input pr-10" type="search" placeholder="Search your mind…"
             aria-label="Search your mind"
             value={text} oninput={type(event)} onkeydown={keys}/>
      <if {text != ""}>
        <button class="absolute right-2 top-1/2 -translate-y-1/2 bg-transparent border-none cursor-pointer text-muted dark:text-muted-dark font-sans text-sm"
                aria-label="Clear search" onclick={clear()}>
          ✕
        </button>
      </if>
    </div>
  ';

  function type(e:js.html.Event) {
    text = (cast e.target : js.html.InputElement).value;
    schedule(text);
  }

  function keys(e:js.html.KeyboardEvent) {
    if (e.key == 'Escape') clear();
  }

  /** Esc and ✕ are the same intent: back to the feed, immediately. */
  function clear() {
    text = '';
    cancel();
    model.runSearch('');
  }

  /** Only the last keystroke of a burst spends a request. */
  function schedule(q:String) {
    cancel();
    timer = Browser.window.setTimeout(() -> {
      timer = null;
      model.runSearch(StringTools.trim(q));
    }, DEBOUNCE_MS);
  }

  function cancel() {
    if (timer != null) Browser.window.clearTimeout(timer);
    timer = null;
  }

  /** A view can outlive its pending timer; the timer must not outlive it. */
  function viewWillUnmount()
    cancel();

  static inline var DEBOUNCE_MS = 300;
}
