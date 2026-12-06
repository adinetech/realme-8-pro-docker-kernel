# Kernel compatibility patch

`0001-rmx3081-vermagic-and-module-crc.patch` is a small, device-specific patch for:

- Upstream source: <https://github.com/perilouspike/android_kernel_realme_nasha>
- Tested baseline: [`6cc485ccccb1`](https://github.com/perilouspike/android_kernel_realme_nasha/commit/6cc485ccccb172a21397ba1893b74046f59c0be9)

## What it changes

1. `Makefile`: `SUBLEVEL` from `181` to `180`, producing `4.14.180-perf+`.
2. `kernel/module.c`: allows a module with a differing symbol CRC to load after warning, instead of rejecting it.

The goal is compatibility with Realme's stock `4.14.180` vendor modules. It does **not** make arbitrary modules or kernels compatible, and it should not be copied to an unrelated kernel tree without understanding the ABI consequences.

This patch is GPL-2.0. All credit for the underlying kernel source belongs to Perilouspike and the upstream contributors. See [../CREDITS.md](../CREDITS.md).
