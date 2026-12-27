#!/bin/sh
# Prints the version that a tag names, without its v. Fails unless the tag is v<major>.<minor>.<patch>,
# with a suffix for a prerelease, and bloodwright/package.blood has that version. Blood shows users the
# version of the package and not the tag. A prerelease such as v0.1.0-rc.1 also goes with 0.1.0.
#   tools/release/check-tag.sh v0.1.0         -> 0.1.0
#   tools/release/check-tag.sh v0.1.0-rc.1    -> 0.1.0-rc.1
set -eu
cd "$(dirname "$0")/../.."
tag=${1:?usage: check-tag.sh TAG}
number='(0|[1-9][0-9]*)'
if [ "$(printf '%s\n' "$tag" | wc -l)" -ne 1 ] ||
    ! printf '%s\n' "$tag" | grep -Eq "^v$number\.$number\.$number(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?\$"; then
    echo "check-tag: the tag $tag is not a version such as v0.1.0 or v0.1.0-rc.1" >&2
    exit 1
fi
version=${tag#v}
package=$(sed -n 's/^ *version: *"\([^"]*\)".*/\1/p' bloodwright/package.blood | head -1)
if [ "$package" != "$version" ] && [ "$package" != "${version%%-*}" ]; then
    echo "check-tag: the tag is $tag, but bloodwright/package.blood has the version '$package'" >&2
    exit 1
fi
printf '%s\n' "$version"
