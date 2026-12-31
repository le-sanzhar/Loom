#!/usr/bin/env bash
# side.sh <side> <commit of the branch rust>: "before" keeps the tests of the change and takes its repair away; both sides get one more test, the app's way of a double click
set -e
if [ "$1" = before ]; then
  git checkout "$2" -- rust/bridge/src/border.rs rust/bridge/src/page/selection.rs rust/bridge/src/page/text_menu.rs rust/render/desktop_field.rs rust/render/desktop_queries.rs rust/runtime/src/controls/characters.rs rust/runtime/src/controls/shown_text.rs
  p=rust/bridge/src/page/interaction.rs
  sed -i -e '/^pub(crate) fn shown_word(/,/^}/d' -e '/^        shown_text,$/d' $p
fi
t=Devkit/desktop/Tests/LoomDesktopTests/CopyMenuTests.swift
sed -i '/^    func testADoubleClickSelectsTheWholeLink/e cat ../checks/words.swift' $t
git diff --stat "$2"; git diff "$2" -- $t | grep '^+'
