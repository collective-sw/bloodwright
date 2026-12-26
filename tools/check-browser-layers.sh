#!/bin/sh
# Fails if `Browser.Answering` in route.blood is anything else than `Browser.Live` in browser.blood
# with a RouteHandler: the two layers are the same list of operations, and Blood has no way to write
# it once. A change to one of them that the other does not get would only show in the tests of the
# few who use a RouteHandler. A shell script and not a unit test, because a unit test would need the
# .Fs capability to read the sources.
set -u
cd "$(dirname "$0")/.." || exit 1

# layer NAME FILE: the lines of the layer, from its first to its closing brace.
layer() { awk -v start="^pub layer $1:" '$0 ~ start { on = 1 } on { print } on && /^}/ { exit }' "$2"; }

live=$(layer 'Browser\\.Live' bloodwright/browser.blood)
answering=$(layer 'Browser\\.Answering' bloodwright/route.blood)
if [ -z "$live" ] || [ -z "$answering" ]; then
    echo "check-browser-layers: Browser.Live or Browser.Answering was not found" >&2
    exit 1
fi
# What Browser.Live would be with the handler.
wanted=$(printf '%s\n' "$live" | sed \
    -e 's|^pub layer Browser\.Live: Browser needs { Wire, std\.sys\.Clock } {$|pub layer Browser.Answering: Browser needs { Wire, std.sys.Clock, RouteHandler } {|' \
    -e 's|{ _ => Reply\.Continue }|{ request => RouteHandler.answer(request) }|' \
    -e 's|live_page_state(mux, session, false)|live_page_state(mux, session, true)|')
if [ "$wanted" = "$live" ]; then
    echo "check-browser-layers: Browser.Live does not look as this script expects; mend the script" >&2
    exit 1
fi
if [ "$wanted" != "$answering" ]; then
    echo "Browser.Answering must be Browser.Live with the RouteHandler, and differs in more:" >&2
    printf '%s\n' "$wanted" > "${TMPDIR:-/tmp}/bloodwright-layer-wanted.$$"
    printf '%s\n' "$answering" | diff "${TMPDIR:-/tmp}/bloodwright-layer-wanted.$$" - >&2
    rm -f "${TMPDIR:-/tmp}/bloodwright-layer-wanted.$$"
    exit 1
fi
echo "ok: Browser.Answering is Browser.Live with the RouteHandler"
