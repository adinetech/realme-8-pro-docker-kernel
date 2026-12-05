# Verification on real hardware

This is a record of smoke tests run on **2026-12-06** on one Realme 8 Pro (`RMX3081`) running `RMX3081_11_F.10`. It is not a guarantee for other firmware builds or devices. No device serials, credentials, or private network addresses are included.

## Test environment

| Component | Result |
|:---|:---|
| Kernel | `4.14.180-perf+` |
| Kernel config | `nasha_unrestricted` |
| Docker Engine | `24.0.6-ce` |
| containerd | `1.6.21` |
| runc | `1.6.0` |
| Architecture | ARM64 |
| Storage driver | `overlay2` on F2FS |
| Cgroup driver / version | `cgroupfs` / v1 |
| Container userspace | Debian 12 (`bookworm`) |

## Smoke-test matrix

| Test | Result | Notes |
|:---|:---|:---|
| `docker version` | Pass | Client and daemon responded |
| `docker info` | Pass | overlay2, cgroupfs, cgroup v1 |
| `docker run --rm hello-world` | Pass | ARM64 image pulled and executed |
| `debian:bookworm` startup | Pass | Long-running and one-shot containers |
| Overlay root filesystem | Pass | Container `/` was `overlay` |
| User namespace creation | Pass | `unshare -Ur` succeeded |
| Memory limit | Pass | `--memory=64m` accepted and container ran |
| PID limit | Pass | `--pids-limit=32` accepted and container ran |
| Read-only bind mount | Pass | Host directory visible in container |
| BBR | Pass | `tcp_congestion_control=bbr` |
| WireGuard support | Pass | `CONFIG_WIREGUARD=y`; `wireguard` module present |
| Docker Hub access | Pass | Image pull worked through the daemon |
| Default bridge DNS | Pass | Resolved `example.com` / `deb.debian.org` |
| Default bridge outbound TCP | Pass | Connection to `1.1.1.1:443` succeeded |
| Custom bridge `172.30.0.0/24` | Pass | DNS and outbound TCP passed |
| Host-network DNS/HTTPS | Pass | Existing Debian container reached the network |
| Existing containers | Pass | `debian` and `myst` remained running |

## Reproduce the network tests

```bash
# Default bridge
docker run --rm debian:bookworm getent ahostsv4 example.com

# Custom bridge
docker network create --subnet 172.30.0.0/24 docker-net-test
docker run --rm --network docker-net-test \
  debian:bookworm getent ahostsv4 example.com
docker network rm docker-net-test

# Host network
docker run --rm --network host debian:bookworm getent ahostsv4 example.com
```

For an outbound TCP check without installing extra packages:

```bash
docker run --rm debian:bookworm bash -c \
  'exec 3<>/dev/tcp/1.1.1.1/443 && echo OUTBOUND_TCP_OK'
```

## Known limitations and warnings

| Item | Status |
|:---|:---|
| CPU CFS quota/period | Not exposed; `--cpus` may not be enforced |
| blkio throttling | Not supported |
| OOM-monitor cgroup message | Daemon may log `memory cgroup not supported`; memory-limit smoke test still passed |
| Mainline kernel features | Not applicable; this is the Android 4.14 downstream kernel |
| Mobile-data NAT | Not covered by the Wi-Fi-specific rules |

## Kernel features checked

The live configuration includes:

```text
CONFIG_NAMESPACES=y
CONFIG_USER_NS=y
CONFIG_PID_NS=y
CONFIG_NET_NS=y
CONFIG_CGROUP_DEVICE=y
CONFIG_CGROUP_PIDS=y
CONFIG_MEMCG=y
CONFIG_OVERLAY_FS=y
CONFIG_VETH=y
CONFIG_BRIDGE=y
CONFIG_WIREGUARD=y
CONFIG_TCP_CONG_BBR=y
CONFIG_BPF_SYSCALL=y
CONFIG_IP_SET=y
CONFIG_NETFILTER_XT_MATCH_CGROUP=y
```

TCP congestion control was actively set to `bbr`.

## Cleanup performed

The one-shot `hello-world` image was removed after testing. Temporary bridge-test containers and the custom test network were removed. The long-running `debian` and `myst` containers were left untouched.
