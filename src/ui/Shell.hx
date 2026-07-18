package ui;

import core.AppModel;
import core.Model;
import core.Routes;

/**
  The app shell: header, auth gate, and whatever view the route names.
  It holds no state — every branch below reads from the one `AppModel`.
**/
class Shell extends coconut.ui.View {
  @:attribute var model:AppModel;

  function render() '
    <div class="min-h-screen bg-bg dark:bg-bg-dark text-fg dark:text-fg-dark">
      <if {gated}>
        <AuthGate model={model}/>
      <else>
        <Header model={model}/>
        <main class="pa4 max-w-7xl mx-auto">
          <switch {model.route}>
            <case {Signin}>
              <AuthGate model={model}/>
            <case {Signup}>
              <AuthGate model={model}/>
            <case {Settings}>
              <section class="empty-hero">Settings land in task 5.4.</section>
            <case {Serendipity}>
              <section class="empty-hero">Serendipity lands in task 5.3.</section>
            <case {_}>
              <FeedView model={model} key={feedKey}/>
          </switch>
        </main>
      </if>
      <if {model.route.match(Detail(_))}>
        <DetailOverlay model={model} key={detailKey}/>
      </if>
      <if {model.addOpen}>
        <AddModal model={model}/>
      </if>
      <if {model.toast != null}>
        <div class="fixed bottom-4 left-1/2 -translate-x-1/2 z-50 pa3 rounded bg-card dark:bg-card-dark shadow-md font-sans text-sm"
             onclick={model.dismissToast()}>
          {model.toast.message}
        </div>
      </if>
    </div>
  ';

  /** Signed-out visitors see the gate and nothing else — not even chrome. */
  var gated(get, never):Bool;

  function get_gated():Bool
    return !model.signedIn && !model.isGuest;

  /** Distinct keys remount the feed per route, so each mount loads its view. */
  var feedKey(get, never):String;

  function get_feedKey():String
    return switch model.listRoute {
      case Archive: 'archive';
      case Trash: 'trash';
      default: 'feed';
    }

  /** Keyed by id so overlay-to-overlay navigation remounts and refetches. */
  var detailKey(get, never):String;

  function get_detailKey():String
    return switch model.route {
      case Detail(id): id;
      default: '';
    }
}

class Header extends coconut.ui.View {
  @:attribute var model:AppModel;

  function render() '
    <header class="sticky top-0 z-30 flex items-center gap-4 px-4 py-3 bg-bg/90 dark:bg-bg-dark/90 backdrop-blur-sm border-b border-black/5 dark:border-white/5">
      <a class="font-display text-lg no-underline text-fg dark:text-fg-dark" href={Routes.print(Feed)}>mymind</a>
      <nav class="flex items-center gap-1 font-sans text-sm">
        <for {item in items}>
          <NavLink route={item.route} label={item.label} current={model.route}/>
        </for>
      </nav>
      <div class="ml-auto flex items-center gap-2">
        <if {model.isGuest}>
          <span class="font-sans text-xs text-muted dark:text-muted-dark">Browsing as guest</span>
          <a class="btn-accent no-underline" href={Routes.print(Signin)}>Sign in</a>
        <else>
          <button class="btn-accent" onclick={model.openAdd()}>+ Add</button>
          <button class="btn" onclick={model.signOut()}>Sign out</button>
        </if>
      </div>
    </header>
  ';

  /** Guests have no archive or trash of their own, so the tabs stay hidden. */
  var items(get, never):Array<{route:Route, label:String}>;

  function get_items() {
    var base = [
      {route: Feed, label: 'Everything'},
      {route: Serendipity, label: 'Serendipity'}
    ];
    if (!model.isGuest)
      base = base.concat([{route: Archive, label: 'Archive'}, {route: Trash, label: 'Trash'}]);
    return base.concat([{route: Settings, label: 'Settings'}]);
  }
}

class NavLink extends coconut.ui.View {
  @:attribute var route:Route;
  @:attribute var label:String;
  @:attribute var current:Route;

  function render() '
    <a class={active ? activeClass : idleClass}
       aria-current={active ? "page" : null}
       href={Routes.print(route)}>
      {label}
    </a>
  ';

  var active(get, never):Bool;

  function get_active():Bool
    return Type.enumEq(route, current);

  static final activeClass = 'px-3 py-1.5 rounded no-underline bg-surface dark:bg-surface-dark text-fg dark:text-fg-dark';
  static final idleClass = 'px-3 py-1.5 rounded no-underline text-muted dark:text-muted-dark hover:text-fg dark:hover:text-fg-dark';
}

/** Entry point for anyone without a session. */
class AuthGate extends coconut.ui.View {
  @:attribute var model:AppModel;

  function render() '
    <div class="min-h-screen flex flex-col items-center justify-center gap-6 pa4 text-center">
      <h1 class="font-display text-3xl m-0">mymind</h1>
      <p class="font-sans text-sm text-muted dark:text-muted-dark max-w-sm m-0">
        A quiet place for the things you want to keep.
      </p>
      <if {model.auth == SessionExpired}>
        <p class="font-sans text-sm text-accent m-0">Your session expired — please sign in again.</p>
      </if>
      <switch {model.route}>
        <case {Signin}>
          <AuthForm model={model} signup={false}/>
        <case {Signup}>
          <AuthForm model={model} signup={true}/>
        <case {_}>
          <div class="flex flex-col gap-2 w-64">
            <a class="btn-accent no-underline" href={Routes.print(Signin)}>Sign in</a>
            <a class="btn no-underline" href={Routes.print(Signup)}>Create an account</a>
            <button class="btn bg-transparent text-muted dark:text-muted-dark" onclick={model.continueAsGuest()}>
              Look around first
            </button>
          </div>
      </switch>
    </div>
  ';
}

/** One form serves both modes; only the copy and the endpoint flip. The
    fields are the only view-local state in the app — everything durable
    (token, route, error) lives in AppModel. */
class AuthForm extends coconut.ui.View {
  @:attribute var model:AppModel;
  @:attribute var signup:Bool;

  @:state var email:String = '';
  @:state var password:String = '';
  @:state var busy:Bool = false;

  function render() '
    <form class="flex flex-col gap-3 w-72" onsubmit={submit}>
      <input class="input" type="email" required autocomplete="email"
             placeholder="you@example.com" value={email} oninput={setEmail}/>
      <input class="input" type="password" required
             autocomplete={signup ? "new-password" : "current-password"}
             placeholder="Password" value={password} oninput={setPassword}/>
      <if {model.error != null}>
        <p class="font-sans text-sm text-accent m-0" role="alert">{model.error}</p>
      </if>
      <button class="btn-accent" type="submit" disabled={busy}>
        {busy ? "One moment…" : signup ? "Create account" : "Sign in"}
      </button>
      <a class="font-sans text-xs text-muted dark:text-muted-dark no-underline"
         href={Routes.print(signup ? Signin : Signup)}>
        {signup ? "Already have an account? Sign in" : "New here? Create an account"}
      </a>
    </form>
  ';

  function submit(e:js.html.Event) {
    e.preventDefault();
    if (busy) return;
    busy = true;
    var attempt = signup ? model.signUp(email, password) : model.signIn(email, password);
    attempt.handle(_ -> busy = false);
  }

  function setEmail(e:js.html.Event)
    email = (cast e.target : js.html.InputElement).value;

  function setPassword(e:js.html.Event)
    password = (cast e.target : js.html.InputElement).value;
}
