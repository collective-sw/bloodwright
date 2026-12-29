#!/bin/sh
# Builds bloodwright-mcp and talks to it as a client does, over its standard input and output, about pages of a
# server of its own. Prints one line for each check and exits with 1 unless all are right and no Chrome process
# and no temporary profile is left behind. No window opens. Needs python3.
#
#   BLOODWRIGHT_CHROME=/path/to/chrome-headless-shell tools/mcp-check.sh
#
# BLOODWRIGHT_MCP names a program that is built already.
set -u
cd "$(dirname "$0")/.." || exit 1
: "${BLOODWRIGHT_CHROME:?must name the headless shell}"

work=$(mktemp -d "${TMPDIR:-/tmp}/bloodwright-mcp-check.XXXXXX") || exit 1
work=$(cd "$work" && pwd -P)
trap 'rm -rf "$work"' EXIT
trap 'exit 1' INT TERM
server=${BLOODWRIGHT_MCP:-$work/bloodwright-mcp}
[ -n "${BLOODWRIGHT_MCP:-}" ] || blood build mcp_server.main -o "$server" >"$work/build.log" 2>&1 || { cat "$work/build.log" >&2; exit 1; }
python3 tools/mcp-check.py "$server" "$work"
