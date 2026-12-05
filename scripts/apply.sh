#!/usr/bin/env bash
# Add the elden overlays and patches to the synced tree. Safe to run again.
set -euo pipefail
. "$(dirname "$0")/common.sh"

cp -r "$REPO_ROOT/overlays/y700-overlays" "$SRC/vendor/lineage/build/target/product/"

apply() { # <git dir> <patch>
    if git -C "$1" apply --reverse --check "$2" 2>/dev/null; then
        echo "already applied: $(basename "$2")"
    else
        git -C "$1" apply "$2" && echo "applied: $(basename "$2")"
    fi
}
apply "$SRC/vendor/lineage" "$REPO_ROOT/patches/vendor_lineage-elden-gsi.patch"
[ -d "$SRC/vendor/gapps" ] && apply "$SRC/vendor/gapps" "$REPO_ROOT/patches/vendor_gapps-drop-crdroid-duplicates.patch"
