#!/usr/bin/env bash
# Copy the vendor-side images of an installed crDroid 16 from the tablet (adb, root via su)
# into $PREBUILTS, and check them against crDroid's own vbmeta. Reads only; writes nothing
# to the tablet except a temp dir.
#   BOOT=<img> INIT_BOOT=<img>   use these instead of the slot's boot / init_boot, e.g. when
#                                the slot carries a boot menu or a KernelSU-patched init_boot.
set -euo pipefail
. "$(dirname "$0")/common.sh"
AVBTOOL="python3 $SRC/external/avb/avbtool.py"
mkdir -p "$PREBUILTS"; cd "$PREBUILTS"

su_() { adb exec-out "su -c '$1'"; }
slot=$(adb shell getprop ro.boot.slot_suffix | tr -d '\r')
ver=$(adb shell getprop ro.crdroid.version | tr -d '\r')
[ "$ver" = 16.0 ] || { echo "running crDroid is '$ver', expected 16.0" >&2; exit 1; }
[ "$(su_ id -u | tr -d '\r')" = 0 ] || { echo "no root over adb (su)" >&2; exit 1; }
echo "slot $slot, crDroid $(adb shell getprop ro.crdroid.display.version | tr -d '\r')"

for p in vendor odm vendor_dlkm system_dlkm; do
    echo "  $p"; su_ "cat /dev/block/mapper/$p$slot" > $p.img
done
for p in boot init_boot vendor_boot dtbo vbmeta recovery; do
    echo "  $p"; su_ "cat /dev/block/by-name/$p$slot" > $p.img
done
[ -n "${BOOT:-}" ] && cp "$BOOT" boot.img
[ -n "${INIT_BOOT:-}" ] && cp "$INIT_BOOT" init_boot.img

# The stock GKI kernel is an EFI-stub Image ("MZ"); a boot menu payload is not.
python3 "$SRC/system/tools/mkbootimg/unpack_bootimg.py" --boot_img boot.img --out .boot >/dev/null
[ "$(head -c2 .boot/kernel)" = MZ ] || { echo "boot.img is not crDroid's stock boot: pass BOOT=<stock boot.img>" >&2; exit 1; }
rm -rf .boot

# Every hash/hashtree partition must match crDroid's vbmeta (catches a patched init_boot).
key=$(mktemp); trap 'rm -f "$key"' EXIT
$AVBTOOL extract_public_key --key "$SRC/external/avb/test/data/testkey_rsa4096.pem" --output "$key"
$AVBTOOL verify_image --image vbmeta.img --expected_chain_partition "boot:3:$key" \
    --expected_chain_partition "recovery:1:$key" --expected_chain_partition "vbmeta_system:2:$key" ||
    { echo "images do not match vbmeta: pass the stock image (INIT_BOOT=..., BOOT=...)" >&2; exit 1; }
$AVBTOOL verify_image --image boot.img --expected_chain_partition "x:9:$key" >/dev/null
$AVBTOOL verify_image --image recovery.img --expected_chain_partition "x:9:$key" >/dev/null

# System-side blobs crDroid 16 ships for this device (device/lenovo/elden/prebuilt/extras.mk)
mkdir -p extras
pull() { su_ "cat $1" > "extras/${2:-$(basename "$1")}"; }
pull /system/priv-app/ZuiCamera/ZuiCamera.apk
pull /system/priv-app/ZuiCameraAssistant/ZuiCameraAssistant.apk
pull /system/priv-app/ZuiCameraQR/ZuiCameraQR.apk
pull /system_ext/priv-app/daxService/daxService.apk
pull /system_ext/bin/folio-daemon
pull /system_ext/etc/init/folio_daemon.rc
pull /system/etc/default-permissions/default-permissions-com.zui.camera.xml
pull /system/etc/permissions/privapp-permissions-com.zui.camera.xml
pull /system/etc/permissions/privapp-permissions-com.zui.camera.assistant.xml
pull /system_ext/etc/permissions/privapp-permissions-com.dolby.daxservice.xml
pull /product/etc/displayconfig/display_id_4630946261688083603.xml

sha256sum *.img extras/* > SHA256SUMS
echo "prebuilts OK in $PREBUILTS"
