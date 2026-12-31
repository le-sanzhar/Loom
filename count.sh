#!/usr/bin/env bash
# count.sh <name> <log> <exit code>: the exit code alone proves nothing, so the tests are counted by name; the lists go to names/
n=$1; f=$2; code=$3; o=$GITHUB_WORKSPACE/names; mkdir -p "$o"
sed 's/\x1b\[[0-9;]*m//g; s/\r$//' "$f" > "$o/$n.txt"; f=$o/$n.txt
if grep -aqE "^test .* \.\.\. " "$f"; then
    grep -aoE "^test [^ ]+ .*\.\.\. " "$f" | cut -d' ' -f2 | sort -u > "$o/$n.started"
    for k in ok:passed FAILED:failed ignored:skipped; do grep -aE "^test [^ ]+ .*\.\.\. ${k%%:*}" "$f" | cut -d' ' -f2 | sort -u > "$o/$n.${k##*:}"; done
    grep -aE '^    [a-z_0-9]+::[a-z_:0-9]+$' "$f" | tr -d ' ' >> "$o/$n.failed"; sort -u -o "$o/$n.failed" "$o/$n.failed"
else
    for k in started passed failed skipped; do grep -aoE "Test Case '[^']+' $k" "$f" | cut -d"'" -f2 | sort -u > "$o/$n.$k"; done
fi
sort -u "$o/$n.passed" "$o/$n.failed" "$o/$n.skipped" | comm -23 "$o/$n.started" - > "$o/$n.unfinished"
{ echo "### $n: exit $code$([ "$code" = 124 ] && echo ', stopped at the time limit')"; for k in started passed failed skipped unfinished; do echo "- $k $(wc -l < "$o/$n.$k" | tr -d ' ')"; done
  echo '```'; for k in failed unfinished; do sed "s/^/$k /" "$o/$n.$k" | head -40; done; grep -aE "error: (signal|Exited)|Fatal error|^test result" "$f" | head -4 | cut -c1-200; echo '```'; } | tee -a "$GITHUB_STEP_SUMMARY"
[ -s "$o/$n.passed" ] || { tail -40 "$f"; exit 1; }
