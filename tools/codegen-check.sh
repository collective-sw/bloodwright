#!/bin/sh
# Proves the code recorder from end to end: records the sessions in codegen/sessions with
# bloodwright-codegen, without a window, puts the tests that it writes into a package of their own,
# checks that they compile and runs them against the same pages. Exits with 1 unless all of that
# works and no Chrome process and no temporary profile is left behind.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell tools/codegen-check.sh
set -u
cd "$(dirname "$0")/.." || exit 1

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-codegen-check.XXXXXX") || exit 1
pid=
trap '[ -n "$pid" ] && kill "$pid" 2>/dev/null; rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
mkdir "$work/tmp"
: "${BLOODWRIGHT_CHROME:?must name the headless shell}"
site="file://$(pwd)/e2e/pages"
bad=0

# A workspace with the library and one package that has only recorded tests.
into="$work/workspace"
mkdir -p "$into/recorded"
cp -R bloodwright "$into/bloodwright"
cp package.lock "$into/"
sed 's/members: \[.*\]/members: ["bloodwright", "recorded"]/' workspace.blood >"$into/workspace.blood"
cat >"$into/recorded/package.blood" <<'END'
Package {
    name: "recorded"
    test_caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler]
    deps: [Dep { name: "bloodwright", source: .Path { path: "../bloodwright" }, caps: [.Clock, .Env, .Fs, .Net, .Process, .Random, .Scheduler] }]
}
END

blood build codegen.main -o "$work/codegen" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }

# record NAME SESSION [options]
record() {
    name=$1 session=$2
    shift 2
    sed "s|SITE|$site|g" "codegen/sessions/$session.json" >"$work/$name.json"
    TMPDIR="$work/tmp" "$work/codegen" --headless --events "$work/$name.json" --name "$name" --output "$into/recorded/${name}_tests.blood" "$@" "$site/market.html" || { echo "$name: could not record" >&2; bad=1; }
}
record shopping shopping
record phone reader --device "iPhone 13" --test-id-attribute data-pw
record reader reader --viewport-size "900, 500" --color-scheme dark --lang de-DE --timezone Asia/Tokyo --user-agent "Tester 1" \
    --geolocation "52.5,-13.25" --test-id-attribute data-pw --load-storage "$(pwd)/codegen/sessions/state.json" --save-storage "$work/saved.json"
grep -q '"seat"' "$work/saved.json" || { echo "the storage was not saved" >&2; bad=1; }
# When the browser goes away in the middle, what was recorded so far is kept.
TMPDIR="$work/tmp" "$work/codegen" --headless --name gone --output "$work/gone.blood" "$site/market.html" 2>"$work/gone.err" &
pid=$!
for _ in $(seq 150); do grep -q 'page.goto' "$work/gone.blood" 2>/dev/null && break; sleep 0.1; done
# Only the browser of this run, and not the watchdog that cleans up after it.
# If no such browser is found, the recorder is ended itself, so that this script does not wait for ever.
pkill -f "^$BLOODWRIGHT_CHROME.*user-data-dir=$work/tmp/" || kill "$pid"
wait "$pid"
code=$?
[ "$code" -eq 0 ] && grep -q 'page.goto' "$work/gone.blood" || { echo "gone: exit=$code" >&2; cat "$work/gone.err" >&2; bad=1; }

# What is wrong with the command line is told, and nothing is started.
for wrong in "--device Fridge" "--viewport-size 800" "--color-scheme red" "--geolocation here" "--nonsense" "--events x" "a b"; do
    # shellcheck disable=SC2086
    "$work/codegen" --executable /nowhere/chrome $wrong >/dev/null 2>"$work/err"
    code=$?
    [ "$code" -eq 2 ] || { echo "$wrong: exit=$code" >&2; bad=1; }
done
[ -z "${SHOW:-}" ] || cat "$into"/recorded/*_tests.blood

(cd "$into" && blood check && TMPDIR="$work/tmp" BLOOD_NO_VERDICT_CACHE=1 blood test recorded --tag chrome) >"$work/out" 2>&1 || { cat "$work/out" >&2; bad=1; }
tail -1 "$work/out"
grep -q 'passed=3 failed=0' "$work/out" || bad=1

for _ in $(seq 60); do
    left=$(pgrep -f "user-data-dir=$work/tmp/" | wc -l | tr -d ' ')
    kept=$(find "$work/tmp" -maxdepth 1 -name 'bloodwright-*' | wc -l | tr -d ' ')
    [ "$left" -eq 0 ] && [ "$kept" -eq 0 ] && break
    sleep 0.1
done
echo "left behind: processes=$left profiles=$kept"
[ "$bad" -eq 0 ] && [ "$left" -eq 0 ] && [ "$kept" -eq 0 ]
