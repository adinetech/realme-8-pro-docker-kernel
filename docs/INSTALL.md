# Installation and rollback

This guide is for the **RMX3081 on `RMX3081_11_F.10`**. Do not use it unchanged on another model or software build.

> [!CAUTION]
> Keep a known-good stock `boot.img`, `dtbo.img`, and a working recovery path. A bad kernel, DTB, AVB footer, or vendor-module mismatch can cause a bootloop. Never flash an image you have not backed up and verified.

## 1. Back up your current partitions

From a rooted ADB shell on the phone:

```bash
mkdir -p /sdcard/rmx3081-backup
dd if=/dev/block/by-name/boot of=/sdcard/rmx3081-backup/boot-stock.img
dd if=/dev/block/by-name/dtbo of=/sdcard/rmx3081-backup/dtbo-stock.img
sha256sum /sdcard/rmx3081-backup/boot-stock.img \
          /sdcard/rmx3081-backup/dtbo-stock.img
```

Copy the images and checksums to your computer:

```bash
adb pull /sdcard/rmx3081-backup ./rmx3081-backup
sha256sum rmx3081-backup/boot-stock.img rmx3081-backup/dtbo-stock.img
```

If `/dev/block/by-name/boot` is not present on your build, resolve the correct partition before continuing. Do not guess.

## 2. Repack the kernel into a boot image

Use `magiskboot` from your Magisk version in a Linux environment. The goal is to replace only the kernel while preserving the ramdisk, DTB, and AVB/AVBf metadata.

1. Start with your **Magisk-patched boot image** if you want to keep root and `service.d`, or start with the stock boot image and patch the repacked result with Magisk afterward.
2. Unpack the image:

   ```bash
   mkdir -p repack && cd repack
   magiskboot unpack /path/to/stock-or-magisk-boot.img
   ```

3. Replace the kernel with the build output:

   ```bash
   cp /path/to/out/Image.gz-dtb kernel
   ```

4. Repack:

   ```bash
   magiskboot repack /path/to/stock-or-magisk-boot.img
   ```

   `magiskboot` writes a new image, typically `new-boot.img`.

5. Verify that the resulting image is an Android boot image and that its size is reasonable for your device. Keep the original image and checksum alongside it.

> [!IMPORTANT]
> Do not simply concatenate a kernel and a boot image. Realme's ABL may reject an image without the expected AVB footer, producing the **“image has been destroyed”** screen. `fastboot boot` is not available on this bootloader.

## 3. Flash the boot image

Only after verifying the image and confirming your slot/partition layout:

```bash
adb reboot bootloader
fastboot flash boot /path/to/new-boot.img
fastboot reboot
```

If anything goes wrong, flash the backup:

```bash
fastboot flash boot /path/to/boot-stock.img
fastboot reboot
```

## 4. Install Termux packages

Install Termux from its official F-Droid or GitHub release. In Termux:

```bash
pkg update
pkg install root-repo
pkg install docker util-linux
# Optional, if you use Compose:
pkg install docker-compose
```

Root is required. `unshare` comes from `util-linux`; Docker is provided by the Termux `docker` package.

## 5. Install the runtime scripts

From the repository on your computer:

```bash
adb push scripts/dockerd-up /data/local/tmp/dockerd-up
adb push scripts/99-appliance.sh /data/local/tmp/99-appliance.sh
adb shell
```

Then, in a root shell on the phone:

```bash
TERMUX_PREFIX=/data/data/com.termux/files/usr
TERMUX_UID=$(stat -c %u /data/data/com.termux)

cp /data/local/tmp/dockerd-up "$TERMUX_PREFIX/bin/dockerd-up"
chown "$TERMUX_UID:$TERMUX_UID" "$TERMUX_PREFIX/bin/dockerd-up"
chmod 700 "$TERMUX_PREFIX/bin/dockerd-up"

cp /data/local/tmp/99-appliance.sh /data/adb/service.d/99-appliance.sh
chown root:root /data/adb/service.d/99-appliance.sh
chmod 755 /data/adb/service.d/99-appliance.sh
```

Use a root environment that can actually write to `/data/adb` and the Termux app directory. Do not work around permission errors by making Android system or app directories world-writable.

Review the optional settings near the top of `99-appliance.sh`:

```sh
START_CONTAINERS=""          # Example: "debian myst"
TAILSCALE_CONTAINER=""       # Example: "debian"
WLAN_IFACE="wlan0"           # Upstream interface for NAT/routing
DOCKER_SUBNET="172.16.0.0/12"
```

## 6. Reboot and verify

```bash
reboot
```

After Android starts, check the runtime:

```bash
cat /data/local/tmp/appliance.log
cat /data/local/tmp/dockerd-boot.log
cat /data/local/tmp/dockerd.log

docker info | grep -E 'Storage Driver|Cgroup Driver|Cgroup Version'
docker run --rm hello-world
```

For bridge and custom-network tests, continue to [NETWORKING.md](NETWORKING.md).

## Optional: create a persistent Debian container

```bash
docker pull debian:bookworm
docker run -d \
  --name debian \
  --network host \
  --restart unless-stopped \
  debian:bookworm sleep infinity
```

To start it automatically, set `START_CONTAINERS="debian"` in the boot script. The `myst` container in the author's setup is only an example; it is not required for Docker.

If you use Tailscale inside a container, install and authenticate it separately. Never place auth keys, passwords, or private hostnames in the boot script or repository.

## Rollback

1. Restore the stock boot image:

   ```bash
   fastboot flash boot /path/to/boot-stock.img
   ```

2. If desired, remove the runtime scripts:

   ```bash
   rm -f /data/adb/service.d/99-appliance.sh
   rm -f /data/data/com.termux/files/usr/bin/dockerd-up
   ```

3. Stop or remove containers before uninstalling Docker. Removing the boot script does not remove Docker images, containers, or volumes.
