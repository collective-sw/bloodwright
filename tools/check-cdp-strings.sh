#!/bin/sh
# Fails if a CDP method name, such as "Page.navigate", appears in a library file other than
# cdp.blood. Tests may name them, and so may comments. A shell script and not a unit test,
# because a unit test would need the .Fs capability to read the sources.
set -u
cd "$(dirname "$0")/.." || exit 1

found=0
for file in $(find bloodwright -name '*.blood' ! -name '*_tests.blood' ! -name cdp.blood ! -name package.blood); do
    # Comment lines are blanked, not removed, so that the line numbers stay right.
    if sed 's|^[[:space:]]*//.*||' "$file" | grep -nE '"[A-Z][A-Za-z]*\.[a-z][A-Za-z]*"' | sed "s|^|$file:|" | grep .; then
        found=1
    fi
done
if [ "$found" -ne 0 ]; then
    echo "CDP method names belong in bloodwright/cdp.blood" >&2
    exit 1
fi
echo "ok: CDP method names only in bloodwright/cdp.blood"
