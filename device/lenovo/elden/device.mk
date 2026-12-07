#
# SPDX-License-Identifier: Apache-2.0
#
# Only the system side (system, system_ext, product) is built. vendor, odm,
# vendor_dlkm, system_dlkm, boot, init_boot, vendor_boot, dtbo come prebuilt
# from crDroid 16 v12.12 (see BoardConfig.mk and scripts/extract-prebuilts.sh).

# Virtual A/B with compression, as on the stock vendor (ro.virtual_ab.*).
$(call inherit-product, $(SRC_TARGET_DIR)/product/virtual_ab_ota/vabc_features.mk)
PRODUCT_VIRTUAL_AB_COMPRESSION_METHOD := lz4

$(call inherit-product, $(SRC_TARGET_DIR)/product/emulated_storage.mk)

# The vendor sets only heapgrowthlimit; without heapsize system_server is
# capped at 16 MB and OOM-loops (found on the GSI).
$(call inherit-product, frameworks/native/build/phone-xhdpi-8192-dalvik-heap.mk)

$(call inherit-product, $(SRC_TARGET_DIR)/product/window_extensions.mk)

# Kernel of the prebuilt boot.img (unpacked by scripts/apply.sh), for the target files.
PRODUCT_COPY_FILES += device/lenovo/elden-prebuilt/kernel:kernel
PRODUCT_COPY_FILES += device/lenovo/elden/init/init.elden-fixes.rc:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/init/init.elden-fixes.rc

# vendor_boot is prebuilt; without this, header v4 makes the build expect it from source.
PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false

# Must match the prebuilt vendor.
PRODUCT_SHIPPING_API_LEVEL := 35
BOARD_SHIPPING_API_LEVEL := 202404
PRODUCT_USE_DYNAMIC_PARTITIONS := true

PRODUCT_AAPT_CONFIG := normal
PRODUCT_AAPT_PREF_CONFIG := xxhdpi

# A/B. No system postinstall: with one, Lineage's update_engine mounts the new ext4 system R/W
# (backuptool) when the running system was ever remounted, which the VABC snapshot rejects
# (kPostInstallMountError). Cost: no OTA dexopt, apps are compiled on first boot.
PRODUCT_PACKAGES += \
    update_engine \
    update_engine_sideload \
    update_verifier

PRODUCT_PACKAGES_DEBUG += \
    update_engine_client

# Overlays (values from crDroid 16's Elden*Overlay) and stylus settings
PRODUCT_PACKAGES += \
    Y700FrameworkOverlay \
    Y700SettingsOverlay \
    Y700SystemUIOverlay \
    LenovoParts

# Blobs from crDroid 16's system side: ZUI camera, Dolby, keyboard folio, panel config
ifneq ($(wildcard device/lenovo/elden-prebuilt/extras/ZuiCamera.apk),)
$(call inherit-product, device/lenovo/elden/prebuilt/extras.mk)
endif

# MindTheGapps (vendor/gapps), built in like crDroid 16 + its GApps zip.
ifeq ($(WITH_GAPPS),true)
$(call inherit-product, vendor/gapps/arm64/arm64-vendor.mk)
endif
