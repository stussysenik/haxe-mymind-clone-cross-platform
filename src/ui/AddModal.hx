package ui;

import core.AppModel;
import core.Capture;

/**
  The add box: one field, type auto-detected on save. Saving is optimistic —
  the modal closes immediately and the card is already in the feed; a failure
  rolls it back with a toast (all AppModel's doing).
**/
class AddModal extends coconut.ui.View {
  @:attribute var model:AppModel;

  @:state var text:String = '';

  function render() '
    <div>
      <div class="backdrop" onclick={model.closeAdd()}/>
      <div class="modal" role="dialog" aria-label="Add to your mind">
        <textarea class="input min-h-32 resize-y" autofocus
                  placeholder="Paste a link, an image URL, or write a note…"
                  value={text} oninput={setText} onkeydown={keys}/>
        <div class="flex items-center justify-between mt3">
          <span class="font-sans text-xs text-muted dark:text-muted-dark">⌘⏎ to save · Esc to close</span>
          <button class="btn-accent" onclick={save()} disabled={blank}>Save</button>
        </div>
      </div>
    </div>
  ';

  var blank(get, never):Bool;

  function get_blank():Bool
    return StringTools.trim(text) == '';

  function save() {
    if (blank) return;
    model.capture(Capture.detect(text));
    text = '';
    model.closeAdd();
  }

  function keys(e:js.html.KeyboardEvent) {
    if (e.key == 'Enter' && (e.metaKey || e.ctrlKey)) {
      e.preventDefault();
      save();
    } else if (e.key == 'Escape') model.closeAdd();
  }

  function setText(e:js.html.Event)
    text = (cast e.target : js.html.TextAreaElement).value;
}
