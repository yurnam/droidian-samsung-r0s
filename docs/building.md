# Building

## Requirements

* x86_64 Linux build host
* Android clang `r416183b` (same toolchain family Samsung used for this kernel), `lld`
* `lz4`, `gzip`, `cpio`, `dpkg-deb`, `patch`, `python3`
* `mkbootimg.py` / `unpack_bootimg.py` from
  <https://android.googlesource.com/platform/system/tools/mkbootimg>
* `avbtool.py` from <https://android.googlesource.com/platform/external/avb>
* Droidian `linux-initramfs-halium-generic` arm64 package (tested:
  `2025.04.11.0+git20250411210410.e515727.next.production`)
* Your own stock firmware `SM-S901BXXSAEXEC` (AP) to extract `vendor_boot.img`

## 1. Kernel

```sh
git clone -b halium-13 https://github.com/yurnam/android-kernel-sm901b.git kernel
KERNEL_DIR=$PWD/kernel CLANG_DIR=/path/to/clang-r416183b/bin scripts/build-kernel.sh
```

The script merges `s5e9925-r0sxxx_defconfig` with the fragments in
`arch/arm64/configs/droidian/` and builds `Image` and the modules.

## 2. Stock vendor_boot

Unpack the stock AP archive, then `vendor_boot.img.lz4` (`lz4 -d`). Put it into
a directory as `STOCK_DIR/vendor_boot.img` and unpack its dlkm ramdisk
(`vendor_ramdisk01`, lz4 compressed cpio) into `STOCK_DIR/dlkm/` so that
`STOCK_DIR/dlkm/lib/modules/modules.load` exists. Only the list of module names
and load order is used from it; the modules themselves are taken from the
kernel build.

## 3. boot.img and vendor_boot.img

```sh
KERNEL_OUT=$PWD/out/kernel STOCK_DIR=/path/to/stock INITRD_DEB=/path/to/linux-initramfs-halium-generic_*_arm64.deb \
  MKBOOTIMG=/path/to/mkbootimg.py AVBTOOL=/path/to/avbtool.py scripts/build-boot-images.sh
```

Result: `out/images/boot.img`, `out/images/vendor_boot.img`, `md5sums.txt`.

The boot ramdisk is the Droidian halium-generic initramfs plus
`initramfs/overlay/` and `patches/initramfs/`. `vendor_boot` keeps the stock
platform ramdisk, dtb and bootconfig, and replaces the dlkm ramdisk with the
modules built from the Halium kernel.

The images are equivalent in content to the tested V7c images; byte-identical
output is not expected because AVB hash footers contain a random salt and cpio
metadata differs.

## 4. Helper libraries

```sh
scripts/build-helpers.sh          # libs22-hybris-environ.so, libnosecctx.so
```

`libnosecctx.so` is loaded into an Android (bionic) process; build it with an
Android NDK if possible: `make -C helpers/nosecctx NDK=/path/to/ndk`.

## 5. Patched libhybris linker (GPU path)

```sh
# on the device, from the installed libhybris package
scripts/patch-libhybris-linker.sh /usr/lib/aarch64-linux-gnu/libhybris/linker/q.so q.so.patched
```
