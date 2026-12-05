#!/usr/bin/env bash
# Shallow-sync crDroid 17.0 and MindTheGapps. Needs `repo` and `git-lfs` on PATH.
set -euo pipefail
. "$(dirname "$0")/common.sh"
mkdir -p "$SRC" && cd "$SRC"

[ -d .repo ] || repo init -u https://github.com/crdroidandroid/android.git -b "$CRDROID_BRANCH" \
    --git-lfs --depth=1 --no-clone-bundle -g default,-darwin,-mips,-notdefault

# android.googlesource.com throttles high parallelism (RESOURCE_EXHAUSTED): keep -j low and retry.
for i in 1 2 3 4 5 6; do
    repo sync -c -j6 --no-tags --no-clone-bundle --optimized-fetch --retry-fetches=5 && break
    [ "$i" = 6 ] && { echo "repo sync failed 6 times" >&2; exit 1; }
    echo "repo sync attempt $i failed, retrying in 5 min" >&2; sleep 300
done

[ -d vendor/gapps ] || git clone --depth=1 -b "$GAPPS_BRANCH" \
    https://gitlab.com/MindTheGapps/vendor_gapps.git vendor/gapps
