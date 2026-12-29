#!/usr/bin/env bash
# all.sh <log>: all tests of LoomDesktop by the first letter of the class; a test that ends the whole program is noted and left out, and its letter runs again
raw=$1; : > "$raw"; cd "$GITHUB_WORKSPACE/loom/Devkit/desktop"
run() { timeout -k 20 25m bash windows/test.sh --skip-build -debug-info-format none -Xcxx -D_ALLOW_COMPILER_AND_STL_VERSION_MISMATCH "$@" > one.txt 2>&1; }
for i in 1 2 3; do code=0; run --filter 'LoomDesktopTests\.(WindowsKeyMessageTests|HostProgramTests)/' || code=$?; echo "### our two classes, time $i: exit $code, passed $(grep -acE "^Test Case .* passed" one.txt), failed $(grep -aE "^Test Case .* failed" one.txt | cut -d"'" -f2 | tr '\n' ' ')" | tee -a "$GITHUB_STEP_SUMMARY"; done
for l in A B C D E F G H I J K L M N O P Q R S T U V W X Y Z; do
  skip=()
  for i in 1 2 3 4 5 6 7 8; do
    code=0; run --filter "\\.$l[A-Za-z0-9]*/" ${skip[@]+"${skip[@]}"} || code=$?; cat one.txt >> "$raw"
    last=$(grep -aoE "^Test Case '[^']+' (started|passed|failed|skipped)" one.txt | tail -1)
    case "$last" in *" started") t=$(echo "$last" | cut -d"'" -f2); echo "### $l: the program ended in $t, exit $code" | tee -a "$GITHUB_STEP_SUMMARY"; skip+=(--skip "${t/./\\.}" ); skip[${#skip[@]}-1]="$(echo "$t" | sed 's#\.#/#')\$";; *) break;; esac
  done
done
