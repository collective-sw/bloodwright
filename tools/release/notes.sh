#!/bin/sh
# Prints the part of CHANGELOG.md for one version: what is under its "## <version>" heading, up to the
# next heading of that level. Fails when the changelog has no such heading.
#   tools/release/notes.sh 0.2.0
set -eu
cd "$(dirname "$0")/../.."
version=${1:?usage: notes.sh VERSION}
notes=$(awk -v want="## $version" '
    /^## / { on = ($0 == want || index($0, want " ") == 1); next }
    on { print }
' CHANGELOG.md)
[ -n "$(printf %s "$notes" | tr -d '[:space:]')" ] || { echo "notes: CHANGELOG.md has no part for $version" >&2; exit 1; }
printf '%s\n' "$notes"
