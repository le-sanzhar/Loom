P=runtime/src/page.rs; L=runtime/src/layout/window.rs; C=runtime/src/controls/batch.rs; bad=0
t() { cargo test --locked -p loom-runtime --test hidden_focus > out.txt 2>&1 && code=0 || code=$?; grep -E "^error" out.txt || true; }
find . -name '*.rs' -not -path './target/*' -exec touch {} +
echo "=== the change as it is"; t; [ $code = 0 ] || bad=1; grep "^test result" out.txt
broken() { F=$1; echo "=== without: $2"; perl -0pi -e "$3" $F
  if git diff --quiet -- $F; then echo "nothing was changed"; bad=1; return; fi
  t; shift 3; grep "^test .*FAILED" out.txt | sed 's/^test /   failed: /; s/ \.\.\. FAILED//'
  for n in "$@"; do grep -q "^test $n .*FAILED" out.txt || { echo "NOT noticed by $n"; bad=1; }; done; git checkout -q -- $F; touch $F; }
broken $L "hidden" 's/(fn is_out_of_sight.*?)has\(flag::HIDDEN\)/$1has(flag::HIDDEN) && false/s' keys_do_not_press_a_button_that_is_out_of_sight a_field_that_is_hidden_and_shown_again_is_not_edited
broken $L "the chosen page or alternative" 's/is_some_and\(\|chosen\| !self\.holds\(child, chosen\)\)/is_some_and(|_| false)/' keys_do_not_press_a_button_that_is_out_of_sight a_new_environment_can_take_the_focus_away
broken $L "a page inside a condition" 's/is_some_and\(\|chosen\| !self\.holds\(child, chosen\)\)/is_some_and(|chosen| child != chosen)/' a_button_that_stays_in_sight_keeps_the_focus
broken $P "the check after a step" 's/(captured\)\?;\n)            self\.leave_unseen_focus\(host\)\?;\n/$1/' the_frame_in_which_a_button_leaves_has_no_focus a_button_that_comes_back_does_not_have_the_focus
broken $P "the check after a new environment" 's/        self\.leave_unseen_focus\(host\)\?;\n        self\.snapshot\(\)/        self.snapshot()/' a_new_environment_can_take_the_focus_away
broken $P "the check after a press through the tree" 's/        if matches!\(result, Ok\(true\)\) \{\n            self\.leave_unseen_focus\(host\)\?;\n        \}\n//' a_press_through_the_accessibility_tree_can_take_the_focus_away
broken $P "the check after input" 's/        result\?;\n        self\.leave_unseen_focus\(host\)/        result/' a_key_that_repeats_presses_a_button_that_turns_its_own_page_once
broken $P "the message to the host" 's/state\.controls\.set_focus\(None\);/state.controls.focus = None;/' a_key_that_repeats_presses_a_button_that_turns_its_own_page_once
broken $P "the new picture of the frame" 's/self\.present_with_field\(self\.surface, host, false, None, Some\(captured\)\)\n        \}\)\)/let _ = (host, captured);\n            Ok(())\n        }))/' the_frame_in_which_a_button_leaves_has_no_focus a_removed_button_is_not_pressed_and_leaves_no_ring
broken $P "the new picture after a removed control" 's/(            state\.controls\.set_focus\(None\);\n.*?)self\.present_with_field\(self\.surface, host, false, None, Some\(captured\)\)\n        \}\)\)/            let unseen = state.controls.focus.is_some();\n${1}if unseen { self.present_with_field(self.surface, host, false, None, Some(captured)) } else { Ok(()) }\n        }))/s' a_removed_button_is_not_pressed_and_leaves_no_ring
broken $P "the numbers of the other controls" 's/self\.present_with_field\(self\.surface, host, false, None, Some\(captured\)\)\n        \}\)\)/let _ = captured;\n            self.present_with_field(self.surface, host, false, None, None)\n        }))/' a_held_button_stays_held_when_the_focus_leaves a_held_button_stays_held_when_the_name_of_the_field_goes
broken $P "the numbers before the name goes" 's/(            let captured = state\.controls\.capture_instances\(self\.session\.instances\(\)\);\n)(            self\.session\.project\(\|session\| \{\n                state\.actions\.dispatch.*?\}\)\?;\n)/$2$1/s' a_held_button_stays_held_when_the_name_of_the_field_goes
broken $P "the name of the field" 's/            self\.session\.project\(\|session\| \{\n                state\.actions\.dispatch.*?\}\)\?;\n//s' a_field_that_leaves_is_no_longer_the_focused_field a_held_button_stays_held_when_the_name_of_the_field_goes
broken $P "the events of the same step" 's/            self\.session\.project\(\|session\| \{\n(                state\.actions\.dispatch.*?)\n            \}\)\?;\n/            let session = &mut self.session;\n$1?;\n/s' a_field_that_leaves_is_no_longer_the_focused_field
broken $C "a control that is removed" 's/self\.focus_is_removed \|= .*?;/self.focus_is_removed = false;/' a_field_that_leaves_is_no_longer_the_focused_field a_removed_button_is_not_pressed_and_leaves_no_ring
broken $P "a new picture, not a new step" 's/            state\.controls\.set_focus\(None\);\n/            state.controls.set_focus(None);\n        self.session.step_with_more(&mut self.layout, &[])?;\n/' the_frame_in_which_the_focus_leaves_runs_everything_once
exit $bad
