#!/bin/sh
# Builds the programs of tools/release/programs.txt for one target, optimized, and packs them with the
# license and the README into <out>/bloodwright-<version>-<target>.tar.gz, with a .sha256 next to it.
# Prints nothing and makes nothing when the list is empty.
#   tools/release/build.sh 0.2.0 macos-arm64 dist
set -eu
cd "$(dirname "$0")/../.."
version=${1:?usage: build.sh VERSION TARGET OUT}
target=${2:?usage: build.sh VERSION TARGET OUT}
out=${3:?usage: build.sh VERSION TARGET OUT}
programs=$(grep -v '^[[:space:]]*#' tools/release/programs.txt | grep -v '^[[:space:]]*$' || true)
[ -n "$programs" ] || { echo "build: no programs in tools/release/programs.txt, nothing to build" >&2; exit 0; }
name="bloodwright-$version-$target"
work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-release.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/$name/bin" "$out"
printf '%s\n' "$programs" | while read -r binary entry rest; do
    [ -n "$entry" ] && [ -z "$rest" ] || { echo "build: bad line in programs.txt: $binary $entry $rest" >&2; exit 1; }
    blood build "$entry" --release --target "$target" -o "$work/$name/bin/$binary"
done
cp LICENSE README.md CHANGELOG.md "$work/$name/"
tar -czf "$out/$name.tar.gz" -C "$work" "$name"
(cd "$out" && if command -v sha256sum >/dev/null 2>&1; then sha256sum "$name.tar.gz"; else shasum -a 256 "$name.tar.gz"; fi > "$name.tar.gz.sha256")
echo "$out/$name.tar.gz"
