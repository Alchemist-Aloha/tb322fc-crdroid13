# Status

Tested as DSU (GSI build, see the `dsu` branch) on a Lenovo Legion Y700 Gen 4 (TB322FC, 12 GB) running crDroid 16 v12.12 (vendor, odm,
kernel 6.6), GSI build with overlays and MindTheGapps. Checked over adb unless noted.

| Area | Result |
| --- | --- |
| Boot | `sys.boot_completed` in under a minute, no system_server crashes |
| Display | 1904x3040, 165 Hz peak, VRR down to 30 Hz idle; auto-brightness on |
| Navigation | Gesture navigation incl. back gesture (taskbar created) |
| Touch / pen | NT36536 touchscreen and pen input devices present; touch works (used for setup) |
| Wi-Fi | Connects, 802.11ax |
| Bluetooth | Turns on, gets an address (pairing not tested) |
| Cameras | Back and front exposed through the QTI camera HAL (capture not tested) |
| Audio | Speaker, headset jack, 6 mic inputs listed (playback not checked by ear) |
| Sensors | 42 sensors incl. accel/gyro/mag, light, proximity, hall |
| GPU | Adreno 830, GLES 3.2, Vulkan 1.4 |
| Codecs | 44 QTI Codec2 codecs (AV1, HEVC, AVC hardware) |
| Vibrator | HAL with compose and amplitude control |
| Thermal / battery | Thermal HAL readings, charging and level reported |
| Storage | SD card mounted |
| Lid / double-tap wake | Enabled via overlay (`config_lidControlsSleep`, DT2W) |
| Play Store / Play services | Installed, setup wizard completes |
| Fingerprint | Not supported (also absent on crDroid 16 for this device) |
| Lineage hardware features | `LineageHardwareService` absent |

Not tested yet: sound output, camera capture, suspend and deep sleep, keyboard dock, DisplayPort out, lock
screen across reboots, flashing to `system` instead of DSU.

Known noise: three QTI vendor services restart every ~10 s (seccomp SIGSYS), see
[FINDINGS.md](FINDINGS.md#open-issues).
