#!/bin/sh
# Prints the part of CHANGELOG.md for one version: what is under its "## <version>" heading, up to the
# next heading of that level. A prerelease such as 0.2.0-rc.1 takes the part of 0.2.0 when it has none of
# its own. Without a part for the version, it is the one under "## Unreleased". Fails when there is none.
#   tools/release/notes.sh 0.2.0
set -eu
cd "$(dirname "$0")/../.."
version=${1:?usage: notes.sh VERSION}
for name in "$version" "${version%%-*}" Unreleased; do
    notes=$(awk -v want="## $name" '
        /^## / { on = ($0 == want || index($0, want " ") == 1); next }
        on { print }
    ' CHANGELOG.md)
    if [ -n "$(printf %s "$notes" | tr -d '[:space:]')" ]; then
        printf '%s\n' "$notes"
        exit 0
    fi
done
echo "notes: CHANGELOG.md has no part for $version, and nothing under Unreleased" >&2
exit 1
