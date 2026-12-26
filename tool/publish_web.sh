#!/bin/sh
# Builds the web version and publishes it to https://imadmfas.github.io/deemadraw/
# (GitHub Pages, branch gh-pages).
set -e
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --base-href /deemadraw/
url=$(git remote get-url origin); rev=$(git rev-parse --short HEAD)
out=$(mktemp -d); cp -r build/web/. "$out"; cd "$out"; touch .nojekyll
git init -q -b gh-pages; git add -A; git commit -qm "Web version of $rev"
git push -f "$url" gh-pages
