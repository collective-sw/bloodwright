#!/bin/sh
# Launches a browser and ends the program that owns it in four ways: normally, with a failure,
# with a trap, and with kill -9. Prints one line for each and exits with 1 unless every one
# leaves no Chrome process and no temporary profile behind.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome tools/leak-check.sh
set -u
cd "$(dirname "$0")/.." || exit 1

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-leak-check.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
blood build e2e.leak.main -o "$work/leak" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }

# Chrome and its watchdog both have the profile path on their command line, and every profile of
# this run is under $tmp, which nothing else uses.
processes() { pgrep -f "user-data-dir=$tmp/" | wc -l | tr -d ' '; }
profiles() { find "$tmp" -maxdepth 1 -name 'bloodwright-*' | wc -l | tr -d ' '; }

bad=0
for mode in ok fail trap sleep; do
    tmp="$work/$mode"
    mkdir "$tmp"
    TMPDIR="$tmp" "$work/leak" "$mode" >"$work/out" 2>"$work/err" &
    pid=$!
    seen=0
    if [ "$mode" = sleep ]; then
        # Wait for the browser, note that it is really there, then kill its owner.
        for _ in $(seq 150); do grep -q '^ready ' "$work/out" && break; sleep 0.1; done
        seen=$(processes)
        kill -9 "$pid"
    fi
    wait "$pid" 2>/dev/null
    code=$?

    # The watchdog needs a moment when nobody is left to wait for it.
    for _ in $(seq 60); do
        [ "$(processes)" -eq 0 ] && [ "$(profiles)" -eq 0 ] && break
        sleep 0.1
    done
    left=$(processes)
    kept=$(profiles)

    case $mode in ok) want=0 ;; fail) want=1 ;; trap) want=101 ;; sleep) want=137 ;; esac
    verdict=ok
    [ "$left" -eq 0 ] && [ "$kept" -eq 0 ] || verdict=LEAK
    # Without a browser there was nothing to leak, so the run proves nothing.
    grep -q '^ready ' "$work/out" && [ "$code" -eq "$want" ] || verdict="BAD RUN"
    [ "$mode" != sleep ] || [ "$seen" -gt 0 ] || verdict="BAD RUN"
    echo "$mode: exit=$code processes=$left profiles=$kept $verdict"
    if [ "$verdict" != ok ]; then
        bad=1
        cat "$work/err" >&2
        # Do not make a leak the owner's problem.
        pkill -9 -f "user-data-dir=$tmp/"
    fi
done
exit $bad
