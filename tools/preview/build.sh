#!/bin/sh
# Put the quick-paste window into a folder as a page for a web browser, with sample clips
# (mock.js) in place of the app. For looking at a change to ui/ without building the app.
#
#   tools/preview/build.sh [output-folder]      (default: _preview)
#   then open index.html there; ?theme=dark and ?theme=light choose the theme
set -eu
cd "$(dirname "$0")/../.."
out="${1:-_preview}"
mkdir -p "$out/lang"
cp ui/*.css ui/*.js ui/*.png tools/preview/mock.js "$out/"
cp ui/lang/*.json "$out/lang/"
for page in index viewer settings; do
    sed -e 's#<script src="common.js"></script>#<script src="mock.js"></script><script src="common.js"></script>#' "ui/$page.html" > "$out/$page.html"
    grep -q 'src="mock.js"' "$out/$page.html" || { echo "error: ui/$page.html no longer loads common.js the way this script expects" >&2; exit 1; }
done
echo "preview in $out"
