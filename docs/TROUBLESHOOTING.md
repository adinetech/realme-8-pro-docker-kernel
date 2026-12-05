# Troubleshooting

Start with the logs. Do not flush Android's firewall or randomly change kernel settings while debugging.

```bash
cat /data/local/tmp/appliance.log
cat /data/local/tmp/dockerd-boot.log
cat /data/local/tmp/dockerd.log
```

## Docker commands are not found

The Termux environment is not on your `PATH`. Use:

```bash
export PATH=/data/data/com.termux/files/usr/bin:/system/bin:/system/xbin:$PATH
export DOCKER_HOST=unix:///data/data/com.termux/files/usr/var/run/docker.sock
```

If the binaries themselves are missing, reinstall the Termux `docker` and `util-linux` packages.

## `dockerd` does not start

Check `/data/local/tmp/dockerd.log` and `/data/local/tmp/dockerd-boot.log`, then verify:

- The kernel has namespaces, cgroups, overlayfs, and veth/bridge support.
- `unshare` is available from `util-linux`.
- `/sys/fs/cgroup` is not already mounted in a way that prevents the private namespace setup.
- No stale `dockerd` process is holding the socket.

You can start the launcher manually and inspect its output:

```bash
/data/data/com.termux/files/usr/bin/dockerd-up
```

## `runc` fails with `BPF_CGROUP_DEVICE`

This is the Android 13 + kernel 4.14 cgroup-v2 mismatch described in the README. `dockerd-up` starts the daemon in a private mount namespace with cgroup v1 `devices` and `pids` mounts. Do not mount over Android's real `/sys/fs/cgroup` globally, and do not disable the namespace wrapper.

## Default bridge has no internet

Check the bridge address and routes:

```bash
docker network inspect bridge
ip rule show | grep -E '17500|17501'
ip route get 8.8.8.8 from 172.17.0.2 iif docker0
ip route get 172.17.0.2 from 8.8.8.8 iif wlan0
```

Then verify the NAT and forwarding rules:

```bash
iptables -t nat -S POSTROUTING
iptables -S FORWARD
```

The expected rules are documented in [NETWORKING.md](NETWORKING.md). If `ip route get` reports `Network is unreachable`, the policy rules are missing or point to the wrong interface/table.

### DNS fails but the gateway is reachable

A container may be able to reach its gateway while still having no usable DNS path. Check:

```bash
docker run --rm debian:bookworm cat /etc/resolv.conf
docker run --rm debian:bookworm getent ahostsv4 example.com
```

If this only affects the default bridge, re-check NAT and policy routing before changing DNS settings.

## Custom Docker network fails

- Confirm the subnet is covered by `DOCKER_SUBNET`.
- Confirm the forwarding rules include `br-+`.
- Inspect the network:

  ```bash
  docker network inspect <network-name>
  ```

- Test with a known image:

  ```bash
  docker run --rm --network <network-name> \
    debian:bookworm getent ahostsv4 example.com
  ```

## Permission errors when installing or editing scripts

Android's app-data and `/data/adb` permissions are intentional. Use a root environment with write access; do not run `chmod 777` on Termux or system directories. If your ADB root shell cannot write a file, use a full-capability root shell or install through the Magisk/Termux environment instead.

## `iptables` says “Permission denied” or cannot initialize a table

This can be a shell/capability/context issue rather than a missing kernel option. The boot script uses `/system/bin/iptables` and runs from Magisk's service context. Avoid running random `iptables-restore` commands from a restricted shell, and never flush the entire Android ruleset.

## `fastboot boot` fails or the phone shows “image has been destroyed”

This bootloader does not support the usual `fastboot boot` path and expects the correct AVB metadata. Rebuild the image with `magiskboot unpack`/`repack` from a valid stock or Magisk-patched boot image. Restore your stock `boot.img` if necessary.

## Bootloop after flashing

1. Enter the bootloader.
2. Flash the known-good stock boot image:

   ```bash
   fastboot flash boot /path/to/boot-stock.img
   fastboot reboot
   ```

3. Recheck the kernel source revision, config, DTB, and AVB/repack steps before trying again.

## Docker warnings that are expected on this kernel

- `No cpu cfs quota support` / `No cpu cfs period support`: `--cpus` may not be enforced.
- blkio throttle warnings: blkio throttling is unavailable.
- The daemon may log an OOM-monitor cgroup warning even though the memory-limit smoke test passes.

These are kernel-feature limitations, not necessarily a broken Docker installation. See [VERIFICATION.md](VERIFICATION.md) for the tested matrix.
