#!/usr/bin/env bash
# side.sh <side> <commit of the branch rust>: "before" is the branch rust with nothing but the new tests; both sides get one more test, the app's way of a double click
set -e
if [ "$1" = before ]; then
  git checkout "$2" -- rust/bridge/src/border.rs rust/bridge/src/lib.rs rust/bridge/src/page.rs rust/bridge/src/page/interaction.rs rust/bridge/src/page/selection.rs rust/bridge/src/page/text_menu.rs rust/render/desktop_field.rs rust/render/desktop_queries.rs rust/runtime/src/controls/characters.rs rust/runtime/src/controls/shown_text.rs
  p=rust/bridge/src/page/interaction.rs
  sed -i -e 's/^pub(super) mod tests {$/pub(crate) mod tests {/' -e '/^        set_typing_host(TypingHost {$/,/^        });$/s/words: |_| vec!\[\],/words: |text| if text == "我们明天去北京" { vec![0, 2, 4, 5, 7] } else { vec![] },/' $p
fi
t=Devkit/desktop/Tests/LoomDesktopTests/CopyMenuTests.swift
sed -i '/^    func testADoubleClickSelectsTheWholeLink/e cat ../checks/words.swift' $t
git diff --stat "$2"; git diff "$2" -- $t rust/bridge/src/page/interaction.rs | grep '^[+-]'
