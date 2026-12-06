#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Upstream kernel: https://github.com/perilouspike/android_kernel_realme_nasha
set -euo pipefail

export PATH="/opt/toolchains/clang-r383902/bin:/opt/toolchains/aarch64-linux-android-4.9/bin:$PATH"

KERNEL_DIR="${KERNEL_DIR:-/src/nasha}"
OUT_DIR="${OUT_DIR:-/src/out_nasha}"

cd "$KERNEL_DIR"

# Ensure WireGuard compat matches SUBLEVEL=180 when tree already backported ipv6_dst_lookup_flow
if [ -f net/wireguard/compat/compat.h ]; then
  sed -i 's/KERNEL_VERSION(4, 14, 181)/KERNEL_VERSION(4, 14, 180)/g' net/wireguard/compat/compat.h
fi

echo "=== Building 4.14.180-perf+ Image.gz-dtb with Clang + ld.lld ==="
make -j"$(nproc)" O="$OUT_DIR" \
  ARCH=arm64 \
  CC=clang \
  LD=ld.lld \
  AR=llvm-ar \
  NM=llvm-nm \
  OBJCOPY=llvm-objcopy \
  OBJDUMP=llvm-objdump \
  STRIP=llvm-strip \
  CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-android- \
  Image.gz-dtb

ls -lh "$OUT_DIR/arch/arm64/boot/Image.gz-dtb"
