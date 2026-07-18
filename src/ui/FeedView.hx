package ui;

import core.AppModel;
import core.Model;

/**
  The masonry feed, shared by Everything/Archive/Trash — the Shell keys this
  view per route, so each mount fetches the page its route names.
**/
class FeedView extends coconut.ui.View {
  @:attribute var model:AppModel;

  function viewDidMount()
    model.load();

  function render() '
    <div>
      <SearchBar model={model}/>
      <if {!model.isGuest}>
        <FilterBar model={model}/>
        <SpacesRow model={model}/>
      </if>
      <if {model.searchResult != null}>
        <if {results.length == 0}>
          <section class="empty-hero">
            <h2 class="font-display text-xl m-0">Nothing matched “{model.query}”</h2>
            <p class="font-sans text-sm m-0">Try fewer words, or a different one.</p>
          </section>
        <else>
          <div class="masonry">
            <for {card in results}>
              <CardTile card={card}
                        onOpen={c -> model.go(Detail(c.id))}
                        onTag={t -> if (!model.isGuest) model.applyTagToggle(t)}/>
            </for>
          </div>
        </if>
      <elseif {model.loading && model.cards.length == 0}>
        <div class="masonry">
          <for {h in skeletonHeights}>
            <div class={"card shimmer " + h}/>
          </for>
        </div>
      <elseif {model.error != null}>
        <section class="empty-hero" role="alert">
          <h2 class="font-display text-xl m-0">Something went wrong</h2>
          <p class="font-sans text-sm m-0">{model.error}</p>
          <button class="btn" onclick={model.load()}>Try again</button>
        </section>
      <elseif {model.cards.length == 0}>
        <section class="empty-hero">
          <h2 class="font-display text-xl m-0">{emptyTitle}</h2>
          <p class="font-sans text-sm m-0">{emptyBody}</p>
        </section>
      <else>
        <div class="masonry">
          <for {card in model.cards}>
            <CardTile card={card}
                      onOpen={c -> model.go(Detail(c.id))}
                      onTag={t -> if (!model.isGuest) model.applyTagToggle(t)}/>
          </for>
        </div>
        <if {model.cards.length < model.total}>
          <div class="flex justify-center mt3">
            <button class="btn" onclick={model.loadMore()}>Load more</button>
          </div>
        </if>
      </if>
    </div>
  ';

  /** Exact matches above the semantic tail — the ordering `Filters` owns. */
  var results(get, never):Array<Card>;

  function get_results():Array<Card>
    return core.Filters.rankSearch(model.searchResult);

  var emptyTitle(get, never):String;

  function get_emptyTitle():String
    return switch model.route {
      case Archive: 'Nothing archived';
      case Trash: 'Trash is empty';
      default: 'Nothing here yet';
    }

  var emptyBody(get, never):String;

  function get_emptyBody():String
    return switch model.route {
      case Archive: 'Cards you archive rest here, out of the way.';
      case Trash: 'Deleted cards wait here until you let them go.';
      default: 'Everything you keep will appear here.';
    }

  /** Varied heights so the skeleton already reads as masonry. */
  static final skeletonHeights = ['h-40', 'h-64', 'h-32', 'h-52', 'h-40', 'h-56', 'h-32', 'h-48'];
}
