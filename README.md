# Realme 8 Pro (`RMX3081` / SM7125) — Native Docker & Linux Kernel

Unrestricted `4.14.180-perf+` kernel configuration, surgical patches, Docker build environment, and Magisk `service.d` startup script for running **native ARM64 Docker (`overlay2`) + Debian 12** alongside Android 13 on the **Realme 8 Pro** (Snapdragon 720G / `SM7125`).

> **Full write-up:** [Running Native Docker & Linux on Android: Compiling a Custom Qualcomm Snapdragon Kernel](https://adinetech.com/blog/native-docker-linux-android-snapdragon/)

---

## What This Enables (on Stock Realme UI 4.0 / Android 13)

- **Native Docker (`dockerd` 24.x + `overlay2`)** — no `proot`, no VM overhead
- **In-kernel WireGuard (`CONFIG_WIREGUARD=y`)**, **TCP BBR** default, **eBPF + JIT**, `NF_TABLES`, `TPROXY`, `MACVLAN`, `VXLAN`
- **Filesystems & ZRAM:** `OVERLAY_FS`, `BTRFS`, `SQUASHFS`, `FUSE`, `CIFS` (SMB3.1.1), `NFS` (v3/v4), `NBD`, and `ZSTD` for 6 GB ZRAM
- **Memory & Telemetry:** `KSM` and `PSI` (strip `cgroup_disable=pressure` from `boot.img` cmdline)
- **USB Gadgets & Hardware:** ConfigFS (`MASS_STORAGE`, `NCM`, `RNDIS`, `ECM`, `ACM`, `F_HID`, `UVC`), USB serial (`CH341`, `CP210X`, `FTDI_SIO`), `MAC80211`
- **Full stock Android compatibility:** Wi-Fi (`qca_cld3_wlan.ko`), ADSP audio, cameras, optical fingerprint, SuperDart charging, and Magisk 30.7 keep working natively

---

## Repo Layout

```text
├── Dockerfile                                    # Ubuntu 22.04 + Android Clang r383902 + GCC 4.9 + wireguard-linux-compat
├── configs/
│   ├── unrestricted.fragment                     # Kernel config fragment merged over stock /proc/config.gz
│   └── nasha_unrestricted.config                 # Ready-to-build .config for android_kernel_realme_nasha
├── patches/
│   └── 0001-rmx3081-vermagic-and-module-crc.patch  # SUBLEVEL=180 + relaxed module CRC check for stock /vendor/lib/modules/*.ko
└── scripts/
    ├── build.sh                                  # Reproducible Clang + ld.lld build script
    └── 99-appliance.sh                           # Magisk /data/adb/service.d/ boot script (2.32 GHz unlock + unshare -m dockerd)
```

---

## Key Gotchas Solved

1. **Realme `abl` Bootloader (`fastboot boot` + `AVBf`):**
   - `fastboot boot` is compiled out (`FAILED (remote: 'unknown command')`), and flashing a raw `boot.img` without the OEM `AVBf` VBMETA footer triggers the *"image has been destroyed"* screen.
   - **Fix:** Always unpack/repack your stock (or Magisk-patched) `boot.img` using `magiskboot unpack` / `magiskboot repack` so the Magisk ramdisk, stock DTB, and `AVBf` VBMETA footer stay intact.
2. **Kernel Source & One-Digit `vermagic` Hang:**
   - Built from [`perilouspike/android_kernel_realme_nasha`](https://github.com/perilouspike/android_kernel_realme_nasha) (`4.14.181`, Oplus symlinks fixed in-tree) inside a **case-sensitive `ext4` Docker volume** (macOS APFS breaks on `xt_DSCP.c` vs `xt_dscp.c`).
   - Stock `/vendor/lib/modules/*.ko` require `vermagic=4.14.180-perf+`. Applying `patches/0001-rmx3081-vermagic-and-module-crc.patch` sets `SUBLEVEL = 180` and lets `check_version()` warn instead of rejecting minor symbol CRC differences.
3. **`runc` `BPF_CGROUP_DEVICE` Failed on Android 13 + Kernel 4.14:**
   - Android mounts `cgroup2` on `/sys/fs/cgroup`, causing `runc` to attempt `BPF_CGROUP_DEVICE` (which requires Linux 4.15+).
   - **Fix:** `scripts/99-appliance.sh` launches `dockerd` inside `unshare -m` with a private `cgroup v1` `devices` + `pids` mount namespace while Android keeps its `cgroup2` view untouched.
4. **Realme Perf HAL Secret `1.84 GHz` CPU Cap:**
   - `vendor.qti.hardware.perf@2.2-service` quietly re-clamps `policy6` (2× Kryo 465 Gold, rated `2.32 GHz`) down to `1.84 GHz`.
   - **Fix:** `scripts/99-appliance.sh` sets `2323200` on `msm_performance` + `policy6/scaling_max_freq` and `chmod 444` locks both sysfs nodes.

---

## Quick Build Guide

```sh
# 1. Build the toolchain container
docker build -t rmx3081-builder .

# 2. Create a case-sensitive ext4 volume (required on macOS/Windows)
docker volume create rmx3081_src

# 3. Clone kernel source inside the volume, apply patch, wire WireGuard, and build
docker run --rm -it -v rmx3081_src:/src -v "$PWD":/work rmx3081-builder bash -c '
  git clone --depth=1 https://github.com/perilouspike/android_kernel_realme_nasha /src/nasha
  cd /src/nasha
  git apply /work/patches/0001-rmx3081-vermagic-and-module-crc.patch
  cp -r /opt/wireguard-linux-compat/src net/wireguard
  sed -i "s|net/ipv4/netfilter/|net/wireguard/\nobj-\$(CONFIG_WIREGUARD) += wireguard/|" net/Makefile 2>/dev/null || true
  mkdir -p /src/out_nasha
  cp /work/configs/nasha_unrestricted.config /src/out_nasha/.config
  bash /work/scripts/build.sh
'
```

*(Back up your stock `boot.img` and `dtbo.img` with SHA256 verification before flashing anything! To keep root + `service.d`, repack `Image.gz-dtb` onto your Magisk-patched `boot.img` using `magiskboot` — or repack onto stock `boot.img` and patch with the Magisk app afterwards.)*

---

## License

MIT — see [LICENSE](LICENSE). Kernel source patches follow GPL-2.0.
