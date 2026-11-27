#!/usr/bin/env bash
# Downloads TablePro's prebuilt static libraries (release libs-7) and keeps the ones this package links,
# into apple/Libs (gitignored upstream), after checking them against moonly/checksums.sha256 (committed, so the archive cannot replace them).
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../apple"
sums=../moonly/checksums.sha256

TAG="libs-7"
ARCHIVE="tablepro-libs-7.tar.gz"
if shasum -a 256 -c "$sums" --quiet 2>/dev/null; then
    echo "Libs/ already matches checksums.sha256"
    exit 0
fi

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
curl -fSL -o "$work/$ARCHIVE" "https://github.com/TableProApp/TablePro/releases/download/$TAG/$ARCHIVE"
mkdir -p "$work/x" Libs
tar -xzf "$work/$ARCHIVE" -C "$work/x"
for lib in libpq libpgcommon libpgport libmariadb libhiredis libhiredis_ssl libssl libcrypto; do
    src="$(find "$work/x" -name "${lib}_universal.a" -print -quit)"
    [[ -n "$src" ]] || { echo "ERROR: ${lib}_universal.a not in $ARCHIVE" >&2; exit 1; }
    cp "$src" "Libs/$lib.a"
done
shasum -a 256 -c "$sums" --quiet || { echo "ERROR: Libs/ does not match checksums.sha256" >&2; rm -f Libs/*.a; exit 1; }
echo "Libs/ OK"
