#!/usr/bin/env bash
# Build the elden A/B OTA zip (system side from source, vendor side prebuilt), flashable from
# TWRP or crDroid recovery over crDroid 16 like crDroid's own OTA. Docker, host uid 1000.
#   GAPPS=true|false   include MindTheGapps (default true)
set -euo pipefail
. "$(dirname "$0")/common.sh"
GAPPS=${GAPPS:-true}
[ -f "$SRC/device/lenovo/elden-prebuilt/vendor.img" ] || { echo "run extract-prebuilts.sh and apply.sh first" >&2; exit 1; }
mkdir -p "$CCACHE" "$DIST"
docker build -q -t "$IMAGE" "$REPO_ROOT/docker" >/dev/null

docker run --rm -e WITH_GAPPS="$GAPPS" -v "$SRC:/src" -v "$CCACHE:/ccache" -w /src "$IMAGE" bash -c '
    set -e
    ccache -M 50G >/dev/null && ccache -o compression=true
    source build/envsetup.sh && lunch '"$LUNCH_DEVICE"' >/dev/null
    m -j$(nproc) target-files-package otatools

    # Add crDroid 16 recovery (prebuilt, test-key signed) and rebuild vbmeta with its chain.
    tf=$(ls -t $OUT/obj/PACKAGING/target_files_intermediates/*-target_files*.zip | head -1)
    w=$OUT/elden-ota; rm -rf $w; mkdir -p $w/tf
    unzip -q "$tf" -d $w/tf
    cp device/lenovo/elden-prebuilt/recovery.img $w/tf/IMAGES/recovery.img
    sed -i "/^no_recovery=/d" $w/tf/META/misc_info.txt
    grep -qx recovery $w/tf/META/ab_partitions.txt || echo recovery >> $w/tf/META/ab_partitions.txt
    rm -f $w/tf/IMAGES/vbmeta.img
    add_img_to_target_files -a $w/tf
    (cd $w/tf && zip -qry ../target_files.zip .)
    ota_from_target_files --extracted_input_target_files $w/tf $w/target_files.zip $w/ota.zip
    cp $w/tf/IMAGES/vbmeta.img $w/vbmeta.img'

ver=$(sed -n "s/^ro.crdroid.display.version=//p" "$OUT_DEVICE/product/etc/build.prop")
name="crDroid-$ver-elden$([ "$GAPPS" = true ] && echo -gapps)"
mkdir -p "$DIST/$name"
cp "$OUT_DEVICE/elden-ota/ota.zip" "$DIST/$name/$name.zip"
cd "$DIST/$name"
# GitHub release assets are limited to 2 GiB: also ship the zip as .001, .002, … (cat or 7-Zip to join).
rm -f "$name.zip".0*
split -b 1500M -d -a 3 --numeric-suffixes=1 "$name.zip" "$name.zip."
sha256sum "$name.zip" "$name.zip".0* > SHA256SUMS && ls -la
