#!/usr/bin/env bash
# Install a packaged image as a one-shot DSU over adb. Needs root (`su`, e.g. KernelSU) on the
# running Android. The tablet reboots into the GSI by itself when the write finishes.
#   dsu-install.sh <name>.img.gz <system.img bytes> [userdata GiB, default 8]
set -euo pipefail
img=$1; size=$2; data_gib=${3:-8}
remote=/data/local/tmp/dsu-system.img.gz

adb push "$img" "$remote"
[ "$(adb shell sha256sum "$remote" | cut -c1-64)" = "$(sha256sum "$img" | cut -c1-64)" ] \
    || { echo "checksum mismatch after push" >&2; exit 1; }
adb shell su -c 'gsi_tool wipe' || true

# Detached: gsi_tool reboots at the end, and an adb drop mid-write would kill a foreground install.
tmp=$(mktemp); trap 'rm -f "$tmp"' EXIT
cat > "$tmp" <<EOS
zcat $remote | gsi_tool install --gsi-size $size --userdata-size $((data_gib * 1024 * 1024 * 1024)) > /data/local/tmp/gsi-install.log 2>&1
echo EXIT=\$? >> /data/local/tmp/gsi-install.log
EOS
adb push "$tmp" /data/local/tmp/dsu-install.sh >/dev/null
adb shell "su -c 'nohup sh /data/local/tmp/dsu-install.sh >/dev/null 2>&1 &'"
echo "Installing; the tablet reboots into the GSI when done. Log: /data/local/tmp/gsi-install.log"
