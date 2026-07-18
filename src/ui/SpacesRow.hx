package ui;

import core.AppModel;
import core.Filters;

/**
  A space is the filter you are already looking at, given a name. So the row
  offers to save only when there is something to save, and reopening one is
  the same call the filter bar makes.
**/
class SpacesRow extends coconut.ui.View {
  @:attribute var model:AppModel;

  @:state var naming:Bool = false;
  @:state var name:String = '';

  function render() '
    <div class="flex flex-wrap items-center gap-1.5 mb3 font-sans text-sm">
      <for {space in model.spaces}>
        <span class="inline-flex items-center rounded-sm overflow-hidden bg-surface dark:bg-surface-dark">
          <button class="px-3 py-1 border-none bg-transparent cursor-pointer text-fg dark:text-fg-dark"
                  onclick={model.applySpace(space.id)}>
            {space.name}
          </button>
          <button class="px-2 py-1 border-none bg-transparent cursor-pointer text-muted dark:text-muted-dark"
                  aria-label={"Delete " + space.name} onclick={model.deleteSpace(space.id)}>
            ×
          </button>
        </span>
      </for>
      <if {naming}>
        <form class="inline-flex items-center gap-1" onsubmit={submit}>
          <input class="input w-40 py-1" autofocus placeholder="Name this space"
                 value={name} oninput={setName} onkeydown={keys}/>
          <button class="btn py-1" type="submit" disabled={blank}>Save</button>
        </form>
      <elseif {!Filters.isEmpty(model.filter)}>
        <button class="border-none bg-transparent cursor-pointer font-sans text-xs text-muted dark:text-muted-dark underline"
                onclick={begin()}>
          Save this view
        </button>
      </if>
    </div>
  ';

  var blank(get, never):Bool;

  function get_blank():Bool
    return StringTools.trim(name) == '';

  function begin() {
    name = '';
    naming = true;
  }

  function submit(e:js.html.Event) {
    e.preventDefault();
    if (blank) return;
    model.saveSpace(StringTools.trim(name));
    naming = false;
  }

  function keys(e:js.html.KeyboardEvent) {
    if (e.key == 'Escape') naming = false;
  }

  function setName(e:js.html.Event)
    name = (cast e.target : js.html.InputElement).value;
}
