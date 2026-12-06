# Building the kernel

This guide builds the `4.14.180-perf+` kernel used by this project. The source tree is based on `4.14.181`; the supplied patch changes `SUBLEVEL` to `180` so the stock Realme vendor modules continue to load.

**Upstream kernel:** [perilouspike/android_kernel_realme_nasha](https://github.com/perilouspike/android_kernel_realme_nasha), maintained by Perilouspike. The tested source baseline is `6cc485ccccb1`. See [CREDITS.md](../CREDITS.md) for attribution.

> [!IMPORTANT]
> The build uses **x86-64 Linux toolchains**. On macOS or Windows, run it inside the provided Linux container. Use a **case-sensitive ext4 volume**: APFS/NTFS case-insensitivity breaks kernel files such as `xt_DSCP.c` versus `xt_dscp.c`.

## Prerequisites

- Docker or a compatible container runtime
- Git
- Enough disk space for the kernel tree, build output, and container image
- A known-good stock `boot.img` and `dtbo.img` backup on your host

## 1. Build the toolchain image

From the repository root:

```bash
docker build -t rmx3081-builder .
docker volume create rmx3081_src
```

## 2. Clone, patch, configure, and build

The following command runs inside a disposable container and copies the resulting kernel to `out/Image.gz-dtb` on the host:

```bash
mkdir -p out
docker run --rm -it \
  -v rmx3081_src:/src \
  -v "$PWD":/work \
  -e NASHA_REF=6cc485ccccb172a21397ba1893b74046f59c0be9 \
  rmx3081-builder bash -c '
    set -e
    if [ ! -d /src/nasha/.git ]; then
      git clone \
        https://github.com/perilouspike/android_kernel_realme_nasha /src/nasha
    fi

    cd /src/nasha
    git fetch --tags origin
    git checkout --detach "${NASHA_REF:-master}"
    if git apply --check /work/patches/0001-rmx3081-vermagic-and-module-crc.patch; then
      git apply /work/patches/0001-rmx3081-vermagic-and-module-crc.patch
    elif git apply --reverse --check /work/patches/0001-rmx3081-vermagic-and-module-crc.patch; then
      echo "Compatibility patch is already applied"
    else
      echo "Could not apply compatibility patch to this source revision" >&2
      exit 1
    fi

    # WireGuard compatibility sources used by this configuration.
    rm -rf net/wireguard
    cp -r /opt/wireguard-linux-compat/src net/wireguard
    if ! grep -q "obj-\$(CONFIG_WIREGUARD) += wireguard/" net/Makefile; then
      sed -i "s|net/ipv4/netfilter/|net/wireguard/\nobj-\$(CONFIG_WIREGUARD) += wireguard/|" net/Makefile
    fi

    mkdir -p /src/out_nasha
    cp /work/configs/nasha_unrestricted.config /src/out_nasha/.config
    bash /work/scripts/build.sh

    mkdir -p /work/out
    cp /src/out_nasha/arch/arm64/boot/Image.gz-dtb /work/out/
  '
```

The result is:

```text
out/Image.gz-dtb
```

### Notes

- The example pins `NASHA_REF` to the tested source baseline. To build a newer upstream revision, change the `-e NASHA_REF=...` value and re-test the compatibility patch.
- `nasha_unrestricted.config` is the tested, complete `.config`.
- `unrestricted.fragment` is an alternative for merging into a stock config; it is not required when using `nasha_unrestricted.config`.
- If the source tree changes significantly, run `make olddefconfig` with the same toolchain/target settings before building.
- `scripts/build.sh` uses `Image.gz-dtb`; do not substitute a raw `Image` unless you also supply a separate DTB.

## 3. Verify the output

```bash
ls -lh out/Image.gz-dtb
sha256sum out/Image.gz-dtb
```

Keep this image and its checksum with your boot-image backup. Do not flash it until you have read [INSTALL.md](INSTALL.md).
