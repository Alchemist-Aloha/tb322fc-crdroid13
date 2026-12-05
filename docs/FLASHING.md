# Flashing over crDroid 16 (TWRP or recovery)

The device build (`lineage_elden`, `scripts/build-device.sh`) produces an A/B OTA zip in the same form as
crDroid's own elden OTA. It is meant to be flashed **over crDroid 16 v12.12 without wiping data**.

## What is in the zip

| Partition | Source |
| --- | --- |
| system, system_ext, product, vbmeta_system | crDroid 13.2 (Android 17), built from source by this repo |
| vendor, odm, vendor_dlkm, system_dlkm, vendor_boot, dtbo | crDroid 16 v12.12, unchanged (stock Lenovo ZUXOS 1.5.10.259) |
| boot (kernel 6.6), init_boot | crDroid 16 v12.12, unchanged |
| recovery | crDroid 16 v12.12 recovery, unchanged |
| vbmeta | rebuilt, same layout and AOSP test key as crDroid 16 (verification disabled, flags 3) |

So only the Android framework changes; kernel, firmware-facing vendor code and the recovery are byte-for-byte
the ones you are already running. Partitions are re-hashed with the same key (AVB footers), not modified.

Why this is dirty-flash compatible:

- Same signing keys as crDroid 16 (AOSP test keys: platform, shared, media, networkstack, testkey), so every
  system app keeps its data. Checked per package against a crDroid 16 install, see `scripts/check-signatures.sh`.
- Same product identity (`elden`, Lenovo TB322FC, stock .259 fingerprint) and partition layout.
- Android 16 → 17 is an upgrade; data is migrated on first boot as with any OTA.

## Before flashing

1. You are on **crDroid 16 v12.12** (`v12.12-20261007`; Settings → About). That build was distributed as a
   prebuilt elden OTA zip obtained from Telegram; this repo does not ship or rebuild it. Other versions: the
   vendor side would be replaced
   with v12.12's.
2. Use the **-gapps** zip if you have GApps (MindTheGapps) installed. Flashing the vanilla zip over a GApps
   install leaves Play Store/Play services as broken user apps. Do not flash a separate GApps zip on top of
   the -gapps build.
3. **Remove the screen lock** (PIN/pattern/password) before flashing, after taking the backup. Check with
   `adb shell dumpsys lock_settings`: `CredentialType` must be `NONE` (`Quality: 0` alone does not mean no lock). With a credential set, the Android 17
   lock screen has to unwrap it through the vendor's weaver/keymint; that combination is not tested yet. If
   it failed you could not unlock your data.
4. Back up `/data`. App data is often larger than the free space on the tablet, so a TWRP backup to
   internal storage may not fit. With root on crDroid 16 you can stream it to a PC instead:

   ```sh
   adb exec-out "su -c 'cd / && tar -cf - --exclude=data/gsi --exclude=data/dalvik-cache data'" > data-backup.tar
   ```

   (`data/gsi` only holds DSU images.) **Unlock the tablet first**: after a reboot, app data and internal
   storage stay encrypted until the first unlock, and tar then only gets unreadable encrypted names
   (`Required key not available`). Restoring such an archive needs root or a recovery shell and a
   `restorecon -R /data` afterwards; treat it as a last resort.

## Download

GitHub limits release files to 2 GiB, so the zip comes in parts (`.zip.001`, `.zip.002`). Join them and
check the result against `SHA256SUMS`:

```sh
cat crDroid-*-elden-gapps.zip.0* > crDroid-v13.2-20261205-elden-gapps.zip    # Windows: copy /b part1+part2 out.zip
sha256sum -c SHA256SUMS
```

7-Zip can also open the `.001` part directly and extract the joined zip.

## Flash

**crDroid recovery** (installed by crDroid 16 on its slot, nothing extra to flash):

1. `adb reboot recovery`
2. On the tablet: **Apply update → Apply from ADB**.
3. `adb sideload <zip>`. If recovery reports a signature verification failure, confirm to continue (the zip
   is signed with the AOSP test key).
4. When it finishes: **Reboot system now**.

**From the running crDroid 16 with root** (no recovery needed; what crDroid's Updater does). This is the
path used on the test tablet, where a boot menu on `boot` keeps recovery from starting:

```sh
adb push crDroid-v13.2-20261205-elden-gapps.zip /data/local/tmp/update.zip
adb shell su -c 'mv /data/local/tmp/update.zip /data/ota_package/ && chown system:cache /data/ota_package/update.zip && restorecon /data/ota_package/update.zip'
unzip -p crDroid-v13.2-20261205-elden-gapps.zip payload_properties.txt > props.txt
python3 -c 'import zipfile;i=zipfile.ZipFile("crDroid-v13.2-20261205-elden-gapps.zip").getinfo("payload.bin");print(i.header_offset+30+len(i.filename)+len(i.extra),i.file_size)'
# → OFFSET SIZE
adb shell su -c "update_engine_client --update --payload=file:///data/ota_package/update.zip --offset=OFFSET --size=SIZE --headers='$(cat props.txt)'"
adb logcat -s update_engine | grep -E 'overall progress|finished'
```

It is done when `PostinstallRunnerAction` finishes with `ErrorCode::kSuccess` (about 6 minutes); then
`adb reboot`. Delete `/data/ota_package/update.zip` afterwards.

**TWRP** ([TWRP for TB322FC](https://github.com/polygraphene/android_device_lenovo_TB322FC) (polygraphene)): **Install** → the zip → swipe, or `adb sideload <zip>` in TWRP's ADB sideload mode. TWRP has to be
*flashed* to a recovery partition on this tablet: the elden TWRP image is a boot header v4 recovery image
without a kernel, so `fastboot boot twrp.img` fails (`Failed to load/authenticate boot image: Bad Buffer
Size`). After such a failed `fastboot boot`, the bootloader can mark the current slot unbootable and stay in
fastboot; `fastboot set_active <current slot>` clears it.

The A/B OTA writes the **inactive** slot and makes it active. The slot you were on is untouched and stays
as a fallback: `fastboot set_active <a|b>` returns to crDroid 16 (same data, which Android 17 may already
have upgraded; going back is not guaranteed to work after the first boot of 13).

Reboot. The first boot takes longer (data upgrade, dexopt).

## After flashing

- **Root**: `init_boot` is crDroid's stock one, so KernelSU/Magisk patches are gone. Re-patch init_boot of
  the new slot as before.
- **Recovery**: the zip installs crDroid 16's recovery to the new slot. Flash TWRP again if you want it.
- The screen lock can be set again; report problems.

## From stock ZUXOS 1.5.10.259 (clean install, untested)

The vendor side in the zip *is* stock .259 (vendor, odm, dlkm, vendor_boot, dtbo, kernel), so a .259 tablet
should work, but only with data wiped. Not tested with this build; the same route installed LineageOS 23.2
over stock on the test tablet.

1. Unlock the bootloader. The zip is signed with AOSP test keys; Lenovo's recovery and system updater reject it.
2. Make sure **both slots have .259 firmware** (modem, xbl, tz, …). Neither this zip nor crDroid 16 contains
   firmware, and the install writes the *inactive* slot, which after a stock OTA may still hold older firmware.
3. Flash [TWRP for TB322FC](https://github.com/polygraphene/android_device_lenovo_TB322FC) (polygraphene) to `recovery_a` and `recovery_b` (it cannot be `fastboot boot`ed, see above), boot into it.
4. **Format Data** (type `yes`). Stock apps are Lenovo-signed, so stock data cannot be kept.
5. ADB sideload the zip (use the `-gapps` zip for Google apps), reboot.

Setting a screen lock on Android 17 with this vendor logs weaver/keymint errors and falls back to non-weaver
protection (see FINDINGS.md); it has not been tested across reboots.

## Not for

- Devices not on crDroid 16 v12.12 (no other vendor tested).
- Multi-boot setups that keep something else on the inactive slot: the OTA overwrites every A/B partition
  of that slot, including boot and the dynamic partitions (system, vendor, …) of that slot. If your boot
  partition carries a boot menu that wraps crDroid 16's kernel, flash that menu image to the new slot's boot
  after the OTA: the kernel inside the zip is the same one, so the menu's Android entry boots crDroid 13.

## Tested

Flashed on a TB322FC (12 GB) from crDroid 16 v12.12 + MindTheGapps + KernelSU, data kept: booted crDroid 13.2
on the other slot, user apps, Play services, Wi-Fi and the 165 Hz modes came across. A kShimC boot menu was
then flashed to the new slot's `boot` and the KernelSU-patched `init_boot` restored; root works.
