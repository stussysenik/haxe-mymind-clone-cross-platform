package ui;

import core.AppModel;

/**
  The small print: appearance, session, and where this build is pointed.
  Every value shown is read from the model or the build, never restated here.
**/
class SettingsView extends coconut.ui.View {
  @:attribute var model:AppModel;

  function render() '
    <section class="max-w-md mx-auto flex flex-col gap-6 py-8">
      <div class="flex flex-col gap-2">
        <h2 class="font-display text-xl m-0">Appearance</h2>
        <div class="flex items-center gap-3">
          <button class={model.dark ? idle : chosen} onclick={model.setDark(false)}
                  aria-pressed={model.dark ? "false" : "true"}>Light</button>
          <button class={model.dark ? chosen : idle} onclick={model.setDark(true)}
                  aria-pressed={model.dark ? "true" : "false"}>Dark</button>
        </div>
      </div>

      <div class="flex flex-col gap-2">
        <h2 class="font-display text-xl m-0">Session</h2>
        <if {model.isGuest}>
          <p class="font-sans text-sm text-muted dark:text-muted-dark m-0">
            You are browsing as a guest — nothing you see is saved to an account.
          </p>
          <a class="btn-accent no-underline self-start" href={core.Routes.print(Signin)}>Sign in</a>
        <else>
          <button class="btn self-start" onclick={model.signOut()}>Sign out</button>
        </if>
      </div>

      <div class="flex flex-col gap-1 font-sans text-xs text-muted dark:text-muted-dark">
        <span>API · {endpoint}</span>
        <span>mymind · Haxe client</span>
      </div>
    </section>
  ';

  /** Dev builds proxy `/v1` from the same origin, so there is no host to name. */
  var endpoint(get, never):String;

  function get_endpoint():String {
    var base = Platform.apiBaseUrl();
    return base == '' ? 'same origin (dev proxy)' : base;
  }

  static final chosen = 'btn bg-accent text-white';
  static final idle = 'btn';
}
