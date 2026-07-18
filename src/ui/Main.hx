package ui;

import coconut.ui.Renderer;
import js.Browser;

class Main {
  static function main() {
    Renderer.mount(Browser.document.getElementById('app'), '<Shell/>');
  }
}

class Shell extends coconut.ui.View {
  function render() '
    <div class="masonry pa4">
      <for {i in 0...6}>
        <article class="card">
          <div class="pa3">
            <h3 class="card-title">Placeholder {i + 1}</h3>
            <div class="chips"><span class="chip">note</span></div>
          </div>
        </article>
      </for>
    </div>
  ';
}
