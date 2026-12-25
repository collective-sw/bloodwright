#!/bin/sh
# Fails unless the tag is v<version>, with the version that bloodwright/package.blood has.
#   tools/release/check-tag.sh v0.2.0
# A tag with a suffix, such as v0.2.0-rc.1, is a prerelease of that version.
set -eu
cd "$(dirname "$0")/../.."
tag=${1:?usage: check-tag.sh TAG}
version=$(sed -n 's/^ *version: *"\([^"]*\)".*/\1/p' bloodwright/package.blood | head -1)
[ -n "$version" ] || { echo "check-tag: no version in bloodwright/package.blood" >&2; exit 1; }
case "$tag" in
    "v$version" | "v$version"-*) echo "$version" ;;
    *) echo "check-tag: the tag $tag does not match version $version of bloodwright/package.blood" >&2; exit 1 ;;
esac
