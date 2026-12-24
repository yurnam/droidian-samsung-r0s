# Installation

> ## WARNING
>
> * **Back up `efs`, `sec_efs` and `cpefs` (and modem NV data) before you start.**
>   These partitions contain the IMEI and radio calibration. Keep the backups
>   offline.
> * Never flash or modify bootloader (`BL`), `modem`, `efs`, `sec_efs`,
>   `cpefs`, `param` or `up_param`.
> * Unlocking the bootloader wipes the device and trips Knox.
> * Flashing is done by you, at your own risk.

## Prerequisites

* Galaxy S22 SM-S901B on stock firmware `S901BXXSAEXEC` (Android 14), bootloader unlocked.
* heimdall or Odin on the PC.
* Droidian rootfs for arm64 Halium 13 devices (e.g. the `droidian-rootfs`
  image for `halium_arm64`), written to the `userdata` partition.

## Steps

1. Back up EFS (download mode / rooted stock / custom recovery, whichever you use).
2. Flash the Droidian rootfs to `userdata`.
3. Flash `vendor_boot.img` to `VENDOR_BOOT` and `boot.img` to `BOOT`
   (the tested V7c setup was flashed with `heimdall flash --BOOT boot.img`).
   AVB verification must be disabled with a vbmeta image that has the
   verification/verity disabled flags, as usual for Halium ports.
4. Boot. The initramfs prepares the rootfs (masks Bluetooth, installs the WLAN
   modules) and starts Droidian.
5. Install the rootfs configuration from `overlay/` (see `overlay/README.md`)
   and reboot.

## Recovery

If the phone ends up in download (upload) mode, flash the stock `boot.img`
(and stock `vendor_boot.img`) from the same firmware version to get back to
stock or to retry.
