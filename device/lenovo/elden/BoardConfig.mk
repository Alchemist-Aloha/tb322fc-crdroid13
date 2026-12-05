#
# SPDX-License-Identifier: Apache-2.0
#
# Partition layout and AVB follow crDroid 16 v12.12 on elden, so the OTA can be
# flashed over it (TWRP or recovery) like crDroid's own OTA.

DEVICE_PATH := device/lenovo/elden
PREBUILT_PATH := device/lenovo/elden-prebuilt

BUILD_BROKEN_DUP_RULES := true

# Architecture (Oryon V2; "oryon" is not a Soong CPU variant on 17.0)
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-2a-dotprod
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_VARIANT := cortex-a76

TARGET_BOOTLOADER_BOARD_NAME := sun
TARGET_BOARD_PLATFORM := sun
TARGET_NO_BOOTLOADER := true
TARGET_NO_KERNEL_OVERRIDE := true
TARGET_SCREEN_DENSITY := 440
TARGET_OTA_ASSERT_DEVICE := elden,elden_prc,TB322FC
TARGET_BOARD_INFO_FILE := $(DEVICE_PATH)/board-info.txt

# A/B
AB_OTA_UPDATER := true
AB_OTA_PARTITIONS += \
    boot \
    init_boot \
    vendor_boot \
    dtbo \
    vbmeta \
    vbmeta_system \
    odm \
    product \
    system \
    system_dlkm \
    system_ext \
    vendor \
    vendor_dlkm
# recovery is added to the target files by scripts/build-device.sh (no prebuilt
# recovery support in the build system).

# Prebuilt vendor side (crDroid 16 v12.12 = stock ZUXOS 1.5.10.259)
BOARD_PREBUILT_BOOTIMAGE := $(PREBUILT_PATH)/boot.img
BOARD_PREBUILT_INIT_BOOT_IMAGE := $(PREBUILT_PATH)/init_boot.img
BOARD_PREBUILT_VENDOR_BOOTIMAGE := $(PREBUILT_PATH)/vendor_boot.img
BOARD_PREBUILT_DTBOIMAGE := $(PREBUILT_PATH)/dtbo.img
BOARD_PREBUILT_VENDORIMAGE := $(PREBUILT_PATH)/vendor.img
BOARD_PREBUILT_ODMIMAGE := $(PREBUILT_PATH)/odm.img
BOARD_PREBUILT_VENDOR_DLKMIMAGE := $(PREBUILT_PATH)/vendor_dlkm.img
BOARD_PREBUILT_SYSTEM_DLKMIMAGE := $(PREBUILT_PATH)/system_dlkm.img
BOARD_BOOT_HEADER_VERSION := 4
BOARD_INIT_BOOT_HEADER_VERSION := 4
BOARD_USES_GENERIC_KERNEL_IMAGE := true
BOARD_KERNEL_SEPARATED_DTBO := true

# Partitions
BOARD_FLASH_BLOCK_SIZE := 262144
BOARD_BOOTIMAGE_PARTITION_SIZE := 100663296
BOARD_DTBOIMG_PARTITION_SIZE := 33554432
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 104857600
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 100663296

BOARD_USES_METADATA_PARTITION := true
BOARD_SUPER_PARTITION_SIZE := 11811160064
BOARD_SUPER_PARTITION_GROUPS := qti_dynamic_partitions
BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST := odm product system system_dlkm system_ext vendor vendor_dlkm
BOARD_QTI_DYNAMIC_PARTITIONS_SIZE := 11806965760

BOARD_PARTITION_LIST := $(call to-upper, $(BOARD_QTI_DYNAMIC_PARTITIONS_PARTITION_LIST))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval BOARD_$(p)IMAGE_FILE_SYSTEM_TYPE := ext4))
$(foreach p, $(BOARD_PARTITION_LIST), $(eval TARGET_COPY_OUT_$(p) := $(call to-lower, $(p))))
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# Mount point for the vendor fstab's lenovocust partition
BOARD_ROOT_EXTRA_FOLDERS := lenovocust

# Properties
TARGET_SYSTEM_PROP += $(DEVICE_PATH)/configs/properties/system.prop
TARGET_SYSTEM_EXT_PROP += $(DEVICE_PATH)/configs/properties/system_ext.prop
TARGET_PRODUCT_PROP += $(DEVICE_PATH)/configs/properties/product.prop

# Sepolicy (stylus settings in LenovoParts)
SYSTEM_EXT_PRIVATE_SEPOLICY_DIRS += $(DEVICE_PATH)/sepolicy/private

# Verified boot: same layout and AOSP test keys as crDroid 16's vbmeta
# (boot, recovery, vbmeta_system chained; flags 3 = verification disabled).
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3

BOARD_AVB_BOOT_ALGORITHM := SHA256_RSA4096
BOARD_AVB_BOOT_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_BOOT_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_BOOT_ROLLBACK_INDEX_LOCATION := 3

BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1

BOARD_AVB_VBMETA_SYSTEM := system system_ext product
BOARD_AVB_VBMETA_SYSTEM_ALGORITHM := SHA256_RSA4096
BOARD_AVB_VBMETA_SYSTEM_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX := $(PLATFORM_SECURITY_PATCH_TIMESTAMP)
BOARD_AVB_VBMETA_SYSTEM_ROLLBACK_INDEX_LOCATION := 2

# VINTF: framework matrix entries for the stock vendor's QTI/Lenovo HALs
DEVICE_FRAMEWORK_COMPATIBILITY_MATRIX_FILE := \
    $(DEVICE_PATH)/configs/vintf/compatibility_matrix.device.xml \
    $(DEVICE_PATH)/configs/vintf/compatibility_matrix.lenovo.xml \
    hardware/qcom-caf/common/vendor_framework_compatibility_matrix.xml

# recovery: prebuilt, added by scripts/build-device.sh
TARGET_NO_RECOVERY := true
