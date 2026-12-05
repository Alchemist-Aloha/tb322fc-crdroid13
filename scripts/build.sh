#!/usr/bin/env bash
# Build system.img + vbmeta.img in Docker (Ubuntu 24.04, host uid 1000 assumed).
#   GAPPS=true|false        include MindTheGapps (default true)
#   DEBUG_ADB_KEY=<path>    debug build: adb at boot, this public key pre-trusted. Never release.
set -euo pipefail
. "$(dirname "$0")/common.sh"
GAPPS=${GAPPS:-true}
mkdir -p "$CCACHE"

docker build -q -t "$IMAGE" "$REPO_ROOT/docker" >/dev/null

env=(-e WITH_GAPPS="$GAPPS")
rm -f "$SRC/.debug-adbkey.pub"
if [ -n "${DEBUG_ADB_KEY:-}" ]; then
    cp "$DEBUG_ADB_KEY" "$SRC/.debug-adbkey.pub"
    env+=(-e WITH_ADB_INSECURE=true -e DEBUG_ADB_KEY=.debug-adbkey.pub)
    echo "WARNING: debug build (insecure adb), do not publish it" >&2
fi

docker run --rm "${env[@]}" -v "$SRC:/src" -v "$CCACHE:/ccache" -w /src "$IMAGE" bash -c "
    ccache -M 50G >/dev/null && ccache -o compression=true &&
    source build/envsetup.sh && lunch $LUNCH >/dev/null &&
    m -j\$(nproc) systemimage vbmetaimage"
ls -la "$OUT/system.img" "$OUT/vbmeta.img"
