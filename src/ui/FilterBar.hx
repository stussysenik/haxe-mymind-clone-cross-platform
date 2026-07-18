package ui;

import core.Api;
import core.AppModel;
import core.Filters;
import core.Model;

/**
  Type chips plus the currently-active tags. Every affordance is a single
  model call that flips the filter and refetches from the server.
**/
class FilterBar extends coconut.ui.View {
  @:attribute var model:AppModel;

  function render() '
    <div class="flex flex-wrap items-center gap-1.5 mb3 font-sans text-sm">
      <button class={model.filter.type == null ? onCls : offCls} onclick={model.applyType(null)}>
        All
      </button>
      <for {t in types}>
        <button class={active(t) ? onCls : offCls} onclick={model.applyType(t)}>
          {label(t)}
        </button>
      </for>
      <for {tag in model.filter.tags}>
        <button class="chip bg-accent text-white border-none cursor-pointer"
                title="Remove this tag" onclick={model.applyTagToggle(tag)}>
          {"#" + tag + " ×"}
        </button>
      </for>
      <if {!Filters.isEmpty(model.filter)}>
        <button class="border-none bg-transparent cursor-pointer font-sans text-xs text-muted dark:text-muted-dark underline"
                onclick={model.applyClearFilter()}>
          Clear
        </button>
      </if>
    </div>
  ';

  function active(t:CardType):Bool
    return model.filter.type != null && Api.typeParam(model.filter.type) == Api.typeParam(t);

  function label(t:CardType):String {
    var raw = Api.typeParam(t);
    return raw.charAt(0).toUpperCase() + raw.substr(1);
  }

  static final types = [Article, Image, Note, Product, Book, Video, Social, Movie, Audio];

  static final onCls = 'px-3 py-1 rounded-sm border-none cursor-pointer bg-fg dark:bg-fg-dark text-bg dark:text-bg-dark';
  static final offCls = 'px-3 py-1 rounded-sm border-none cursor-pointer bg-surface dark:bg-surface-dark text-muted dark:text-muted-dark hover:text-fg dark:hover:text-fg-dark';
}
