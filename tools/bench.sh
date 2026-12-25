#!/bin/sh
# Measures Bloodwright against a real browser in a release build. Exits with 1 when a
# measurement is over its budget. The measurements are in e2e/bench.blood.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome tools/bench.sh
set -u
cd "$(dirname "$0")/.." || exit 1

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-bench.XXXXXX") || exit 1
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
blood build e2e.bench.main --release -o "$work/bench" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }
"$work/bench"
