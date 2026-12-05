#!/usr/bin/env bash
# Add the elden device tree, overlays and patches to the synced tree. Safe to run again.
set -euo pipefail
. "$(dirname "$0")/common.sh"

cp -r "$REPO_ROOT/overlays/y700-overlays" "$SRC/vendor/lineage/build/target/product/"
rm -rf "$SRC/device/lenovo/elden"; mkdir -p "$SRC/device/lenovo"
cp -r "$REPO_ROOT/device/lenovo/elden" "$SRC/device/lenovo/elden"

# Prebuilt vendor side, hard-linked (falls back to copying across filesystems).
if [ -f "$PREBUILTS/SHA256SUMS" ]; then
    d="$SRC/device/lenovo/elden-prebuilt"; rm -rf "$d"; mkdir -p "$d"
    for p in $PREBUILT_IMAGES; do ln "$PREBUILTS/$p.img" "$d/" 2>/dev/null || cp "$PREBUILTS/$p.img" "$d/"; done
    # The build wants $OUT/kernel for the target files; take it from the prebuilt boot.img.
    python3 "$SRC/system/tools/mkbootimg/unpack_bootimg.py" --boot_img "$d/boot.img" --out "$d/.boot" >/dev/null
    mv "$d/.boot/kernel" "$d/kernel"; rm -rf "$d/.boot"
    # System-side blobs (ZUI camera, Dolby, folio daemon), optional
    if [ -d "$PREBUILTS/extras" ]; then
        mkdir -p "$d/extras"
        for f in "$PREBUILTS"/extras/*; do ln "$f" "$d/extras/" 2>/dev/null || cp "$f" "$d/extras/"; done
        cp "$REPO_ROOT/device/lenovo/elden/prebuilt/extras.bp" "$d/Android.bp"
    fi
else
    echo "no prebuilts in $PREBUILTS: run scripts/extract-prebuilts.sh first" >&2; exit 1
fi

apply() { # <git dir> <patch>
    if git -C "$1" apply --reverse --check "$2" 2>/dev/null; then
        echo "already applied: $(basename "$2")"
    else
        git -C "$1" apply "$2" && echo "applied: $(basename "$2")"
    fi
}
[ -d "$SRC/vendor/gapps" ] && apply "$SRC/vendor/gapps" "$REPO_ROOT/patches/vendor_gapps-drop-crdroid-duplicates.patch"
apply "$SRC/build/make" "$REPO_ROOT/patches/build_make-prebuilt-partition-props.patch"
