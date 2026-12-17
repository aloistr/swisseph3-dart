#!/bin/bash
# Copies the files of the Swiss Ephemeris 3 C library that the package
# needs into csrc/ (and two data files for the tests into test/data/).
# Only these copies go into the published package: pub follows symlinks
# and would publish a whole SE3 tree (dry run 16-dec-2026).
#
# Usage: tool/import_se.sh [SE3 tree]
#   e.g. a clone of github.com/aloistr/swisseph3 at a release tag such as
#   v3.02.00.
# Reads the SE3 tree only. Files copied:
#   - the C files of the SWEOBJ line of its makefile (.o -> .c),
#   - the headers these include with #include "...", recursively,
#   - LICENSE,
#   - sefstars.txt and seorbel.txt -> test/data/ (tests only); in
#     ephe/optional/ since v3.02.00 (before: ephe/).
# csrc/SE_SOURCE records version and commit (no local paths: it is public).
# Afterwards: dart run tool/ffigen.dart; dart test.
set -e
[ $# -eq 1 ] || { echo "usage: $0 SE3-tree" >&2; exit 2; }
SRC=$1
TOP=$(cd "$(dirname "$0")/.." && pwd)
DST=$TOP/csrc
DATA=$TOP/test/data
[ -f "$SRC/makefile" ] || { echo "no makefile in $SRC" >&2; exit 1; }
# C files from SWEOBJ
OBJS=$(sed -n 's/^SWEOBJ *= *//p' "$SRC/makefile")
[ -n "$OBJS" ] || { echo "no SWEOBJ line in $SRC/makefile" >&2; exit 1; }
CFILES=""
for o in $OBJS; do CFILES="$CFILES ${o%.o}.c"; done
# headers: local #include "x.h" of the C files, then of the headers found
HFILES=""
TODO=$CFILES
while [ -n "$TODO" ]; do
  NEXT=""
  for f in $TODO; do
    for h in $(sed -n 's/^[[:space:]]*#[[:space:]]*include[[:space:]]*"\([^"]*\)".*/\1/p' "$SRC/$f"); do
      [ -f "$SRC/$h" ] || continue
      case " $HFILES " in *" $h "*) ;; *) HFILES="$HFILES $h"; NEXT="$NEXT $h";; esac
    done
  done
  TODO=$NEXT
done
# copy; old C files and headers of csrc/ are removed first, so that a file
# dropped from SWEOBJ does not stay in the package
mkdir -p "$DST" "$DATA"
rm -f "$DST"/*.c "$DST"/*.h
for f in $CFILES $HFILES LICENSE; do cp -p "$SRC/$f" "$DST/$f"; done
for f in sefstars.txt seorbel.txt; do
  if [ -f "$SRC/ephe/optional/$f" ]; then cp -p "$SRC/ephe/optional/$f" "$DATA/$f"; else cp -p "$SRC/ephe/$f" "$DATA/$f"; fi
done
# record version and commit
VER=$(sed -n 's/^#define SE_VERSION *"\([^"]*\)".*/\1/p' "$SRC/sweph.h")
COMMIT=$(git -C "$SRC" rev-parse HEAD 2>/dev/null || echo unknown)
TAG=$(git -C "$SRC" describe --tags --exact-match 2>/dev/null || echo none)
DIRTY=$(git -C "$SRC" status --porcelain --untracked-files=no 2>/dev/null | head -1)
{
  echo "SE_VERSION=$VER"
  echo "COMMIT=$COMMIT"
  echo "TAG=$TAG"
  [ -n "$DIRTY" ] && echo "DIRTY=yes (uncommitted changes in the SE3 tree)"
  echo "IMPORTED=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$DST/SE_SOURCE"
echo "copied $(echo $CFILES | wc -w) C files, $(echo $HFILES | wc -w) headers, LICENSE to csrc/"
cat "$DST/SE_SOURCE"
[ -z "$DIRTY" ] || echo "WARNING: the SE3 tree has uncommitted changes; not for a release" >&2
