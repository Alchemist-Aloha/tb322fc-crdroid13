# crDroid 13 GSI for the Lenovo Legion Y700 Gen 4 (TB322FC, "elden")

Scripts, patches and notes to build **crDroid 13 (v13.2, Android 17)** as an arm64 GSI that runs on the
Lenovo Legion Y700 Gen 4 on top of an existing **crDroid 16** install (its vendor, odm and kernel), and to
test it with **Dynamic System Updates (DSU)** without flashing anything.

The generic `lineage_gsi_arm64` target does not boot usable on this tablet by itself. This repo adds what
the GSI loses compared with the device build:

| Change | Why |
| --- | --- |
| Dalvik heap profile (`phone-xhdpi-8192`) | The elden vendor only sets `heapgrowthlimit`; without `heapsize` ART caps system_server at 16 MB and it crash-loops behind the boot animation. |
| Elden overlays (framework, Settings, SystemUI) | Recreated value for value from crDroid 16's `/product/overlay`. Without them: no navigation bar → no taskbar → **no back gesture**, refresh capped at **60 Hz**, no auto-brightness, no lid sleep / double-tap-to-wake. |
| MindTheGapps (optional) | Built in. Prebuilt GApps zips cannot be flashed into a GSI/DSU image. Three files crDroid already ships are dropped from the GApps tree to avoid build conflicts. |
| Debug adb (optional, never released) | adb from first boot with a pre-trusted key, to read logs while the boot animation is stuck. |

Details and the reasoning behind each change: [docs/FINDINGS.md](docs/FINDINGS.md).
What works on the tablet: [docs/STATUS.md](docs/STATUS.md).
How to install as DSU: [docs/INSTALL.md](docs/INSTALL.md).

## Status

Boots and runs as DSU on crDroid 16 (v12.12) vendor: display at 165 Hz with VRR down to 30 Hz, touch and pen,
Wi-Fi, Bluetooth, both cameras detected, sensors, audio devices, hardware codecs, Play Store / Play services.
Fingerprint is not supported (crDroid 16 has no fingerprint support on this device either).
See [docs/STATUS.md](docs/STATUS.md) for what is verified and what is not.

**Experimental.** It has only been tested as DSU, not flashed to `system`.

## Build

Requirements: Linux x86-64, Docker, `repo`, `git-lfs`, ~250 GB free disk (135 GB shallow source, ~100 GB
`out/`, up to 50 GB ccache), 32+ GB RAM recommended. The build runs in an Ubuntu 24.04 container
([docker/Dockerfile](docker/Dockerfile)); it assumes your host uid is 1000.

```sh
./scripts/sync.sh                     # shallow repo sync of crDroid 17.0 + MindTheGapps cinnamonbun
./scripts/apply.sh                    # copy overlays, apply patches (idempotent)
GAPPS=true ./scripts/build.sh         # or GAPPS=false for vanilla
./scripts/package.sh                  # work/dist/<name>/<name>.img.gz + vbmeta.img + SHA256SUMS
```

All paths default to `./work/` and can be overridden (`SRC`, `CCACHE`, `DIST`; see
[scripts/common.sh](scripts/common.sh)). A first build takes ~1 h 45 min on 32 threads; rebuilds with
ccache take ~5 min.

Debug build for bring-up (adb at boot, no auth prompt, your key pre-trusted):

```sh
DEBUG_ADB_KEY=~/.android/adbkey.pub ./scripts/build.sh
```

Do not publish debug builds.

## Layout

```
docker/Dockerfile        build environment
scripts/                 sync, apply, build, package, dsu-install
patches/                 vendor/lineage product makefile, vendor/gapps duplicate removal
overlays/y700-overlays/  runtime_resource_overlay sources (framework, Settings, SystemUI)
docs/                    findings, status, install guide
```

## Credits

crDroid (crdroidandroid), LineageOS, AOSP, MindTheGapps. The overlay values come from the crDroid 16 elden
device build's product overlays.

## License

Scripts, patches and overlay sources: Apache-2.0 (see [LICENSE](LICENSE)). Google apps are not part of
this repository and are subject to Google's terms.
