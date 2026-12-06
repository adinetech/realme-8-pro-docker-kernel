# Credits and upstream projects

This repository is an integration and documentation layer around other people's work. It is **not a from-scratch Android kernel**.

## Kernel foundation

### `android_kernel_realme_nasha`

- Upstream: <https://github.com/perilouspike/android_kernel_realme_nasha>
- Maintainer: **Perilouspike**
- Tested source baseline: [`6cc485ccccb1`](https://github.com/perilouspike/android_kernel_realme_nasha/commit/6cc485ccccb172a21397ba1893b74046f59c0be9) (`Treewide changes : Replace oplus symbolic links.`)

The Nasha tree supplies the Linux kernel source, Realme/SM7125 device support, and the Oplus symlink cleanup needed to build a working Android kernel. The name `nasha_unrestricted.config` means **“an unrestricted configuration for the Nasha kernel tree”**—it is not a new upstream kernel or a claim that this repository authored the kernel.

The upstream tree contains work by many Linux, Qualcomm, Realme, Oplus, and community contributors. For complete attribution, see its `CREDITS`, `MAINTAINERS`, and Git history. The `SUBLEVEL = 180` compatibility change and the module-version check adjustment in this repository are local patches, not upstream Nasha changes.

## Projects used by this setup

| Project | Role here |
|:---|:---|
| [Linux kernel](https://www.kernel.org/) | Underlying kernel; GPL-2.0 |
| [android_kernel_realme_nasha](https://github.com/perilouspike/android_kernel_realme_nasha) | Android kernel source and device support |
| [WireGuard](https://www.wireguard.com/) / [wireguard-linux-compat](https://git.zx2c4.com/wireguard-linux-compat/) | In-kernel WireGuard compatibility sources |
| [Android Open Source Project](https://source.android.com/) | Clang and GCC prebuilt toolchains |
| [Docker / Moby](https://www.docker.com/) | Container daemon and CLI |
| [containerd](https://containerd.io/) and [runc](https://github.com/opencontainers/runc) | Container runtime |
| [Termux](https://termux.dev/) and [termux-packages](https://github.com/termux/termux-packages) | Android packages, including Docker and `util-linux` |
| [Magisk](https://github.com/topjohnwu/Magisk) | Root and boot-time service hooks |
| [Debian](https://www.debian.org/) | ARM64 container userspace |
| [Alpine Linux](https://alpinelinux.org/) | Alternative lightweight container userspace |

Each project retains its own license and copyright. Trademarks and product names belong to their respective owners. This project is not affiliated with or endorsed by Realme, Qualcomm, Oplus, Perilouspike, Docker, Termux, or the Magisk project.

## What this repository adds

- `configs/nasha_unrestricted.config` and `configs/unrestricted.fragment`
- The `4.14.181` → `4.14.180` compatibility patch and module-version workaround
- The Clang/LLD build environment and build helper
- The `dockerd-up` launcher and Magisk boot script
- Android NAT, forwarding, and policy-routing rules
- Documentation, troubleshooting, and verification notes

If you reuse this work, please credit both this repository and the upstream projects above. If you find a kernel bug, consider reporting it to the Nasha tree or the appropriate upstream Linux maintainer rather than assuming it was introduced here.
