#!/usr/bin/env bash
# side.sh <side> <commit of the branch rust>: "before" is the branch rust with nothing but the new tests; both sides get two more tests, what the app itself tells about a field of a page and about the field of a message
set -e
c=$(cd "$(dirname "$0")" && pwd)
if [ "$1" = before ]; then
  git checkout "$2" -- $(git diff --name-only "$2" HEAD | grep -v -e field_speech_tests.rs -e bridge/src/text_tools.rs -e render/page_tests.rs)
  perl -pi -e 's/FieldTextRuns::with_dictionary\(text, &starts, crate::page::interaction::dictionary, /FieldTextRuns::new(text, &starts, /' rust/bridge/src/text_tools.rs
  perl -ni -e 'print unless /laid_speech/' rust/render/page_tests.rs
fi
d=Devkit/desktop/Tests/LoomDesktopTests
put() { perl -e '($f,$t,$a)=@ARGV; open F,"<",$f; local $/; $s=<F>; close F; open T,"<",$t; $n=<T>; $s=~s/^(    func \Q$a\E\()/$n$1/m or die "no place in $f"; open F,">",$f; print F $s' "$d/$1" "$2" "$3"; }
put EditorAccessTests.swift "$c/editor.swift" testEditorColorsReachTheViewAndAnOffscreenPicture
put FieldSpeechTests.swift "$c/field.swift" testOnlyTheFocusedFieldTellsItsCaretAndTheirPlaces
git diff --stat "$2"; git diff "$2" -- $d rust/bridge/src/text_tools.rs | grep '^[+-]'
