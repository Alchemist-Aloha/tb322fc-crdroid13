#!/usr/bin/env bash
# Dirty-flash check: compare signing certificates of the system apps on an installed crDroid 16
# with the device build. A package whose certificate changes loses its data; a system package
# that disappears is uninstalled.
#   check-signatures.sh [pull]   "pull" first copies the system APKs from the tablet over adb.
set -euo pipefail
. "$(dirname "$0")/common.sh"
ref=$PREBUILTS/ref/apks; mkdir -p "$ref"
bin=$SRC/out/host/linux-x86
cert() { java -jar "$bin/framework/apksigner.jar" verify --print-certs "$1" 2>/dev/null |
         grep -m1 'certificate SHA-256 digest' | sed 's/.*digest: //'; }

if [ "${1:-}" = pull ]; then
    adb shell pm list packages -f -s | tr -d '\r' | sed 's/^package://' | while IFS= read -r l; do
        path=${l%=*}; pkg=${l##*=}
        case $path in /system/*|/system_ext/*|/product/*) adb pull "$path" "$ref/$pkg.apk" >/dev/null;; esac
    done
fi

declare -A new
while IFS= read -r apk; do
    pkg=$("$bin/bin/aapt2" dump packagename "$apk" 2>/dev/null) || continue
    new[$pkg]=$apk
done < <(find "$OUT_DEVICE"/{system,system_ext,product} -name '*.apk')

bad=0 gone=0 same=0
for apk in "$ref"/*.apk; do
    pkg=$(basename "$apk" .apk)
    if [ -z "${new[$pkg]:-}" ]; then echo "GONE     $pkg"; gone=$((gone+1)); continue; fi
    if [ "$(cert "$apk")" = "$(cert "${new[$pkg]}")" ]; then same=$((same+1))
    else echo "CHANGED  $pkg"; bad=$((bad+1)); fi
done
echo "same: $same  changed: $bad  gone: $gone"
[ "$bad" = 0 ]
