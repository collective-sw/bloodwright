#!/bin/sh
# Builds bloodwright-test and tests what docs/0.6-reports-ui.md says on a copy of
# tools/runner-fixture: reporters that are programs, show-report and UI mode. Prints one line for
# each check and exits with 1 unless all are right and nothing is left running. It never opens a
# browser window. Needs python3 for JSON and the requests. A word as argument runs only the parts
# whose name has it.
set -u
cd "$(dirname "$0")/.." || exit 1
repo=$PWD
only=${1:-}

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-reports.XXXXXX") || exit 1
work=$(cd "$work" && pwd -P)
server=
# Only what this script has started, by its number.
clean() { [ -n "$server" ] && kill "$server" 2>/dev/null; rm -rf "$work"; }
trap clean EXIT
trap 'exit 1' INT TERM
mkdir "$work/state" "$work/tmp"
export SHOP_STATE="$work/state" TMPDIR="$work/tmp" BLOODWRIGHT_NO_OPEN=1
unset CI BLOODWRIGHT_ENDPOINT BLOODWRIGHT_OUTPUT BLOODWRIGHT_PROJECT FORCE_COLOR BLOODWRIGHT_UPDATE_SNAPSHOTS GITHUB_ACTIONS GITLAB_CI JENKINS_URL

blood build runner.main -o "$work/bloodwright-test" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }
cp -R tools/runner-fixture "$work/shop"
cp "$repo/tools/reports-check.py" "$work/ask.py"
cd "$work/shop" || exit 1

passed=0
bad=0
code=0
ok() { passed=$((passed + 1)); echo "ok    $1"; }
wrong() { bad=$((bad + 1)); echo "WRONG $1"; echo "--- exit $code"; cat "$work/out" "$work/err"; echo "---"; }
run() {
    "$work/bloodwright-test" "$@" >"$work/out" 2>"$work/err"
    code=$?
}
exits() { if [ "$code" -eq "$1" ]; then ok "$2"; else wrong "$2 (wanted exit $1, got $code)"; fi; }
has() { if grep -qF -- "$1" "$work/out" "$work/err"; then ok "$2"; else wrong "$2 (no \"$1\")"; fi; }
hasnt() { if grep -qF -- "$1" "$work/out" "$work/err"; then wrong "$2 (found \"$1\")"; else ok "$2"; fi; }
is() { if [ "$1" = "$2" ]; then ok "$3"; else wrong "$3 (\"$1\" is not \"$2\")"; fi; }
config() { printf '%s\n' "$1" >bloodwright.config.json; }
fresh() { rm -rf "$work/state" test-results bloodwright-report bloodwright.config.json; mkdir "$work/state"; }
part() {
    fresh
    case "$1" in *"$only"*) echo "== $1"; return 0 ;; esac
    return 1
}
alive() { kill -0 "$1" 2>/dev/null; }
gone() {
    if [ -z "$1" ]; then wrong "$2 (it never ran)"; return; fi
    for _ in $(seq 100); do alive "$1" || break; sleep 0.1; done
    if alive "$1"; then wrong "$2 (process $1 is still there)"; else ok "$2"; fi
}
# serve ARGS...: starts the program in the background and waits for the address that it prints.
serve() {
    "$work/bloodwright-test" "$@" >"$work/out" 2>"$work/err" &
    server=$!
    address=
    for _ in $(seq 300); do
        address=$(sed -n 's/.*\(http:[^ ]*\)\. .*/\1/p' "$work/out" | head -1)
        [ -n "$address" ] && return
        kill -0 "$server" 2>/dev/null || break
        sleep 0.1
    done
    code=none
    wrong "the server starts"
}
# stop SIGNAL NAME: ends the server and wants exit 0.
stop() {
    kill -"$1" "$server"
    wait "$server"
    code=$?
    server=
    exits 0 "$2"
}
ask() { python3 -I "$work/ask.py" "$@" 2>&1; }

if part "events"; then
    cat >reporter.sh <<'EOF'
#!/bin/sh
cat >"$SHOP_STATE/events"
echo "the program speaks"
exit "${REPORTER_EXIT:-0}"
EOF
    chmod +x reporter.sh
    config '{"reporter": [["./reporter.sh", {"team": "a", "printsToStdio": true}]]}'
    run -g "adds$"
    exits 0 "a run with a reporter that is a program"
    has "the program speaks" "the program prints for itself"
    hasnt "1 passed (" "and no other reporter does"
    is "$(ask names "$work/state/events")" "onBegin onTestBegin onTestEnd onEnd onExit" "it gets the events in order"
    is "$(ask field "$work/state/events" 0 options team)" "a" "and its options"
    REPORTER_EXIT=3 run -g "adds$"
    exits 1 "its exit code fails the run"
    has "ended with exit code 3" "and the run says so"
    run --reporter ./none.sh -g "adds$"
    exits 1 "a program that is not there is an error"
fi

if part "show"; then
    run --reporter html -g "adds$"
    exits 0 "a run with the html report"
    serve show-report --port 0
    has "Press Ctrl+C to stop." "show-report says how to stop it"
    is "$(ask status "$address/")" "200" "the page is served"
    is "$(ask status "$address/../bloodwright.config.json")" "404" "nothing outside of the report is"
    is "$(ask status "$address/%2e%2e/shop_tests.blood")" "404" "nor with escapes"
    is "$(ask status "$address/" "Host: evil.test")" "403" "another name for this machine is refused"
    stop INT "Ctrl+C ends show-report"
    serve show-report bloodwright-report --host localhost --port 0
    is "$(ask status "$address/")" "200" "a folder can be named"
    stop TERM "and TERM ends it too"
    run show-report --host 0.0.0.0
    exits 1 "an address that others can reach is refused"
    has "is not this machine" "and the error says why"
    run show-report none
    exits 1 "a folder without a report"
    has "there is no report in" "is named"
fi

if part "ui"; then
    cp shop_tests.blood "$work/shop_tests.blood"
    serve --ui
    ask ui "$address" >"$work/seen"
    while IFS= read -r line; do
        if grep -qxF -- "$line" "$work/seen"; then ok "UI mode: $line"; else tail -4 "$work/seen" >"$work/out"; wrong "UI mode: $line"; fi
    done <<'EOF'
listed True
wrong token 403 403
other site 403
unknown test 400
run 204
results failed passed False
long 204
second run 409
stop 204 True
watch 204
ran again True True
broken True
EOF
    cp "$work/shop_tests.blood" shop_tests.blood
    gone "$(cat "$work/state/long.pid")" "the stopped test is gone"
    stop INT "Ctrl+C ends UI mode"
    serve --ui
    ask start "$address"
    kill -9 "$server"
    wait "$server" 2>/dev/null
    server=
    gone "$(cat "$work/state/long.pid")" "a test is gone when UI mode is killed"
    find "$work/tmp" -mindepth 1 -maxdepth 1 -name 'bloodwright-ui-*' -exec rm -rf {} +
    run --ui --ui-host 192.168.0.1
    exits 1 "UI mode for other machines is refused"
    run --ui --shard 1/2
    exits 1 "UI mode with a shard"
    has "does not go together with --ui" "says why not"
fi

echo "== the end"
# Whatever still runs from here has the name of this folder in its command.
left() { ps -axo pid=,ppid=,command= | grep -F "$work" | grep -vF 'grep -' | grep -v -- "$1"; }
for _ in $(seq 50); do [ -z "$(left --internal-)" ] && break; sleep 0.1; done
is "$(left --internal-)" "" "no process is left behind"
# `blood test` keeps a compiler process for its next call. It ends by itself after some seconds.
for _ in $(seq 120); do [ -z "$(left nothing)" ] && break; sleep 1; done
is "$(left nothing)" "" "nor the helpers of blood test"
is "$(find "$work/tmp" -mindepth 1 -maxdepth 1 -name 'bloodwright*' | wc -l | tr -d ' ')" "0" "no folder is left behind"
echo "passed $passed, wrong $bad"
[ "$bad" -eq 0 ]
