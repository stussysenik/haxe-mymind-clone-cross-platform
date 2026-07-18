package ui;

import core.AppModel;
import core.Model;

/**
  The card, full size, over the feed it came from. Reads `model.detail` —
  never the feed list — so a deep link works identically to a click.

  Editing is a mode, not a per-field affordance: one Edit button swaps the
  read view for a form, and saving hands the whole patch to `model.edit`,
  which paints it immediately and rolls it back if the PATCH fails.
**/
class DetailOverlay extends coconut.ui.View {
  @:attribute var model:AppModel;

  @:state var editing:Bool = false;
  @:state var title:String = '';
  @:state var content:String = '';
  @:state var tags:String = '';

  function render() '
    <div>
      <div class="backdrop" onclick={model.closeDetail()}/>
      <article class="overlay-panel" role="dialog" aria-modal="true" aria-label={label}>
        <if {model.detail == null}>
          <div class="empty-hero">
            <if {model.detailError != null}>
              <h2 class="font-display text-xl m-0">That card would not open</h2>
              <p class="font-sans text-sm m-0" role="alert">{model.detailError}</p>
              <button class="btn" onclick={model.openDetail(cardId)}>Try again</button>
            <else>
              <div class="w-full h-64 rounded shimmer"/>
            </if>
          </div>
        <else>
          <if {model.detail.imageUrl != null}>
            <img class="w-full block object-contain max-h-[60vh] bg-surface dark:bg-surface-dark"
                 src={model.detail.imageUrl} alt={model.detail.displayTitle()}/>
          </if>
          <div class="pa4 flex flex-col gap-3">
            <if {editing}>
              <input class="input font-display text-xl" placeholder="Title" value={title} oninput={setTitle}/>
              <textarea class="input min-h-32 resize-y" placeholder="Notes" value={content} oninput={setContent}/>
              <input class="input" placeholder="Tags, comma separated" value={tags} oninput={setTags}/>
              <div class="flex items-center gap-2">
                <button class="btn-accent" onclick={save()}>Save</button>
                <button class="btn" onclick={editing = false}>Cancel</button>
              </div>
            <else>
              <h2 class="font-display text-2xl leading-snug m-0">{model.detail.displayTitle()}</h2>
              <if {model.detail.content != null}>
                <p class="card-body whitespace-pre-wrap m-0">{model.detail.content}</p>
              </if>
              <if {model.detail.url != null}>
                <a class="font-sans text-sm text-accent break-all" href={model.detail.url}
                   target="_blank" rel="noopener noreferrer">
                  {model.detail.metadata.domain != null ? model.detail.metadata.domain : model.detail.url}
                </a>
              </if>
              <if {model.detail.tags.length > 0}>
                <div class="chips">
                  <for {t in model.detail.tags}>
                    <span class="chip">{t}</span>
                  </for>
                </div>
              </if>
              <if {model.detail.enrichment == Pending}>
                <div class="chips"><span class="chip">enriching…</span></div>
              </if>
            </if>
            <if {!model.isGuest && !editing}>
              <div class="flex flex-wrap items-center gap-2 pt-2 border-t border-black/5 dark:border-white/5">
                <button class="btn" onclick={beginEditing()}>Edit</button>
                <if {model.listRoute == Feed}>
                  <button class="btn" onclick={model.archiveCard(cardId)}>Archive</button>
                </if>
                <if {model.listRoute != Feed}>
                  <button class="btn" onclick={model.restoreCard(cardId)}>Restore</button>
                </if>
                <if {model.listRoute != Trash}>
                  <button class="btn" onclick={model.deleteCard(cardId)}>Delete</button>
                </if>
                <button class="btn ml-auto" onclick={model.closeDetail()}>Close</button>
              </div>
            </if>
            <if {model.similar.length > 0}>
              <section class="pt-2 border-t border-black/5 dark:border-white/5">
                <h3 class="font-sans text-xs uppercase tracking-wide text-muted dark:text-muted-dark m-0 mb3">
                  Similar minds
                </h3>
                <div class="grid grid-cols-2 sm:grid-cols-3 gap-3">
                  <for {c in model.similar}>
                    <button class="flex flex-col gap-1 pa2 rounded text-left border-none cursor-pointer bg-surface dark:bg-surface-dark hover:opacity-80 transition-opacity"
                            onclick={model.go(Detail(c.id))}>
                      <if {c.imageUrl != null}>
                        <img class="w-full h-20 object-cover rounded-sm" src={c.imageUrl} alt="" loading="lazy"/>
                      </if>
                      <span class="font-sans text-xs leading-snug text-fg dark:text-fg-dark">{c.displayTitle()}</span>
                    </button>
                  </for>
                </div>
              </section>
            </if>
          </div>
        </if>
      </article>
    </div>
  ';

  function viewDidMount()
    model.openDetail(cardId);

  var cardId(get, never):String;

  function get_cardId():String
    return switch model.route {
      case Detail(id): id;
      default: '';
    }

  var label(get, never):String;

  function get_label():String
    return model.detail == null ? 'Loading card' : model.detail.displayTitle();

  /** The form starts from what is on screen, so Cancel is a true no-op. */
  function beginEditing() {
    var c = model.detail;
    title = c.title != null ? c.title : '';
    content = c.content != null ? c.content : '';
    tags = c.tags.toArray().join(', ');
    editing = true;
  }

  function save() {
    model.edit(cardId, {title: title, content: content, tags: splitTags(tags)});
    editing = false;
  }

  static function splitTags(raw:String):Array<String> {
    var out = [];
    for (part in raw.split(',')) {
      var tag = StringTools.trim(part);
      if (tag != '' && out.indexOf(tag) < 0) out.push(tag);
    }
    return out;
  }

  function setTitle(e:js.html.Event)
    title = (cast e.target : js.html.InputElement).value;

  function setContent(e:js.html.Event)
    content = (cast e.target : js.html.TextAreaElement).value;

  function setTags(e:js.html.Event)
    tags = (cast e.target : js.html.InputElement).value;
}
