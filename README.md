# Droidian for the Samsung Galaxy S22 (SM-S901B, r0s)

Community port of [Droidian](https://droidian.org/) (Halium 13, Debian-based
GNU/Linux with Phosh) to the **Samsung Galaxy S22, EU/international Exynos
variant (SM-S901B / SM-S901B/DS, codename `r0s`, Exynos 2200 / s5e9925)**.

This repository contains the device adaptation: initramfs overlay, helper
libraries, build scripts and documentation of the hardware fixes.

* Kernel source: <https://github.com/yurnam/android-kernel-sm901b>, branch
  [`halium-13`](https://github.com/yurnam/android-kernel-sm901b/tree/halium-13)
* This repository: <https://github.com/yurnam/droidian-samsung-r0s>

> **Status: work in progress.** The port boots into a usable Phosh desktop with
> WLAN, mobile data, GPS and media audio, but several parts are incomplete
> (see the hardware matrix and [Known issues](#known-issues)).

## Device

| | |
|---|---|
| Model | Samsung Galaxy S22 (SM-S901B / SM-S901B/DS) |
| Codename | r0s |
| SoC | Samsung Exynos 2200 (s5e9925) |
| GPU | Samsung Xclipse 920 (AMD RDNA2) |
| Display | 6.1" Dynamic AMOLED 2X, 1080x2340 |
| WLAN / BT | Qualcomm QCA6490 (`wlan.ko`) |
| Kernel | Samsung 5.10.198 (Android 12 GKI based) |
| Boot images | `boot` header v4, `vendor_boot` header v4 (platform + dlkm ramdisks), A-only |
| Tested stock base | One UI 6.1 / Android 14, `UP1A.231005.007.S901BXXSAEXEC` |

The bootloader must be unlocked. Other S22 variants (SM-S901E Snapdragon,
SM-S901U/U1/W, SM-S901N) are **not** supported.

## Hardware status

| Component | Status | Notes |
|---|---|---|
| Boot / Droidian rootfs | Working | V7c boot image, Halium 13 container starts |
| Display / Phosh | Working | software rendering (`WLR_BACKENDS=drm`, pixman) |
| GPU acceleration (Xclipse 920) | Partial | hwcomposer/ANGLE path starts with the helper shims, but is not yet stable (freezes, Firefox crash on YouTube); see [docs/gpu.md](docs/gpu.md) |
| Touchscreen | Working | |
| WLAN | Working | client mode; monitor mode receives but injection does not work |
| Bluetooth | Not working | disabled (masked) because opening a Bluetooth socket triggered a kernel BUG; kernel workaround is in `halium-13`, Bluetooth itself is not yet re-enabled/tested |
| Mobile data | Working | needs `radioInterface` <= 1.4 in `/etc/ofono/binder.conf`, see [docs/modem.md](docs/modem.md) |
| Calls | Partial | calls connect, but in-call audio is not fully working |
| Audio | Partial | speaker, media playback, ringtone and microphone recording work; earpiece/microphone in calls do not (call switches to "wired headset" routing); see [docs/audio.md](docs/audio.md) |
| GPS / GNSS | Working | needs `service.bootanim.exit=1`, see [docs/gnss.md](docs/gnss.md) |
| USB networking (RNDIS) | Working | used for SSH and file transfer |
| Charging / battery | Working | |
| Fingerprint | Not tested | |
| Cameras | Not working | not ported |
| Suspend / deep sleep | Not tested | CPU idle workaround `cpuidle.off=1` |
| Shutdown / reboot | Partial | shutdown can hang / reset into download (upload) mode |

## Repository layout

```
adaptation/          deviceinfo and debian/kernel-info.mk for the Halium/Droidian build tools
initramfs/overlay/   files added to the Droidian halium-generic initramfs (V7c)
initramfs/wlan-overlay-meta/  module metadata for the WLAN/vendor modules carried in the initramfs
patches/initramfs/   patches against the Droidian halium-generic initramfs
helpers/nosecctx/    LD_PRELOAD shim for Samsung's vndservicemanager
helpers/hybris-environ/  LD_PRELOAD shim for phoc / libhybris (GPU path)
overlay/             rootfs configuration of the port (see overlay/README.md)
scripts/             build helpers (kernel, boot images, helper libraries, libhybris linker patch)
docs/                technical notes per subsystem, installation guide
```

## Architecture and key fixes

* **Kernel (`halium-13`)**: Samsung EMS scheduler bounds checks for systemd
  cgroup layouts, USB configfs use-after-free when the initramfs gadget is torn
  down, Bluetooth `BUG_ON(!sock->sk)` workaround, plus config fragments that
  disable Samsung hypervisor/security features incompatible with Halium.
* **Initramfs (V7c)**: preloads the vendor kernel modules from `vendor_boot`,
  creates block device nodes and by-partlabel links, tears down the initramfs
  debug USB gadget without removing it (configfs crash), masks Bluetooth, and
  installs the WLAN/vendor modules built from the Halium kernel into the rootfs.
* **vndservicemanager**: with SELinux disabled, Samsung's `vndservicemanager`
  fails every transaction because of `FLAT_BINDER_FLAG_TXN_SECURITY_CTX`.
  `libnosecctx.so` strips that flag (`LD_PRELOAD`).
* **EFS**: the modem needs the EFS data. `efs` is served to the Android
  container from a working copy, and `sec_efs` is mounted as on stock.
* **GNSS**: Samsung's GPS daemon waits for `service.bootanim.exit=1`, which
  Halium never sets.
* **Audio**: Samsung's audio HAL path is 32-bit and crashed PulseAudio; audio
  is routed through an intermediate layer.
* **GPU**: libhybris does not initialise bionic's `environ`, which crashes
  Samsung's `vulkan.samsung.so`; a small `LD_PRELOAD` shim fixes this, together
  with a patched copy of libhybris' linker.

Details: [docs/](docs/).

## Building

See [docs/building.md](docs/building.md). Short version:

```sh
git clone -b halium-13 https://github.com/yurnam/android-kernel-sm901b.git kernel
KERNEL_DIR=$PWD/kernel CLANG_DIR=/path/to/clang-r416183b/bin scripts/build-kernel.sh
KERNEL_OUT=$PWD/out/kernel STOCK_DIR=/path/to/unpacked-stock INITRD_DEB=/path/to/linux-initramfs-halium-generic_*_arm64.deb \
  MKBOOTIMG=/path/to/mkbootimg.py AVBTOOL=/path/to/avbtool.py scripts/build-boot-images.sh
scripts/build-helpers.sh
```

No proprietary Samsung binaries are included in this repository. Vendor files
(`vendor_boot` ramdisks, dtb, bootconfig, vendor partitions) are taken from your
own stock firmware or from the device.

## Installation

See [docs/installation.md](docs/installation.md).

> **Back up your EFS partitions (`efs`, `sec_efs`, `cpefs`) and modem/NV data
> before flashing anything.** Losing EFS means losing IMEI and radio
> calibration. Never flash bootloader, modem, EFS or `param` partitions.

## Known issues

* Bluetooth is disabled.
* GPU acceleration is not stable yet; software rendering is the reliable mode.
* In-call audio (earpiece, microphone) does not work.
* Shutdown may hang and the next power-on may enter download mode.
* CPU idle is disabled as a workaround for an `exynos_cpupm` crash.
* Fingerprint and cameras are not working / not tested.

## Credits

* The Droidian and Halium projects and their porters.
* Samsung Open Source Release Center for the kernel source.
* Everyone who helped test on real hardware.

## License

GPL-3.0, see [LICENSE](LICENSE). Kernel source is GPL-2.0 as published by Samsung.
