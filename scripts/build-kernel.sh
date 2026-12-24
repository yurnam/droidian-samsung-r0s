#!/bin/bash
# Build the Halium 13 / Droidian kernel (Image + modules) for Samsung Galaxy S22 (r0s).
#
# Required:
#   KERNEL_DIR   checkout of https://github.com/yurnam/android-kernel-sm901b, branch halium-13
# Optional:
#   CLANG_DIR    directory containing clang (tested: Android clang r416183b); default: clang from PATH
#   OUT_DIR      where Image, .config and modules are collected (default: ./out/kernel next to this repo)
#   JOBS         parallel jobs (default: nproc)
set -euo pipefail
export LC_ALL=C

HERE=$(cd "$(dirname "$0")/.." && pwd)
: "${KERNEL_DIR:?set KERNEL_DIR to the halium-13 kernel checkout}"
OUT_DIR=${OUT_DIR:-$HERE/out/kernel}
JOBS=${JOBS:-$(nproc)}

if [ -n "${CLANG_DIR:-}" ]; then export PATH="$CLANG_DIR:$PATH"; fi
command -v clang >/dev/null || { echo "clang not found (set CLANG_DIR)" >&2; exit 1; }
export ARCH=arm64 SUBARCH=arm64 LLVM=1 LLVM_IAS=1 CC=clang CROSS_COMPILE=aarch64-linux-gnu- CLANG_TRIPLE=aarch64-linux-gnu-

cd "$KERNEL_DIR"
C=arch/arm64/configs
scripts/kconfig/merge_config.sh "$C/s5e9925-r0sxxx_defconfig" \
    "$C/droidian/halium.config" "$C/droidian/droidian.config" \
    "$C/droidian/container.config" "$C/droidian/s22-halium.config"
make -j"$JOBS" Image modules

REL=$(cat include/config/kernel.release)
mkdir -p "$OUT_DIR/modules/lib/modules/$REL"
cp arch/arm64/boot/Image .config "$OUT_DIR/"
make modules_install INSTALL_MOD_PATH="$OUT_DIR/modules" INSTALL_MOD_STRIP=1
echo "kernel release: $REL"
echo "Image: $OUT_DIR/Image"
md5sum "$OUT_DIR/Image"
