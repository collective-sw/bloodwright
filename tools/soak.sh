#!/bin/sh
# Runs the Chrome tests N times (20 if not given), without the cache of earlier verdicts, and
# prints how many runs passed. A test that fails even once is listed. Exits with 1 unless every
# run passed and no Chrome process and no temporary profile is left behind.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome tools/soak.sh 20
set -u
cd "$(dirname "$0")/.." || exit 1

runs=${1:-20}
case "$runs" in
    '' | *[!0-9]* | 0) echo "soak: the number of runs must be a whole number above 0" >&2; exit 1 ;;
esac

# All profiles of this run are in a folder of their own, so nobody else's are counted.
work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-soak.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/tmp"
processes() { pgrep -f "user-data-dir=$work/tmp/" | wc -l | tr -d ' '; }
profiles() { find "$work/tmp" -maxdepth 1 -name 'bloodwright-*' | wc -l | tr -d ' '; }

passed=0
: >"$work/failures"
for run in $(seq "$runs"); do
    if TMPDIR="$work/tmp" BLOOD_NO_VERDICT_CACHE=1 blood test --tag chrome >"$work/out" 2>&1; then
        passed=$((passed + 1))
    else
        echo "run $run failed:" >&2
        cat "$work/out" >&2
        sed -n "s/^ *rerun: blood test '\(.*\)' --engine.*/\1/p" "$work/out" >>"$work/failures"
    fi
done

echo "passed $passed/$runs"
if [ -s "$work/failures" ]; then
    echo "failed tests, with the number of runs:"
    sort "$work/failures" | uniq -c
fi

# The watchdog of a test that was cut off needs a moment.
for _ in $(seq 60); do
    [ "$(processes)" -eq 0 ] && [ "$(profiles)" -eq 0 ] && break
    sleep 0.1
done
left=$(processes)
kept=$(profiles)
echo "left behind: processes=$left profiles=$kept"
[ "$passed" -eq "$runs" ] && [ "$left" -eq 0 ] && [ "$kept" -eq 0 ]
