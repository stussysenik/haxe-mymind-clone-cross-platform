package ui;

import core.Model;

/**
  One tile per card. The shape adapts to what the card actually has:
  image-led when media exists, typographic for bare notes, favicon+domain
  footer for links. A pending card shimmers until enrichment settles.
**/
class CardTile extends coconut.ui.View {
  @:attribute var card:Card;
  @:attribute var onOpen:Card->Void;
  @:attribute var onTag:String->Void;

  function render() '
    <article class={card.enrichment == Pending ? "card shimmer" : "card"} onclick={onOpen(card)}>
      <if {card.imageUrl != null}>
        <img class="card-img" src={card.imageUrl} alt={card.displayTitle()}
             loading="lazy" style={aspect}/>
      </if>
      <div class="pa3">
        <if {typographic}>
          <p class="font-display text-lg leading-relaxed m-0 text-fg dark:text-fg-dark">{card.displayTitle()}</p>
        <else>
          <h3 class="card-title m-0">{card.displayTitle()}</h3>
        </if>
        <if {card.enrichment == Pending}>
          <div class="chips"><span class="chip">enriching…</span></div>
        <elseif {card.enrichment == Failed}>
          <div class="chips"><span class="chip opacity-60">couldn’t enrich</span></div>
        <elseif {card.tags.length > 0}>
          <div class="chips">
            <for {t in card.tags}>
              <button class="chip border-none cursor-pointer" onclick={pickTag(event, t)}>{t}</button>
            </for>
          </div>
        </if>
        <if {domain != null}>
          <div class="flex items-center gap-1.5 mt2 font-sans text-xs text-muted dark:text-muted-dark">
            <if {card.metadata.favicon != null}>
              <img class="w-4 h-4 rounded-sm" src={card.metadata.favicon} alt=""/>
            </if>
            <span>{domain}</span>
          </div>
        </if>
      </div>
    </article>
  ';

  /** A tag tap filters; it must not also open the card underneath. */
  function pickTag(e:js.html.Event, tag:String) {
    e.stopPropagation();
    onTag(tag);
  }

  /** A bare note reads as typography, not as a captioned thumbnail. */
  var typographic(get, never):Bool;

  function get_typographic():Bool
    return card.imageUrl == null && card.url == null;

  var domain(get, never):Null<String>;

  function get_domain():Null<String>
    return card.url == null ? null : (card.metadata.domain != null ? card.metadata.domain : card.url);

  /** Reserves the image box before the pixels arrive — no masonry reflow. */
  var aspect(get, never):Null<tink.domspec.Style>;

  function get_aspect():Null<tink.domspec.Style> {
    var m = card.metadata;
    return m.imageWidth != null && m.imageHeight != null && m.imageHeight > 0
      ? cast {aspectRatio: '${m.imageWidth} / ${m.imageHeight}'} : null;
  }
}
