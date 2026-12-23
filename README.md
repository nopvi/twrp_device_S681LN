# OrangeFox Recovery for itel S23+ (S681LN)

Device tree for OrangeFox Recovery R12.0 (`fox_14.1`, Android 14 base)
for the itel S23+ (`S681LN`, Unisoc `ums9230`).

Recovery is built into `vendor_boot` (boot header v4), using the generic
kernel in `boot` and the prebuilt DTB in `prebuilt/dtb.img`.

## Building

```bash
git clone https://gitlab.com/OrangeFox/sync.git -b master
bash ./orangefox_sync.sh --branch 14.1 --path ~/fox_14.1

mkdir -p ~/fox_14.1/device/itel
git clone https://github.com/nopvi/twrp_device_S681LN.git \
    ~/fox_14.1/device/itel/S681LN

cd ~/fox_14.1
source build/envsetup.sh
export ALLOW_MISSING_DEPENDENCIES=true
export FOX_BUILD_DEVICE=S681LN

lunch twrp_S681LN-eng        # or twrp_S681LN-userdebug / twrp_S681LN-user
mka vendorbootimage
```

The OrangeFox image and installer zip are written to
`out/target/product/S681LN/` (and `vendor_boot.img` is the built
`vendor_boot` image).

## Configuration

- OrangeFox settings live in `fox_S681LN.mk` and are inherited from
  `device.mk`.
- `FOX_VENDOR_BOOT_RECOVERY := 1` is set in `BoardConfig.mk`.
- `TW_INCLUDE_FBE_METADATA_DECRYPT := true` is enabled, along with
  `OF_WIPE_METADATA_AFTER_DATAFORMAT := 1`.
- `/data` uses FBE with metadata encryption on f2fs; formatting is
  configured for f2fs with fs compression and casefolding enabled.
- `OF_DYNAMIC_FULL_SIZE := 6710886400` matches the `super` partition size.
- `OF_MAINTAINER := nopvi`; `FOX_BUILD_TYPE` defaults to `Unofficial`.

Existing TWRP device fixes are preserved:

- DRM `drmModeSetCrtc` fallback (`recovery/graphics_drm.cpp`)
- FBE/metadata decryption, keymint and gatekeeper TEE sequencing
- GSI logical partition layout and first-stage fstab
- SPL slot symlinks and recovery root files
- Keymint/gatekeeper/keystore2 relink libraries
- Platform version and security patch overrides
- Hardware boot control HIDL services and fastbootd
