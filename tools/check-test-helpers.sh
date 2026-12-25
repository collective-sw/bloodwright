#!/bin/sh
# Runs tests that fail on purpose with `blood test`, and checks what it says about each of them, what
# they leave in the output folder, and that no browser is left behind. `blood test` cannot expect a
# failure, so they run in a work folder of their own. Exits with 1 unless all is as it should be.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome tools/check-test-helpers.sh
set -u
cd "$(dirname "$0")/.." || exit 1

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-helpers.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/tmp"
cp -R tools/failing "$work/tests" && cp -R bloodwright "$work/tests/bloodwright" || exit 1
cd "$work/tests" || exit 1
blood pkg lock >"$work/lock.log" 2>&1 || { cat "$work/lock.log" >&2; exit 1; }

bad=0
# say NAME WHAT: what is wrong.
say() { echo "$1: $2"; bad=$((bad + 1)); }
# run NAME: runs one test. Its output is in $work/out.
run() { TMPDIR="$work/tmp" BLOOD_NO_VERDICT_CACHE=1 BLOOD_TEST_TIMEOUT_MS="${limit:-20000}" blood test "failing.$1" >"$work/out" 2>&1; }
# check NAME WANTED STATUS TEXT...: runs a test. WANTED is pass or fail, STATUS is that of its report,
# and each TEXT must be in the output of `blood test`.
check() {
    name=$1 wanted=$2 status=$3
    shift 3
    before=$bad
    if run "$name"; then got=pass; else got=fail; fi
    [ "$got" = "$wanted" ] || say "$name" "blood test says $got, not $wanted"
    for text in "$@"; do grep -qF -- "$text" "$work/out" || say "$name" "blood test does not say: $text"; done
    report="$BLOODWRIGHT_OUTPUT/$(echo "$name" | tr ' ' '-')/result.json"
    grep -qF "\"status\":\"$status\"" "$report" 2>/dev/null || say "$name" "no report with the status $status"
    if [ "$bad" = "$before" ]; then echo "$name: ok"; else cat "$work/out" "$report" >&2; fi
}
# keeps NAME FILE...: these files are in the folder of the test. Nothing else is, but the report.
keeps() {
    folder="$BLOODWRIGHT_OUTPUT/$1"
    shift
    [ "$(ls "$folder")" = "$(printf '%s\n' "$@" result.json | sort)" ] || say "$folder" "has $(ls "$folder" | tr '\n' ' ')"
}
# reports NAME TEXT: the report says so.
reports() { grep -qF -- "$2" "$BLOODWRIGHT_OUTPUT/$1/result.json" || say "$1" "the report does not say: $2"; }

export BLOODWRIGHT_OUTPUT="$work/out-files"
check "passes" pass passed
keeps passes
check "checks" fail failed 'checks: in step "order": click locator("#soup"): timed out after 50ms; element was missing' '  page 1: data:text/html,<title>Shop</title><h1>Menu</h1> "Shop"' "  files: $BLOODWRIGHT_OUTPUT/checks"
keeps checks page-1.html page-1.png page-1.txt
check "soft checks" fail failed 'soft checks: 2 soft checks failed' '  2. seats: got 2, not 3'
check "asserts" fail failed 'assert failed in failing'
reports asserts 'the process ended before the test was over'
check "should fail" fail failed 'should fail: it was expected to fail, but passed'
check "skips" pass skipped
reports skips '{"type":"skip","description":"not on a phone"}'
export BLOODWRIGHT_PROJECT_OPTIONS='{"trace":"retain-on-failure","pageFiles":"off","screenshot":"off"}'
check "two contexts" fail failed 'two contexts: in step "looks": the seats: got 2, which is not above 3'
keeps two-contexts trace-2.zip trace.zip
reports two-contexts '"skipped":true,"reason":"no cards here"'
check "passes" pass passed
keeps passes
export BLOODWRIGHT_PROJECT_OPTIONS='{"expect":{"toHaveScreenshot":{"scale":"2"}}}'
check "passes" fail failed 'passes: BLOODWRIGHT_PROJECT_OPTIONS: expect.toHaveScreenshot.scale is "2", and not css or device'
unset BLOODWRIGHT_PROJECT_OPTIONS
limit=6000
check "waits too long" fail failed 'waits too long: the test: timed out after 5000ms; click locator("#soup") went on: element was missing' '"Shop"'
limit=3000
check "hangs" fail failed
reports hangs 'the process ended before the test was over'
limit=20000

unset BLOODWRIGHT_OUTPUT
run "checks" && say "checks" "passes without an output folder"
grep -qF '  page 1: data:text/html' "$work/out" || say "checks" "does not say what the page showed"
grep -qF '  files: ' "$work/out" && say "checks" "names files that nobody asked for"
[ -z "$(find . -name test-results -o -name result.json)" ] || say "checks" "writes files that nobody asked for"
# A test that records a context by itself asks for files.
run "records itself" || say "records itself" "does not pass"
[ -s test-results/records-itself/trace.zip ] || say "records itself" "keeps no trace"

# The watchdog of a test that was cut off needs a moment.
processes() { pgrep -f "user-data-dir=$work/tmp/" | wc -l | tr -d ' '; }
profiles() { find "$work/tmp" -maxdepth 1 -name 'bloodwright-*' | wc -l | tr -d ' '; }
for _ in $(seq 60); do
    [ "$(processes)" -eq 0 ] && [ "$(profiles)" -eq 0 ] && break
    sleep 0.1
done
left=$(processes)
kept=$(profiles)
echo "left behind: processes=$left profiles=$kept"
[ "$left" -eq 0 ] && [ "$kept" -eq 0 ] || say "browsers" "are left behind"
echo "faults: $bad"
[ "$bad" -eq 0 ]
