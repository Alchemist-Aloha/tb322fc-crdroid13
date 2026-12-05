#
# Lenovo Legion Y700 Gen 4 (TB322FC, "elden") - crDroid 13 system on the
# stock Lenovo vendor side that crDroid 16 (v12.12) ships.
#
# SPDX-License-Identifier: Apache-2.0
#

$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit_only.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/full_base.mk)
$(call inherit-product, vendor/lineage/config/common_full_tablet_wifionly.mk)
$(call inherit-product, device/lenovo/elden/device.mk)

PRODUCT_DEVICE := elden
PRODUCT_NAME := lineage_elden
PRODUCT_BRAND := Lenovo
PRODUCT_MODEL := TB322FC
PRODUCT_MANUFACTURER := LENOVO

# Same identity as crDroid 16 v12.12 (stock ZUXOS 1.5.10.259 vendor).
PRODUCT_BUILD_PROP_OVERRIDES += \
    BuildDesc="TB322FC_PRC-user 16 BQ2A.250610.001-BP2A.250605.031.A3 ZUXOS_1.5.10.259_260611_PRC release-keys" \
    BuildFingerprint=Lenovo/TB322FC_PRC/TB322FC:16/BQ2A.250610.001-BP2A.250605.031.A3/ZUXOS_1.5.10.259_260611_PRC:user/release-keys

PRODUCT_GMS_CLIENTID_BASE := android-lenovo
