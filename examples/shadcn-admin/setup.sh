#!/bin/sh
# Fetches the shadcn-admin app at the commit that the tests were written for, and builds it into
# app/dist. Needs git, Node 22 and pnpm. Run it once, and again when COMMIT changes.
set -eu
cd "$(dirname "$0")"
COMMIT=de00d9aecf83d50a2aba9770fdf25c4811b39281

if [ ! -d app/.git ]; then
    git init --quiet app
    git -C app remote add origin https://github.com/satnaing/shadcn-admin.git
fi
git -C app fetch --quiet --depth 1 origin "$COMMIT"
git -C app checkout --quiet --detach FETCH_HEAD
cd app
pnpm install --frozen-lockfile
pnpm build
echo "ok: the app is built at $COMMIT. Now run the tests in tests/."
