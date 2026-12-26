#!/bin/sh
# Builds the web version and publishes it to https://dima.murshiduk.com/
# (GitHub Pages, branch gh-pages), with the Android download page at /apk/.
# The published APK is kept unless a new one is given:  tool/publish_web.sh new.apk
set -e
apk=$1; [ -z "$apk" ] || apk=$(realpath "$apk")
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn --no-wasm-dry-run --base-href /
url=$(git remote get-url origin); rev=$(git rev-parse --short HEAD)
out=$(mktemp -d); cp -r build/web/. "$out"
if [ -n "$apk" ]; then cp "$apk" "$out/apk/DIMA-Draw.apk"
else git fetch -q --depth 1 origin gh-pages; git show FETCH_HEAD:apk/DIMA-Draw.apk > "$out/apk/DIMA-Draw.apk"; fi
cd "$out"; touch .nojekyll
git init -q -b gh-pages; git add -A; git commit -qm "Web version of $rev"
git push -f "$url" gh-pages
