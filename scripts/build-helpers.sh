#!/bin/bash
# Build the small helper libraries of the r0s port for aarch64.
#   helpers/nosecctx/nosecctx.c                 -> libnosecctx.so (LD_PRELOAD for vndservicemanager, bionic)
#   helpers/hybris-environ/s22-hybris-environ.c -> libs22-hybris-environ.so (LD_PRELOAD for phoc, glibc)
#
# nosecctx is loaded by an Android (bionic) binary, so it must be built as a
# freestanding bionic-compatible library. helpers/nosecctx/Makefile uses the
# Android NDK clang if NDK is set, otherwise aarch64 Linux clang.
set -euo pipefail
HERE=$(cd "$(dirname "$0")/.." && pwd)
OUT=${OUT_DIR:-$HERE/out/helpers}
mkdir -p "$OUT"

make -C "$HERE/helpers/nosecctx" OUT="$OUT"

CC_GNU=${CC_GNU:-aarch64-linux-gnu-gcc}
command -v "$CC_GNU" >/dev/null || CC_GNU=gcc
"$CC_GNU" -shared -fPIC -O2 -Wall -o "$OUT/libs22-hybris-environ.so" \
    "$HERE/helpers/hybris-environ/s22-hybris-environ.c" -ldl
ls -la "$OUT"
