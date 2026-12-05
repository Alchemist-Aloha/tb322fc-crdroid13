# crDroid 13 for the Lenovo Legion Y700 Gen 4 (TB322FC, "elden")

Scripts, device tree and notes to build **crDroid 13 (v13.2, Android 17)** for the Lenovo Legion Y700 Gen 4 as an
**A/B OTA zip that flashes from TWRP or recovery over crDroid 16 (v12.12) without wiping data**, the same
way crDroid's own elden builds are installed.

Only the Android framework is built: system, system_ext and product. The vendor side comes unchanged from
crDroid 16 v12.12, which itself ships stock Lenovo ZUXOS 1.5.10.259 vendor images. That covers vendor, odm,
vendor_dlkm, system_dlkm, vendor_boot, dtbo, the 6.6 kernel (boot), init_boot and recovery. The same
AOSP test keys and product identity are used, so apps keep their data.

| Piece | Why |
| --- | --- |
| `device/lenovo/elden` | Small device tree: prebuilt vendor side, crDroid 16's partition and AVB layout, its device props, LenovoParts (stylus settings). |
| Dalvik heap profile (`phone-xhdpi-8192`) | The vendor sets only `heapgrowthlimit`; without `heapsize` system_server is capped at 16 MB and crash-loops behind the boot animation. |
| Elden overlays (framework, Settings, SystemUI) | Value for value from crDroid 16. Without them: no navigation bar → no taskbar → **no back gesture**, **60 Hz** cap, no auto-brightness, no lid sleep / double-tap-to-wake. |
| MindTheGapps (optional, built in) | Flash the `-gapps` zip over a crDroid 16 + GApps install. Three files crDroid already ships are dropped from the GApps tree to avoid build conflicts. |

How to flash and what to check first: **[docs/FLASHING.md](docs/FLASHING.md)**.
Findings from bring-up: [docs/FINDINGS.md](docs/FINDINGS.md). What works: [docs/STATUS.md](docs/STATUS.md).
The earlier GSI/DSU version (boot crDroid 13 from crDroid 16 without flashing) is on the
[`dsu`](../../tree/dsu) branch.

## Status

**Experimental.** Flashed and booted over crDroid 16 v12.12 with data kept (see
[docs/STATUS.md](docs/STATUS.md)). The release zip is split into parts for GitHub's 2 GiB limit; join them as
described in [docs/FLASHING.md](docs/FLASHING.md#download). The tablet has no fingerprint sensor; face unlock
is included.

## Build

Requirements: Linux x86-64, Docker, `repo`, `git-lfs`, adb, ~250 GB free disk (135 GB shallow source, ~100 GB
`out/`, up to 50 GB ccache), 32+ GB RAM recommended. The build runs in an Ubuntu 24.04 container
([docker/Dockerfile](docker/Dockerfile)); it assumes your host uid is 1000.

```sh
./scripts/sync.sh                 # shallow repo sync of crDroid 17.0 + MindTheGapps cinnamonbun
./scripts/extract-prebuilts.sh    # vendor-side images from a tablet running crDroid 16 v12.12 (adb + root)
./scripts/apply.sh                # device tree, overlays, prebuilts, GApps patch (idempotent)
GAPPS=true ./scripts/build-device.sh   # or GAPPS=false → work/dist/<name>/<name>.zip, .zip.001/.002, SHA256SUMS
./scripts/check-signatures.sh pull     # dirty-flash check against the tablet's system apps
```

`extract-prebuilts.sh` reads the active slot's partitions and checks every image against crDroid's own
vbmeta. If the slot's boot carries a boot menu, or its init_boot is patched for KernelSU/Magisk, pass the
stock images: `BOOT=<stock boot.img> INIT_BOOT=<stock init_boot.img>`. The vendor images are not part of
this repository.

All paths default to `./work/` and can be overridden (`SRC`, `CCACHE`, `DIST`, `PREBUILTS`; see
[scripts/common.sh](scripts/common.sh)).

## Layout

```
device/lenovo/elden/     device tree (prebuilt vendor side)
docker/Dockerfile        build environment
scripts/                 sync, extract-prebuilts, apply, build-device, check-signatures
patches/                 vendor/gapps duplicate removal
overlays/y700-overlays/  runtime_resource_overlay sources (framework, Settings, SystemUI)
docs/                    flashing guide, findings, status
```

## Credits

crDroid (crdroidandroid), LineageOS, AOSP, MindTheGapps. LenovoParts and the pen sepolicy come from
[lolipuru/android_device_lenovo_elden](https://github.com/lolipuru/android_device_lenovo_elden) (Apache-2.0).
The overlay values and vendor-side images come from the crDroid 16 elden build.

**Base ROM source.** crDroid 16 v12.12 for elden (`v12.12-20261007`, built 2026-10-07, Android 16 `BP4A.251205.006`, test-key signed) is not built by this repo. It is a prebuilt elden OTA zip obtained from Telegram; this repo neither ships nor rebuilds it and only reads its
vendor-side images back from a tablet running it.

## License

Scripts, device tree, patches and overlay sources: Apache-2.0 (see [LICENSE](LICENSE)). Google apps and the
vendor images are not part of this repository and are subject to their owners' terms.
