# Installing as DSU

DSU (Dynamic System Updates) boots the GSI from an image file in `/data/gsi`, with its own userdata. Nothing is
flashed: the next normal reboot returns to the installed system, and `gsi_tool wipe` removes the image.

## Requirements

- Lenovo Legion Y700 Gen 4 (TB322FC) with an **unlocked bootloader**, running **crDroid 16** (the GSI uses
  its vendor, odm and kernel).
- Root on crDroid 16 (`su`, e.g. KernelSU) for the scripted install below.
- ~4 GB for the pushed image plus the DSU system and userdata (default 8 GB) free in `/data`.
- adb on the PC.

## Install

1. Download `<name>.img.gz` and `SHA256SUMS` from the release, and check them: `sha256sum -c SHA256SUMS`.
2. Read the uncompressed size from `build-info.txt` (`system.img bytes`).
3. With crDroid 16 booted and USB debugging allowed:

   ```sh
   ./scripts/dsu-install.sh <name>.img.gz <system.img bytes> [userdata GiB]
   ```

   The script pushes the image, verifies it, removes any previous DSU and runs `gsi_tool install` detached.
   The tablet **reboots into crDroid 13 by itself** when the write is done (about a minute).
4. If your boot chain shows a menu, pick **Android**. Another entry uses up the one-shot DSU boot; re-arm with
   `adb shell su -c 'gsi_tool enable -s'` from crDroid 16.
5. First boot sets up a fresh userdata. Go through the setup wizard and **tap the final button** (a swipe-up
   on the last screen restarts the wizard).

## Coming back

- Reboot: returns to crDroid 16 (one-shot).
- Boot crDroid 13 again, keeping its data: from crDroid 16, `adb shell su -c 'gsi_tool enable -s'`, reboot.
- Remove it: `adb shell su -c 'gsi_tool wipe'`, and delete `/data/local/tmp/dsu-system.img.gz`.

## Without root (untested)

Push the image to shared storage and ask the DynamicSystem app to install it:

```sh
adb push <name>.img.gz /sdcard/Download/
adb shell am start-activity -n com.android.dynsystem/com.android.dynsystem.VerificationActivity \
  -a android.os.image.action.START_INSTALL \
  -d file:///storage/emulated/0/Download/<name>.img.gz \
  --el KEY_SYSTEM_SIZE <system.img bytes> --el KEY_USERDATA_SIZE 8589934592
```

The screen has to be unlocked (shared storage is not available before the first unlock).
