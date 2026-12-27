# in loom/: the four classes before and after, on the engine as it is and with two breaks
set -u; bad=0; classes='BusyModifierTests|FocusableOptOutTests|InteractionTests|PagerTests'
files="BusyModifierTests FocusableOptOutTests InteractionTests PagerTests"
view=Sources/LoomUI/Mac/LoomView.swift; busy=Sources/LoomUI/Busy.swift
side() { for f in $files; do if [ $1 = old ]; then git show HEAD:Tests/LoomUITests/$f.swift > Tests/LoomUITests/$f.swift; else cp ../checks/files/Tests/LoomUITests/$f.swift Tests/LoomUITests/; fi; done; }
run() { swift build --build-tests -Xswiftc -gnone > build.txt 2>&1 || { grep error: build.txt | sort -u | head -20; echo "DID NOT BUILD $1"; bad=1; return; }
  swift test --skip-build --filter "LoomUITests\.($classes)/" > out.txt 2>&1 || true
  sed -nE "s/^Test Case '-\[LoomUITests\.([A-Za-z]+) ([A-Za-z0-9]+)\]' (passed|failed).*/\1 \2 \3/p" out.txt | sort > $1.txt
  echo "$1: $(grep -c passed $1.txt) passed, $(grep -c failed $1.txt) failed"; grep failed $1.txt | sed 's/^/   /'; }
pair() { for s in old new; do side $s; run $1-$s; done; if diff $1-old.txt $1-new.txt; then echo "$1: the same before and after"; else echo "$1: DIFFERENT"; bad=1; fi; }
pair whole
echo "=== the events"; cp ../checks/KeyEventProof.swift Tests/LoomUITests/; swift build --build-tests -Xswiftc -gnone > build.txt 2>&1 || grep error: build.txt | sort -u
swift test --skip-build --filter KeyEventProof 2>&1 | grep -E "EVENT|error:|Executed"; rm Tests/LoomUITests/KeyEventProof.swift
echo "=== keys do nothing"; perl -0pi -e 's/(public override func keyDown\(with event: NSEvent\) \{\n)/$1        if event.type == .keyDown { return }\n/' $view; git diff --stat -- $view; pair deaf; git show HEAD:$view > $view
echo "=== busy is ignored"; perl -0pi -e 's/runtime\.hasBusy && e\.isInBusySubtree/runtime.hasBusy \&\& e.isInBusySubtree \&\& false/' $busy; git diff --stat -- $busy; pair busy; git show HEAD:$busy > $busy
echo "=== every changed test has to fail in one of the two"
for t in testABusyViewIgnoresKeysVoiceOverAndScriptedTaps testArrowKeysDoNotMoveSlidersInABusyView testTabSkipsOptedOutControls testTabSkipsDisabledViewsAndMovesOnFromOneThatBecameDisabled testKeysRunTheRowAndEachControlInsideItSeparately testAScreenReaderHearsAndPressesTheFocusedControlInsideARow testAScreenReaderIsToldAboutEachFocusChange testFocusChangesNameTheRowsThatScrollingCreated testEnteringAFieldInsideARowIsNotAnnouncedAsTheRow testTabRevealsTheFocusedButtonThroughNestedScrollViews testUpAndDownArrowsMoveAFocusedVerticalSlider testFocusedSliderStopsChangingWhenDisabled testKeyboardFocusStaysOnTheSelectedPage; do
  n=$(cat deaf-new.txt busy-new.txt | grep -c " $t failed"); o=$(cat deaf-old.txt busy-old.txt | grep -c " $t failed"); echo "$t: before $o, after $n"; [ "$n" = "$o" ] && [ "$n" -gt 0 ] || { echo "   LOOK"; bad=1; }
done
exit $bad
