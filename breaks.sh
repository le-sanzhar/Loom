# run in rust/ of a git copy: breaks one rule at a time, the test has to name the case
K=runtime/src/controls/keyboard.rs; C=runtime/src/controls/page.rs; B=runtime/src/controls/batch.rs; P=runtime/src/page.rs; W=runtime/src/layout/window.rs; F=runtime/src/controls/focus.rs; O=runtime/src/layout/focus_outline.rs; bad=0
t() { cargo test --locked -p loom-runtime --test focus_keys > out.txt 2>&1 && code=0 || code=$?; grep -E "^error(\[|:)" out.txt | grep -v "test failed" || true
  grep -B1 "^  Swift" out.txt | grep -v "^  Swift\|^--" | sort | uniq -c > cases.txt || true; }
find . -name '*.rs' -not -path './target/*' -exec touch {} +
echo "=== as it is"; t; cat cases.txt; cp cases.txt known.txt; grep "^test result" out.txt
broken() { F1=$1; echo "=== broken: $2"; perl -0pi -e "$3" $F1
  if git diff --quiet -- $F1; then echo "NOTHING WAS CHANGED"; bad=1; return; fi
  t; grep -q "^test the_focus_moves" out.txt || { echo "DID NOT BUILD"; bad=1; }
  diff known.txt cases.txt | grep "^>" | sed 's/^/  /'; shift 3
  for n in "$@"; do diff known.txt cases.txt | grep "^>" | grep -qF "$n" || { echo "NOT noticed by: $n"; bad=1; }; done; git checkout -q -- $F1; touch $F1; }
broken $K "Tab skips a control" 's/\(at \+ 1\) % items\.len\(\)/(at + 2) % items.len()/' "Tab goes over every control"
broken $K "Tab stops at the end" 's/\(at \+ 1\) % items\.len\(\)/(at + 1).min(items.len() - 1)/' "go around the ends of the page"
broken $K "Shift+Tab stops at the start" 's/items\.len\(\) - 1\n        \} else \{/0\n        } else {/' "go around the ends of the page"
broken $B "Shift+Tab goes forward" 's/FocusOrder::next\(scene\.focus_order, self\.focus, forward\)/FocusOrder::next(scene.focus_order, self.focus, forward || true)/' "Shift+Tab goes back over every control"
broken $K "Space" 's/"space" \| "return" \| "enter" =>/"return" | "enter" =>/' "Tab goes over every control and Space presses it"
broken $K "Return" 's/"space" \| "return" \| "enter" =>/"space" | "enter" =>/' "Return presses it"
broken $K "Enter" 's/"space" \| "return" \| "enter" =>/"space" | "return" =>/' "Enter presses every control"
broken $C "a disabled control is passed over" 's/58 => control\.disabled = values\.truth\(v\)\?,/58 => control.disabled = values.truth(v)? \&\& false,/' "Tab goes over every control" "Shift+Tab goes back over every control"
broken $K "focusable(false)" 's/if node\.hidden \|\| node\.skips_tab/if node.hidden/' "Tab goes over every control"
broken $K "a hidden control is passed over" 's/if node\.hidden \|\| node\.skips_tab/if node.skips_tab/' "hidden before Tab"
broken $O "the ring" 's/self\.set_outline\(next\);/self.set_outline(next.filter(|_| false));/' "Tab goes over every control" "Enter presses every control"
broken $F "the place of the ring" 's/x: frame\.x - 3\./x: frame.x - 4./' "Tab goes over every control"
broken $W "a control that is hidden itself" 's/(fn is_out_of_sight.*?)if self/$1if child != e \&\& self/s' "hidden itself: the keys" "hidden by its own press"
broken $W "a control in a hidden parent" 's/(fn is_out_of_sight.*?)if self/$1if child == e \&\& self/s' "in a hidden parent: the keys"
broken $W "a page that is turned" 's/_ if tree\.is_pager\(owner\) => tree\.selected_page\(owner\),\n/_ if false => tree.selected_page(owner),\n/' "on a page that is turned: the keys" "on the next page that is turned back: the keys"
broken $W "an alternative that no longer fits" 's/Kind::Fits => tree\.n\(owner\)\.choice as usize,/Kind::Fits => return None,/' "in an alternative that no longer fits: the keys" "in the short alternative when the wide one fits again: the keys"
broken $B "a removed control" 's/        self\.focus = focus;\n        self\.hover = hover;/        self.focus = focus.or(self.focus);\n        self.hover = hover;/' "removed: the keys"
broken $P "the ring of a removed control" 's/if !removed && !focused/if !focused/' "removed: the keys"
exit $bad
