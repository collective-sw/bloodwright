#!/bin/sh
# Starts one headless browser that a whole test run can share, and prints the variables that
# point `Wire.Auto` at it. The browser keeps running until it is stopped:
#
#   export BLOODWRIGHT_CHROME=/path/to/chrome
#   eval "$(tools/start-browser.sh)"            # more Chrome flags may follow, such as --window-size=1280,720
#   blood test --tag chrome
#   tools/stop-browser.sh
#
# In CI, run `trap tools/stop-browser.sh EXIT` right after the eval, so that the browser is also
# stopped and its profile deleted when a test fails.
set -u

if [ -z "${BLOODWRIGHT_CHROME:-}" ]; then
    echo "start-browser: set BLOODWRIGHT_CHROME to the path of a Chrome binary" >&2
    exit 1
fi
profile=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-shared.XXXXXX") || exit 1
# The path is printed between single quotes for `eval`, so it must not hold one.
case "$profile" in
    *"'"*) rmdir "$profile"; echo "start-browser: TMPDIR must not contain a single quote" >&2; exit 1 ;;
esac
log="$profile/bloodwright.log"

# Keep these in step with chrome_flags in bloodwright/launch.blood.
nohup "$BLOODWRIGHT_CHROME" \
    "--user-data-dir=$profile" \
    --remote-debugging-address=127.0.0.1 \
    --remote-debugging-port=0 \
    --no-first-run \
    --no-default-browser-check \
    --use-mock-keychain \
    --password-store=basic \
    --disable-background-networking \
    --disable-component-update \
    --no-startup-window \
    --headless=new \
    "$@" </dev/null >/dev/null 2>"$log" &
pid=$!

for _ in $(seq 150); do
    endpoint=$(sed -n 's|^DevTools listening on \(ws://.*\)$|\1|p' "$log" | tr -d '\r')
    if [ -n "$endpoint" ]; then
        echo "export BLOODWRIGHT_ENDPOINT='$endpoint'"
        echo "export BLOODWRIGHT_SHARED_PID='$pid'"
        echo "export BLOODWRIGHT_SHARED_PROFILE='$profile'"
        exit 0
    fi
    kill -0 "$pid" 2>/dev/null || break
    sleep 0.1
done

echo "start-browser: $BLOODWRIGHT_CHROME did not report a DevTools address" >&2
cat "$log" >&2
BLOODWRIGHT_SHARED_PID=$pid BLOODWRIGHT_SHARED_PROFILE=$profile "$(dirname "$0")/stop-browser.sh"
exit 1
