#!/bin/sh
# Prints the version that a tag names, without its v. The tag is the only place where a release gets its
# version from. Fails unless the tag is v<major>.<minor>.<patch>, with a suffix for a prerelease.
#   tools/release/check-tag.sh v0.1.0         -> 0.1.0
#   tools/release/check-tag.sh v0.1.0-rc.1    -> 0.1.0-rc.1
set -eu
tag=${1:?usage: check-tag.sh TAG}
number='(0|[1-9][0-9]*)'
if [ "$(printf '%s\n' "$tag" | wc -l)" -ne 1 ] ||
    ! printf '%s\n' "$tag" | grep -Eq "^v$number\.$number\.$number(-[0-9A-Za-z]+([.-][0-9A-Za-z]+)*)?\$"; then
    echo "check-tag: the tag $tag is not a version such as v0.1.0 or v0.1.0-rc.1" >&2
    exit 1
fi
printf '%s\n' "${tag#v}"
