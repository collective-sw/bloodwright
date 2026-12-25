#!/bin/sh
# Stops the browser that tools/start-browser.sh started and deletes its profile. Reads the
# variables that script printed. Safe to run twice.
set -u

pid=${BLOODWRIGHT_SHARED_PID:-}
profile=${BLOODWRIGHT_SHARED_PROFILE:-}
case "$profile" in
    */bloodwright-shared.*) ;;
    *) echo "stop-browser: BLOODWRIGHT_SHARED_PROFILE does not name a shared browser" >&2; exit 1 ;;
esac

# The pid may belong to another program by now, so look at what it runs.
ours() { ps -ww -o command= -p "$pid" 2>/dev/null | grep -qF -- "--user-data-dir=$profile"; }

if [ -n "$pid" ] && ours; then
    kill "$pid"
    for _ in $(seq 30); do ours || break; sleep 0.1; done
    if ours; then kill -9 "$pid"; fi
fi
# Chrome's helpers end just after it and may still be writing to the profile.
for _ in 1 2 3 4 5; do rm -rf "$profile" && break; sleep 0.2; done
[ ! -e "$profile" ]
