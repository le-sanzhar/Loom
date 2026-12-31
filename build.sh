#!/usr/bin/env bash
# build.sh <arguments of swift build>: again, at most four times, only when a file was in use by another program for a moment
for i in 1 2 3 4; do
    code=0; swift build "$@" 2>&1 | tee "$RUNNER_TEMP/build.txt"; code=${PIPESTATUS[0]}
    [ $code = 0 ] && exit 0
    grep -aq "being used by another process" "$RUNNER_TEMP/build.txt" || exit $code
    echo "a file was in use, build $i ends, once more"; sleep 5
done
exit $code
