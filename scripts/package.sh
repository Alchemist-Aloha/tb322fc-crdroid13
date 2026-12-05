#!/usr/bin/env bash
# Package the last build for DSU / release: <name>.img.gz, vbmeta.img, SHA256SUMS, build-info.txt.
#   NAME=<base name>   default crDroid-13-tb322fc-gsi-arm64-<date>-<gapps|vanilla>
set -euo pipefail
. "$(dirname "$0")/common.sh"
props=$OUT/system/build.prop
grep -q '^ro.debuggable=1\|persist.sys.usb.config=adb' "$props" && echo "WARNING: this looks like a debug build" >&2
variant=vanilla; [ -d "$OUT/system/product/priv-app/Phonesky" ] && variant=gapps
NAME=${NAME:-crDroid-13-tb322fc-gsi-arm64-$(date +%Y%m%d)-$variant}
d=$DIST/$NAME; mkdir -p "$d"

gzip -1 -c "$OUT/system.img" > "$d/$NAME.img.gz"     # gzip: what gsi_tool / DSU read directly
cp "$OUT/vbmeta.img" "$d/"
{
    echo "variant: $variant"
    echo "system.img bytes: $(stat -c %s "$OUT/system.img")   (pass to --gsi-size / KEY_SYSTEM_SIZE)"
    grep -h -E '^ro\.(crdroid\.(build\.)?version|crdroid\.display\.version|build\.version\.release|build\.id)=' \
        "$OUT/system/build.prop" "$OUT/system/product/etc/build.prop" 2>/dev/null || true
    echo "vendor/gapps: $(git -C "$SRC/vendor/gapps" rev-parse HEAD 2>/dev/null || echo none)"
} > "$d/build-info.txt"
(cd "$SRC" && repo manifest -r -o "$d/manifest.xml" 2>/dev/null) || true
(cd "$d" && sha256sum "$NAME.img.gz" vbmeta.img > SHA256SUMS)
ls -la "$d"; cat "$d/build-info.txt"
