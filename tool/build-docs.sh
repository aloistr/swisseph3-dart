#!/bin/sh
# Builds the API documentation of swisseph3 with dart doc into OUTDIR,
# e.g. /wwd/swisseph/bindings/dart for www.astro.com/swisseph/bindings/dart/
#   tool/build-docs.sh OUTDIR
# Run it in the release clone, never in the development tree.
# Structure: dartdoc_options.yaml (categories) and doc/*.md, doc/header.html
# (title "Dart Swisseph3" and the link to all bindings on every page).
set -e
[ $# -eq 1 ] || { echo "usage: $0 OUTDIR" >&2; exit 2; }
OUT=$1
cd "$(dirname "$0")/.."
dart pub get >/dev/null
rm -rf "$OUT.new"
dart doc --output "$OUT.new"
# the top address must show a page also where the server only knows index.htm
cp "$OUT.new/index.html" "$OUT.new/index.htm"
rm -rf "$OUT"
mv "$OUT.new" "$OUT"
du -sh --apparent-size "$OUT"
find "$OUT" -type f | wc -l
