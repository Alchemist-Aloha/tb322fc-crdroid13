# Included from device.mk when scripts/extract-prebuilts.sh has fetched the extras.
EXTRAS := device/lenovo/elden-prebuilt/extras

PRODUCT_PACKAGES += \
    ZuiCamera \
    ZuiCameraAssistant \
    ZuiCameraQR \
    daxService \
    folio-daemon

PRODUCT_COPY_FILES += \
    $(EXTRAS)/default-permissions-com.zui.camera.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/default-permissions/default-permissions-com.zui.camera.xml \
    $(EXTRAS)/privapp-permissions-com.zui.camera.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-com.zui.camera.xml \
    $(EXTRAS)/privapp-permissions-com.zui.camera.assistant.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-com.zui.camera.assistant.xml \
    $(EXTRAS)/privapp-permissions-com.dolby.daxservice.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/privapp-permissions-com.dolby.daxservice.xml \
    $(EXTRAS)/display_id_4630946261688083603.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/display_id_4630946261688083603.xml
