# Findings

Notes from bringing up the crDroid 13 (Android 17) GSI on the Lenovo Legion Y700 Gen 4 (SM8750, "elden")
over a crDroid 16 (Android 16) vendor, booted as DSU. Ordered roughly as the problems were hit.

## Which branch is "crDroid 13"

crDroid branches are named after the Android version: `17.0` is crDroid 13.x (`CR_VERSION := 13.2` in
`vendor/crdroid/config/version.mk`), based on AOSP `android-17.0.0_r1`, release config `cp2a`. The GSI
product is `lineage_gsi_arm64` (`lunch lineage_gsi_arm64-cp2a-userdebug`).

## Shallow sync

`repo init --depth=1 --git-lfs --no-clone-bundle -g default,-darwin,-mips,-notdefault` gives a 135 GB tree.
`repo sync -j16` got `RESOURCE_EXHAUSTED` from android.googlesource.com; `-j6` with `--retry-fetches=5`
and a retry loop finished. `git-lfs` is required (crDroid and MindTheGapps use LFS).

## DSU on an unlocked device whose Android claims "locked"

crDroid spoofs `ro.boot.verifiedbootstate=green`, `ro.boot.vbmeta.device_state=locked` and
`ro.boot.flash.locked=1` for apps. First-stage init reads the real values from bootconfig
(`androidboot.verifiedbootstate = "orange"`), so a DSU image signed with the AOSP test key is accepted
even though there is no `/avb/*.avbpubkey` in the ramdisk. Check with `cat /proc/bootconfig` as root.

## Installing DSU

- `gsi_tool install --gsi-size <bytes> --userdata-size <bytes>` reading the raw image from stdin works as root
  (KernelSU). It **reboots into the GSI on its own** when the write finishes. Run it detached (`nohup … &`):
  a foreground install over `adb shell` gets killed if adb drops.
- The install is one-shot: the next reboot returns to the host system. Re-arm with `gsi_tool enable -s`,
  remove with `gsi_tool wipe`.
- If the boot chain has a boot menu (this tablet is often run with a kShimC dual-boot menu), a menu entry that
  boots something else consumes the one-shot DSU boot. Pick Android.
- Without root, the framework path should work: push the `.gz` to shared storage and start
  `com.android.dynsystem/.VerificationActivity` with `android.os.image.action.START_INSTALL` (untested here).

## Boot animation forever: system_server OOM loop

The first GSI booted to an endless boot animation. Logs showed system_server dying every ~5 s with
`OutOfMemoryError … target footprint 16777216` (16 MB) in random threads.

The elden vendor only sets `dalvik.vm.heapgrowthlimit=256m`. crDroid 16 gets `heapsize=512m`,
`heapstartsize=16m`, `heaptargetutilization=0.5`, `heapminfree=8m`, `heapmaxfree=32m` from its own system
side, which a GSI replaces. Fix: inherit `frameworks/native/build/phone-xhdpi-8192-dalvik-heap.mk`
(identical values; `?=` lets a vendor value win).

## Getting logs out of a stuck first boot

Fresh DSU userdata has no adb keys, the confirmation dialog can't appear before the UI, and:

- crDroid's `build/soong/scripts/gen_build_prop.py` writes userdebug builds as `ro.build.type=user` and
  `ro.debuggable=0`, so `WITH_ADB_INSECURE=true` alone does not start adbd at boot.
- adbd skips authentication only if `ro.boot.verifiedbootstate == orange`, and crDroid spoofs it to green.

What works: `persist.sys.usb.config=adb` plus `PRODUCT_ADB_KEYS` (installed as
`/product/etc/security/adb_keys`, read by adbd's `adbd_auth` directly, so it works even while system_server
is crash-looping). This is the `WITH_ADB_INSECURE` + `DEBUG_ADB_KEY` block in the patch. Shell-level adb only:
no root, `dmesg` is denied.

## Missing device overlays

A GSI carries its own `/product`, so the device's product overlays are gone. On crDroid 16 they are
`/product/overlay/EldenFrameworkOverlay.apk`, `EldenSettingsOverlay.apk`, `EldenSystemUIOverlay.apk`
(there is no `/vendor/overlay` on this device). Their values:

| Target | Resource | Value |
| --- | --- | --- |
| android | `config_showNavigationBar` | true |
| android | `config_defaultRefreshRate` / `config_defaultPeakRefreshRate` | 0 / 165 |
| android | `config_automatic_brightness_available` + `config_autoBrightnessLevels`, `…LcdBacklightValues`, `…DisplayValuesNits` | true + 25/26/26-entry tables |
| android | `config_lidControlsSleep`, `config_supportDoubleTapWake`, `config_enableHapticTextHandle` | true |
| android | `config_screenBrightnessSettingMinimum` | 1 |
| Settings | `config_show_smooth_display`, `config_vibration_supported_intensity_levels` | true, 3 |
| SystemUI | `status_bar_padding_start` / `_end` | 16dp / 8dp |

Symptoms without them:

- **No back gesture.** With `config_showNavigationBar=false`, SystemUI sets
  `SYSUI_STATE_NAVIGATION_BAR_DISABLED`; Launcher3 logs `No taskbar due to SYSUI_STATE_NAVIGATION_BAR_DISABLED`
  and never creates the taskbar, and on a large screen the taskbar is what attaches `EdgeBackGestureHandler`.
  Home swipe still works (separate path). Runtime workaround: Lineage `force_show_navbar=1`
  (`content insert --uri content://lineagesettings/system --bind name:s:force_show_navbar --bind value:s:1`)
  plus a SystemUI restart; SystemUI caches the answer from its startup.
- **60 Hz.** `DisplayModeDirector` adds a `PRIORITY_DEFAULT_REFRESH_RATE` vote with max
  `config_defaultRefreshRate` (AOSP default 60). Votes intersect, so `peak_refresh_rate=165` in settings does
  not help.
- **No auto-brightness** (`mAutoBrightnessEnabled=false` while the toggle is on).

A runtime overlay installed with `adb install` (signed with the build's platform key) is accepted and the
framework resolves the new values, but **DisplayManager reads them before installed overlays are applied**, so
it does not fix the refresh rate even after a reboot. The overlays have to be static RROs in the image; this
repo recreates them as `runtime_resource_overlay` modules in `/product/overlay`.

## Setup wizard loop

On the last setup screen, a swipe-up (gesture navigation) is "go home"; setup is not complete yet, so home is
the wizard again and it restarts at Welcome. Tap the final button. If setup was skipped from adb
(`device_provisioned=1`, `user_setup_complete=1`, `pm disable-user` the wizard), also `am force-stop` the
wizard: it keeps a status-bar disable mask (`0x3a50000`: no pull-down, home, recents, clock) until its process
dies.

## MindTheGapps in the build

`$(call inherit-product, vendor/gapps/arm64/arm64-vendor.mk)` with MindTheGapps `cinnamonbun`. crDroid already
ships three of its files:

- `libjni_latinimegoogle` (crDroid's LatinIME `cc_prebuilt_library_shared`) → packaging conflict at
  `product/lib{,64}/libjni_latinimegoogle.so`
- `etc/sysconfig/google.xml` and `etc/security/fsverity/gms_fsverity_cert.der` (`vendor/addons` copy files)
  → `overriding commands for target …`

Removing them from `PRODUCT_PACKAGES` is not enough: Soong writes install rules for every module in an exported
namespace. The patch removes the three module definitions from `vendor/gapps`.

A prebuilt GApps zip cannot be added later to a DSU or GSI image: the image is read-only with dm-verity, DSU
has no recovery path, and a GSI's `/product` lives inside the system image, not on the device's `product`
partition.

## Signing keys

The crDroid 16 build on the tablet and this GSI are both signed with the AOSP test platform key
(`framework-res.apk` certificate SHA-256 `c8a2e9bc…1192ab8`). Relevant if the GSI is ever flashed over crDroid 16
with data kept.

## Open issues

- `vendor.qsap.qapeservice`, `vendor.qesdk-securitymgr`, `syshealthmon-service` die with SIGSYS every ~10 s:
  their vendor seccomp policies block `lseek` from the Android 17 libraries. Each death makes init run
  `flags_health_check UPDATABLE_CRASHING`. Needs a vendor-side policy change.
- `LineageHardwareService` is not available (no Lineage device HAL on the vendor side).
- Setting a lock credential logs weaver (`SPSS linkup failed`) and keymaster (`-28`) errors; the
  synthetic password falls back to non-weaver protection.

## Flashable device build (prebuilt vendor side)

crDroid 16 v12.12 for elden ships **stock Lenovo ZUXOS 1.5.10.259** vendor, odm, vendor_dlkm, system_dlkm,
vendor_boot, dtbo and kernel: every one of them carries the stock fingerprint in its AVB properties. Only
system, system_ext and product are crDroid's. The device build here does the same: `device/lenovo/elden` builds
the system side and takes the rest as `BOARD_PREBUILT_*` images, so the OTA has the same partition list and
vbmeta layout as crDroid's (AOSP test key, flags 3; boot, recovery, vbmeta_system chained at 3/1/2).

Build-system gaps for an all-prebuilt vendor side on 17.0:

| Problem | Fix |
| --- | --- |
| `PRODUCT_SHIPPING_VENDOR_API_LEVEL` is rejected (`ro.vendor.api_level` must not be set manually) | Drop it; `BOARD_SHIPPING_API_LEVEL` + `PRODUCT_SHIPPING_API_LEVEL` |
| Target files want `$OUT/kernel` even with a prebuilt boot.img | Copy the kernel unpacked from the prebuilt boot.img (`apply.sh`) |
| Header v4 makes the build expect vendor_boot from source; the prebuilt is never copied | `PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false` (boot/init_boot have this exception built in) |
| `add_img_to_target_files`: `KeyError: 'vendor'` reading build props of a partition that exists only as an image | `patches/build_make-prebuilt-partition-props.patch` (treat as no props) |
| `ota_from_target_files` on the zip: `couldn't resolve ro.product.device` (the partition map only works on a directory) | `--extracted_input_target_files <dir>` |
| No `BOARD_PREBUILT_RECOVERYIMAGE` | `TARGET_NO_RECOVERY`, then add crDroid's recovery to the target files, drop `no_recovery`, regenerate vbmeta with `add_img_to_target_files -a` (`build-device.sh`) |
| Presigned prebuilt APKs with targetSdk ≥ 30 | `preprocessed: true` (installed byte for byte, v2 signature kept) |

What crDroid 16 has on its system side that a plain build lacks (found by diffing file lists and comparing
APK certificates, `scripts/check-signatures.sh`):

- Face unlock (`co.aospa.sense`, Megvii libraries): in the crDroid source, `TARGET_FACE_UNLOCK_SUPPORTED := true`
  (must be set before `vendor/lineage/config/crdroid.mk` is inherited). The tablet has **no fingerprint sensor**
  (none in the device tree, no driver, no HAL), so face unlock is its only biometric.
- Contacts, Dialer, carrier config, cell broadcast: `full_base_telephony.mk` like crDroid 16.
- Lenovo ZUI camera (+ assistant, QR), Dolby `daxService` (the vendor has DAX3), `folio-daemon` (keyboard
  folio, `uinput-folio`), the panel's `displayconfig/display_id_*.xml`: blobs, extracted from the device.
  `folio_daemon` sepolicy reconstructed from crDroid 16's compiled `system_ext_sepolicy.cil`, which keeps the
  source file and line of each rule.
- `/lenovocust` in the root (`BOARD_ROOT_EXTRA_FOLDERS`): the vendor fstab mounts the lenovocust partition
  there; without the directory the mount fails.
- Device props (audio offload, `debug.sf.enable_vrr_config=1`, media profiles, blur, `large_screen_opt`):
  `configs/properties/`.
- Build fingerprint: the stock one repeats the build ID (110 characters, longer than `PROP_VALUE_MAX`); the
  91-character form without the repeat is used.

### Installing with update_engine: no system postinstall

The first two installs from the running crDroid 16 wrote and verified every partition, then failed with
`kPostInstallMountError`. Lineage's `PostinstallRunnerAction` runs backuptool (addon.d) when the *source*
system's ext4 superblock shows a non-zero mount count, i.e. it was ever remounted R/W (root tools do this). It
then mounts the *target* system R/W. On Virtual A/B with compression the target is a dm-user snapshot;
snapuserd rejects the superblock write (`Unexpected write request from dm-user`), its handler exits, and the
following read-only mount fails too (`no user-space daemon for dm-user/system_a`).

`RUN_POST_INSTALL=0` in the headers does not help: update_engine still test-mounts every partition that has a
postinstall path. The fix is to ship no system postinstall (`AB_OTA_POSTINSTALL_CONFIG` removed in
`device.mk`); the only loss is OTA dexopt (`otapreopt_script`), so apps are compiled on first boot. Installs
from recovery never run backuptool.

### Recovery behind a boot menu

The elden recovery image (crDroid's and TWRP) is a header v4 image without a kernel; the bootloader uses the
kernel from `boot`. If `boot` carries a boot menu, `adb reboot recovery` ends up in the menu, which boots
Android. Install with update_engine instead (see FLASHING.md), or put the stock `boot` back first.

Signature check against a crDroid 16 v12.12 + MindTheGapps install: 288 system apps keep their certificate,
4 change (MindTheGapps overlays, no data), 15 disappear (crDroid 16 extras not in 17.0 such as AppLocker,
QuickLook, extra fonts and clocks; the old Elden overlays, replaced by the Y700 ones).
