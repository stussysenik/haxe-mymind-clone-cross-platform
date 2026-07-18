#!/usr/bin/env sh
# Recreates the project-local haxelib repo with the pinned versions.
set -e
haxelib newrepo 2>/dev/null || true
haxelib install coconut.ui 0.12.0 --always
haxelib install coconut.vdom 0.10.1 --always
haxelib install coconut.data 0.12.1 --always
haxelib install tink_core 2.1.1 --always
haxelib install utest 1.13.2 --always
bun install
