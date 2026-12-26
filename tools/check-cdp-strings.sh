#!/bin/sh
# Fails if a CDP method name, such as "Page.navigate", appears in a library file other than
# cdp.blood and the cdp_*.blood files beside it. cdp_session.blood is checked like any other file:
# it is the public CDPSession and not one of them. Tests may name methods, and so may comments.
# A shell script and not a unit test, because a unit test would need the .Fs capability to read
# the sources.
set -u
cd "$(dirname "$0")/.." || exit 1

found=0
for file in $(find bloodwright -name '*.blood' ! -name '*_tests.blood' ! -name package.blood); do
    case "${file##*/}" in
        cdp_session.blood) ;;
        cdp.blood | cdp_*.blood) continue ;;
    esac
    # Comment lines are blanked, not removed, so that the line numbers stay right.
    if sed 's|^[[:space:]]*//.*||' "$file" | grep -nE '"[A-Z][A-Za-z]*\.[a-z][A-Za-z]*"' | sed "s|^|$file:|" | grep .; then
        found=1
    fi
done
if [ "$found" -ne 0 ]; then
    echo "CDP method names belong in bloodwright/cdp.blood or a bloodwright/cdp_*.blood beside it (not cdp_session.blood)" >&2
    exit 1
fi
echo "ok: CDP method names only in bloodwright/cdp.blood and bloodwright/cdp_*.blood"
