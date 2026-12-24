#!/bin/bash
# Build boot.img and vendor_boot.img for the Samsung Galaxy S22 (r0s) Droidian port (V7c layout).
# Nothing is flashed by this script.
#
# Required:
#   KERNEL_OUT   output dir of build-kernel.sh (contains Image and modules/lib/modules/<rel>/)
#   STOCK_DIR    directory with files extracted from YOUR OWN stock firmware SM-S901B S901BXXSAEXEC:
#                  STOCK_DIR/vendor_boot.img   (stock vendor_boot)
#                  STOCK_DIR/dlkm/lib/modules/ (stock vendor_boot dlkm ramdisk unpacked: *.ko, modules.load, modules.softdep)
# Optional:
#   INITRD_DEB   linux-initramfs-halium-generic arm64 .deb from Droidian
#                (tested: 2025.04.11.0+git20250411210410.e515727.next.production)
#   OUT_DIR      output directory (default: ./out/images next to this repo)
#   MKBOOTIMG / AVBTOOL  paths to mkbootimg.py / avbtool.py
#                (https://android.googlesource.com/platform/system/tools/mkbootimg,
#                 https://android.googlesource.com/platform/external/avb)
set -euo pipefail
export LC_ALL=C

HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${KERNEL_OUT:?set KERNEL_OUT to the output dir of build-kernel.sh}"
: "${STOCK_DIR:?set STOCK_DIR to your unpacked stock firmware directory}"
OUT_DIR=${OUT_DIR:-$HERE/out/images}
MKBOOTIMG=${MKBOOTIMG:-mkbootimg.py}
AVBTOOL=${AVBTOOL:-avbtool.py}
command -v lz4 >/dev/null || { echo "lz4 missing" >&2; exit 1; }
command -v cpio >/dev/null || { echo "cpio missing" >&2; exit 1; }

MODDIR=$(echo "$KERNEL_OUT"/modules/lib/modules/*)
REL=$(basename "$MODDIR")
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
mkdir -p "$OUT_DIR"

# ---------- 1) base initramfs: Droidian halium-generic ----------
if [ -n "${INITRD_DEB:-}" ]; then
  mkdir -p "$WORK/deb"
  dpkg-deb -x "$INITRD_DEB" "$WORK/deb"
  BASE_IMG="$WORK/deb/usr/lib/aarch64-linux-gnu/halium-generic-initramfs/initrd.img-halium-generic"
else
  : "${BASE_INITRD:?set INITRD_DEB (or BASE_INITRD=path to an unpacked-able initrd image)}"
  BASE_IMG="$BASE_INITRD"
fi
mkdir -p "$WORK/base"
( cd "$WORK/base"
  case "$(od -An -tx1 -N4 "$BASE_IMG" | tr -d ' ')" in
    1f8b*)     gzip -dc "$BASE_IMG" > "$WORK/base.cpio" ;;
    02214c18|04224d18) lz4 -d -q "$BASE_IMG" "$WORK/base.cpio" ;;
    *)         cp "$BASE_IMG" "$WORK/base.cpio" ;;
  esac
  cpio -id --quiet < "$WORK/base.cpio" )

# ---------- 2) device overlay + patches ----------
cp -a "$HERE/initramfs/overlay/." "$WORK/base/"
( cd "$WORK/base" && for p in "$HERE"/patches/initramfs/*.patch; do patch -p1 --no-backup-if-mismatch < "$p"; done )
chmod 755 "$WORK/base"/scripts/devnodes "$WORK/base"/scripts/preload-modules \
  "$WORK/base"/scripts/init-premount/halium-debug "$WORK/base"/scripts/init-bottom/halium-debug-stop \
  "$WORK/base"/scripts/init-bottom/v7b-bt-off "$WORK/base"/scripts/init-bottom/v7c-fix

# vendor modules built from our kernel that the overlay installs into the rootfs (WLAN etc.)
mkdir -p "$WORK/base/v7c/modules"
while read -r m; do
  [ -n "$m" ] || continue
  src=$(find "$MODDIR" -name "$m" -print -quit)
  [ -n "$src" ] || { echo "module $m not found in $MODDIR" >&2; exit 1; }
  cp "$src" "$WORK/base/v7c/modules/$m"
done < "$HERE/initramfs/wlan-overlay-meta/modules.load"
# metadata as in the tested V7c overlay (small, only the overlaid modules)
cp "$HERE"/initramfs/wlan-overlay-meta/modules.* "$WORK/base/v7c/modules/"

( cd "$WORK/base" && find . | sort | cpio -o -H newc -R 0:0 2>/dev/null ) > "$WORK/ramdisk.cpio"
lz4 -l -12 --favor-decSpeed -f -q "$WORK/ramdisk.cpio" "$WORK/ramdisk.lz4"

python3 "$MKBOOTIMG" --header_version 4 --kernel "$KERNEL_OUT/Image" --ramdisk "$WORK/ramdisk.lz4" \
  --cmdline "console=tty0 enforcing=0 androidboot.selinux=permissive" \
  --os_version 12.0.0 --os_patch_level 2024-06 -o "$OUT_DIR/boot.img"
python3 "$AVBTOOL" add_hash_footer --image "$OUT_DIR/boot.img" --partition_name boot --partition_size 67108864

# ---------- 3) vendor_boot: stock platform ramdisk + dlkm rebuilt from our kernel ----------
mkdir -p "$WORK/vb"
python3 "$(dirname "$(command -v "$MKBOOTIMG" || echo "$MKBOOTIMG")")/unpack_bootimg.py" --boot_img "$STOCK_DIR/vendor_boot.img" --out "$WORK/vb" >/dev/null 2>&1 \
  || python3 "${UNPACK_BOOTIMG:-unpack_bootimg.py}" --boot_img "$STOCK_DIR/vendor_boot.img" --out "$WORK/vb" >/dev/null
VR0=$(ls "$WORK/vb"/vendor_ramdisk* 2>/dev/null | grep -v -i dlkm | head -1)
DTB=$(ls "$WORK/vb"/dtb* | head -1)
BOOTCONFIG=$(ls "$WORK/vb"/bootconfig* 2>/dev/null | head -1)
[ -n "$VR0" ] && [ -n "$DTB" ] || { echo "could not unpack stock vendor_boot" >&2; exit 1; }

mkdir -p "$WORK/d/lib/modules/$REL" "$WORK/dl/lib/modules"
for f in "$STOCK_DIR"/dlkm/lib/modules/*.ko; do
  b=$(basename "$f")
  src=$(find "$MODDIR" -name "$b" -print -quit)
  [ -n "$src" ] || { echo "stock dlkm module $b not built by this kernel" >&2; exit 1; }
  cp "$src" "$WORK/d/lib/modules/$REL/$b"
done
/sbin/depmod -b "$WORK/d" -F "$KERNEL_OUT/modules/lib/modules/$REL/modules.symbols" "$REL" 2>/dev/null || depmod -b "$WORK/d" "$REL" 2>/dev/null || true
cp "$WORK/d/lib/modules/$REL"/*.ko "$WORK/dl/lib/modules/"
if [ -f "$WORK/d/lib/modules/$REL/modules.dep" ]; then
  sed "s#\([a-zA-Z0-9_.-]*\.ko\)#/lib/modules/\1#g" "$WORK/d/lib/modules/$REL/modules.dep" > "$WORK/dl/lib/modules/modules.dep"
fi
cp "$STOCK_DIR/dlkm/lib/modules/modules.load" "$STOCK_DIR/dlkm/lib/modules/modules.softdep" "$WORK/dl/lib/modules/"
[ -f "$WORK/d/lib/modules/$REL/modules.alias" ] && cp "$WORK/d/lib/modules/$REL/modules.alias" "$WORK/dl/lib/modules/"
( cd "$WORK/dl" && find . | sort | cpio -o -H newc -R 0:0 2>/dev/null | lz4 -l -9 -q ) > "$WORK/dlkm.cpio.lz4"

BC_ARGS=()
[ -n "$BOOTCONFIG" ] && BC_ARGS=(--vendor_bootconfig "$BOOTCONFIG")
python3 "$MKBOOTIMG" --header_version 4 --pagesize 4096 --base 0x10000000 --kernel_offset 0x00008000 \
  --ramdisk_offset 0x04000000 --tags_offset 0x00000000 --dtb_offset 0x01f00000 --board SRPUH13A010 \
  --dtb "$DTB" "${BC_ARGS[@]}" \
  --vendor_cmdline "androidboot.selinux=permissive bootconfig loop.max_part=7" \
  --ramdisk_type platform --ramdisk_name "" --vendor_ramdisk_fragment "$VR0" \
  --ramdisk_type dlkm --ramdisk_name dlkm --vendor_ramdisk_fragment "$WORK/dlkm.cpio.lz4" \
  --vendor_boot "$OUT_DIR/vendor_boot.img"
python3 "$AVBTOOL" add_hash_footer --image "$OUT_DIR/vendor_boot.img" --partition_name vendor_boot --partition_size 33554432

( cd "$OUT_DIR" && md5sum boot.img vendor_boot.img | tee md5sums.txt )
