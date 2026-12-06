<div align="center">

# Realme 8 Pro Native Docker Kernel

**Native ARM64 Docker on stock Android 13 — no `proot`, no VM, no giving up Android.**

[![License](https://img.shields.io/github/license/adinetech/realme-8-pro-docker-kernel)](LICENSE)
[![Device](https://img.shields.io/badge/device-RMX3081-blue)](https://github.com/adinetech/realme-8-pro-docker-kernel)
[![Kernel source](https://img.shields.io/badge/kernel%20source-Nasha-181717?logo=github)](https://github.com/perilouspike/android_kernel_realme_nasha)
[![Android](https://img.shields.io/badge/Android-13-3DDC84?logo=android&logoColor=white)](https://github.com/adinetech/realme-8-pro-docker-kernel)
[![Kernel](https://img.shields.io/badge/kernel-4.14.180--perf%2B-orange)](https://github.com/adinetech/realme-8-pro-docker-kernel)
[![Docker](https://img.shields.io/badge/Docker-24.x-2496ED?logo=docker&logoColor=white)](https://github.com/adinetech/realme-8-pro-docker-kernel)

[Build guide](docs/BUILD.md) · [Install](docs/INSTALL.md) · [Networking](docs/NETWORKING.md) · [Verification](docs/VERIFICATION.md) · [Troubleshooting](docs/TROUBLESHOOTING.md)

[Full blog write-up](https://adinetech.com/blog/native-docker-linux-android-snapdragon/)

</div>

> [!WARNING]
> **This is a device-specific kernel project, not a generic Android Docker installer.**
> It targets the **Realme 8 Pro (`RMX3081`)** on **Realme UI 4.0 / Android 13, `RMX3081_11_F.10`**.
> Flashing a kernel or boot image can soft-brick your phone. Back up `boot` and `dtbo`, keep a known-good image, and verify every image before flashing. Use at your own risk.

> **Upstream credit:** this project is built on [perilouspike/android_kernel_realme_nasha](https://github.com/perilouspike/android_kernel_realme_nasha). The Nasha tree provides the kernel and device support; this repository provides the configuration, compatibility patch, build/runtime scripts, and documentation. Huge thanks to **Perilouspike** and all upstream kernel contributors. See [CREDITS.md](CREDITS.md).

## What this is

A small, documented collection of the pieces needed to run **native ARM64 Docker** on the Realme 8 Pro while keeping the stock Android vendor stack:

- An **unrestricted `4.14.180-perf+` kernel configuration** built from `android_kernel_realme_nasha`.
- A **surgical compatibility patch** that lets the source tree report `4.14.180` and coexist with Realme's stock `4.14.180` vendor modules.
- A reproducible **Clang/LLD build environment** and `magiskboot` repack workflow.
- A **Magisk `service.d` boot script** for Docker, cgroup v1, kernel tuning, and Android-aware bridge networking.
- A practical **Debian 12 / Docker 24.x** setup with `overlay2` on F2FS.

No VM, no `proot`, and no replacement of Android's userspace.

## Verified hardware and software

| Component | Tested configuration |
|:---|:---|
| Device | Realme 8 Pro, `RMX3081` |
| SoC | Qualcomm Snapdragon 720G / `SM7125` |
| Android | Realme UI 4.0, Android 13 |
| Build | `RMX3081_11_F.10`, security patch `2024-04-05` |
| Kernel | `4.14.180-perf+` (`nasha_unrestricted`) |
| Toolchain | Android Clang `r383902`, LLD |
| Container runtime | Docker `24.0.6-ce`, containerd `1.6.21`, runc `1.6.0` |
| Storage | `overlay2` on F2FS |
| Container userspace | Debian 12 (`bookworm`), ARM64 |
| Networking | Default and custom Docker bridges on Wi-Fi; host networking |

See [VERIFICATION.md](docs/VERIFICATION.md) for the actual smoke-test matrix and known warnings.

## Architecture

```text
┌─────────────────────────────────────────────────────────────┐
│ Android 13 / Realme UI 4.0 (stock vendor userspace)         │
│                                                             │
│  Magisk service.d                                           │
│  ├── kernel / memory / performance tuning                   │
│  ├── dockerd-up                                             │
│  │   └── dockerd in a private cgroup v1 mount namespace     │
│  └── Android bridge networking                              │
│      ├── NAT: Docker subnet → wlan0                         │
│      ├── FORWARD rules for docker0 and br-*                 │
│      └── policy rules for Android's Wi-Fi routing table     │
│                                                             │
│        Docker bridge(s) ── Debian / your containers         │
└─────────────────────────────────────────────────────────────┘
```

## What you get

- **Native ARM64 Docker** with `overlay2`; no emulation layer or VM.
- **Working Docker bridge networking on Wi-Fi**, including Docker-created `br-*` networks, plus host networking.
- **Container primitives:** user/PID/net/IPC/UTS namespaces, cgroups, cgroup devices/pids, overlayfs, veth, bridge, and `binfmt_misc`.
- **In-kernel WireGuard**, TCP BBR, eBPF/JIT, `NF_TABLES`, TPROXY, MACVLAN/IPVLAN/VXLAN, and IP sets.
- **Filesystem support:** Btrfs, EROFS, F2FS, FUSE, CIFS/SMB3.1.1, NFSv3/v4, NBD, SquashFS, and Zstandard.
- **USB gadget/serial support:** ConfigFS, UVC, HID, mass storage, NCM/RNDIS/ECM/ACM, CH341, CP210X, and FTDI.
- **Stock Android hardware compatibility** through the original `4.14.180` vendor modules: Wi-Fi, audio, cameras, fingerprint, charging, and Magisk.

## Quick start

### 1. Build the kernel

```bash
git clone https://github.com/adinetech/realme-8-pro-docker-kernel.git
cd realme-8-pro-docker-kernel
docker build -t rmx3081-builder .
docker volume create rmx3081_src
```

See [BUILD.md](docs/BUILD.md) for the full build command and output location.

### 2. Back up and repack your boot image

Back up `boot` and `dtbo` before touching anything. Use `magiskboot unpack` / `magiskboot repack` to replace the kernel while preserving the Magisk ramdisk, stock DTB, and AVB footer. Full instructions and safety notes are in [INSTALL.md](docs/INSTALL.md).

### 3. Install the runtime scripts

Install `scripts/dockerd-up` into Termux and `scripts/99-appliance.sh` into `/data/adb/service.d/`. The boot script handles cgroup setup, NAT, forwarding, policy routing, and optional container auto-start.

### 4. Verify Docker

```bash
# In Termux, as root:
docker version
docker info | grep -E 'Storage Driver|Cgroup Driver|Cgroup Version'
docker run --rm hello-world
docker run --rm -it debian:bookworm bash
```

For bridge-network verification, custom networks, and Android-specific troubleshooting, see [NETWORKING.md](docs/NETWORKING.md) and [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Important limitations

- This is still a **4.14 downstream kernel** designed for stock Android vendor compatibility. It is not a mainline/GKI upgrade.
- The kernel source is `4.14.181`; the patch changes `SUBLEVEL` to `180` and relaxes symbol-version checks for stock modules. Random kernels and vendor modules may not mix safely.
- Docker reports no CPU CFS quota/period support, so `--cpus` limits may not be enforced. blkio throttling is also unavailable. Memory and PID limit tests passed.
- The supplied networking rules target **Wi-Fi (`wlan0`)** and Docker's default `172.16.0.0/12` address range. Mobile data or custom subnets need corresponding rules.
- The boot script includes optional performance, ZRAM, and container auto-start settings. Review them before installing.

## Repository layout

```text
.
├── .github/                  # issue/PR templates + CI lint
├── configs/
│   ├── nasha_unrestricted.config  # ready-to-build kernel .config
│   └── unrestricted.fragment      # config fragment for merges
├── docs/
│   ├── BUILD.md              # kernel build environment and output
│   ├── INSTALL.md            # backup, repack, flash, runtime install
│   ├── NETWORKING.md         # Android NAT and policy-routing fix
│   ├── TROUBLESHOOTING.md    # common failure modes
│   └── VERIFICATION.md       # device smoke tests and warnings
├── patches/
│   ├── 0001-rmx3081-vermagic-and-module-crc.patch
│   └── README.md             # patch scope and upstream source
├── scripts/
│   ├── 99-appliance.sh       # Magisk post-boot tuning + Docker setup
│   ├── build.sh              # Clang/LLD kernel build
│   ├── dockerd-up           # cgroup-v1 daemon launcher
│   └── verify-config.sh      # required kernel-config checks
├── .dockerignore
├── .gitignore
├── Dockerfile                # Ubuntu 22.04 build environment
├── CHANGELOG.md
├── CONTRIBUTING.md
├── CREDITS.md                # upstream attribution and scope
├── NOTICE                    # licensing boundaries
├── SECURITY.md
└── LICENSE
```

## Documentation

- **[BUILD.md](docs/BUILD.md)** — build the kernel and locate `Image.gz-dtb`.
- **[INSTALL.md](docs/INSTALL.md)** — back up, repack, flash, and install the runtime.
- **[NETWORKING.md](docs/NETWORKING.md)** — how Docker bridge networking works on Android.
- **[TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)** — bootloops, cgroups, permissions, DNS, and NAT.
- **[VERIFICATION.md](docs/VERIFICATION.md)** — what was tested on real hardware.

## Contributing

Contributions are welcome, especially test reports on the exact supported build, documentation fixes, and carefully scoped kernel/config improvements. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first. Do not post credentials, Tailscale auth URLs, device serials, or private network details.

## Security

This project requires root and modifies low-level device behavior. See [SECURITY.md](SECURITY.md) for safe reporting and credential-handling guidance.

## Credits

The kernel foundation is [perilouspike/android_kernel_realme_nasha](https://github.com/perilouspike/android_kernel_realme_nasha), including its device support and Oplus symlink cleanup. This project would not be possible without that work or the upstream Linux, Qualcomm, Realme, and Oplus contributors behind it.

See [CREDITS.md](CREDITS.md) for the full list of projects used, what this repository actually adds, and licensing notes.

## License

MIT for the original scripts, configuration, and documentation in this repository — see [LICENSE](LICENSE). Kernel source patches are GPL-2.0; upstream projects retain their own licenses. See [CREDITS.md](CREDITS.md) for details.

## Related project

[realme-8-pro-mainline](https://github.com/adinetech/realme-8-pro-mainline) is a separate, experimental mainline Linux bring-up. It is not required for this Android Docker setup, and its hardware support status is different.
