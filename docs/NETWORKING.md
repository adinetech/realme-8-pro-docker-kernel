# Docker networking on Android

Docker's default networking model is simple on a normal Linux host, but Android adds two complications:

1. The daemon in this project starts with `--iptables=false --ip-masq=false`.
2. Android uses **policy routing** with per-interface tables. Traffic forwarded from Docker's `172.16.0.0/12` range does not automatically use the Wi-Fi table and can fail with `Network is unreachable`.

`scripts/99-appliance.sh` supplies the missing pieces without flushing or replacing Android's firewall.

## Packet path

```text
container (172.17.0.x)
    │
    ▼
Docker bridge (docker0 or br-*)
    │
    ├─ FORWARD ACCEPT rules for docker0/br-* ↔ wlan0
    ├─ policy rule 17501: source 172.16.0.0/12 → wlan0 table
    ├─ NAT MASQUERADE: source 172.16.0.0/12 → wlan0
    ▼
Android Wi-Fi (192.168.1.x) → upstream router

Return traffic:
    policy rule 17500: destination 172.16.0.0/12 → main table
    ▼
Docker bridge → container
```

## Rules installed by the boot script

### NAT

```text
POSTROUTING -s 172.16.0.0/12 -o wlan0 -j MASQUERADE
```

### Forwarding

```text
FORWARD -i docker0 -o wlan0 -j ACCEPT
FORWARD -i wlan0 -o docker0 -j ACCEPT
FORWARD -i br-+ -o wlan0 -j ACCEPT
FORWARD -i wlan0 -o br-+ -j ACCEPT
```

`br-+` covers bridges created by `docker network create`.

### Policy routing

```text
17500: from all to 172.16.0.0/12 lookup main
17501: from 172.16.0.0/12 lookup wlan0
```

`ip rule` may display the Wi-Fi table by its numeric ID (for example `1033`) instead of `wlan0`. That is normal.

## Why not just enable Docker's iptables support?

On a conventional Linux host, enabling Docker's normal iptables integration is usually the right answer. This project keeps `--iptables=false --ip-masq=false` because the working setup uses explicit rules that are predictable alongside Android's netd-managed tables and policy routing.

Do **not** flush the filter table or replace Android's firewall with a generic Docker ruleset. That can break Android's network, tethering, or connectivity services.

## Verification

Run these from a root Termux shell after boot.

### 1. Check the daemon and bridge

```bash
docker info | grep -E 'Storage Driver|Cgroup Driver|Cgroup Version'
docker network ls
docker network inspect bridge
```

The default bridge should have an address in the `172.17.0.0/16` range. `enable_ip_masquerade` may still show `false`; the manual NAT rule handles it.

### 2. Test default bridge DNS and outbound TCP

```bash
docker run --rm debian:bookworm getent ahostsv4 example.com
```

For a stronger test, run a container that connects to an HTTPS service:

```bash
docker run --rm debian:bookworm bash -c \
  'exec 3<>/dev/tcp/1.1.1.1/443 && echo OUTBOUND_TCP_OK'
```

### 3. Test a custom Docker network

```bash
docker network create --subnet 172.30.0.0/24 rmx3081-testnet
docker run --rm --network rmx3081-testnet \
  debian:bookworm getent ahostsv4 example.com
docker network rm rmx3081-testnet
```

### 4. Check policy routing

```bash
ip rule show | grep -E '17500|17501'
ip route get 8.8.8.8 from 172.17.0.2 iif docker0
ip route get 172.17.0.2 from 8.8.8.8 iif wlan0
```

Expected results include a route via your Wi-Fi gateway and a return route via `docker0`.

## Customization

The boot script accepts these defaults near the top of the file:

```sh
WLAN_IFACE="wlan0"
DOCKER_SUBNET="172.16.0.0/12"
```

- `DOCKER_SUBNET` should cover the bridge subnets Docker uses. The default covers Docker's usual `172.17.0.0/16` through `172.31.0.0/16` range.
- If you use Docker networks outside `172.16.0.0/12`, add matching NAT, forwarding, and policy-routing rules.
- The supplied NAT/forwarding rules are for Wi-Fi (`wlan0`). Mobile data requires equivalent rules and routing-table entries for the active `rmnet_data*` interface; do not assume Wi-Fi rules cover cellular.
- `ip rule` commands use `lookup "$WLAN_IFACE"`; the table name must exist in Android's routing configuration.

## Troubleshooting network failures

1. **Container has an IP and gateway but no DNS:** check the policy rules and NAT rule first.
2. **`ip route get 8.8.8.8 from 172.17.0.2 iif docker0` says `Network is unreachable`:** rule `17501` is missing or points to the wrong table.
3. **DNS works but TCP fails:** check `FORWARD` rules and the active upstream interface.
4. **Custom `br-*` network fails:** confirm the `br-+` forwarding rules and that the subnet is covered by NAT and policy rules.
5. **Everything stops after a network change:** Android's netd may have changed routes or firewall state; inspect the rules before rebooting or flushing anything.

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for command examples and logs.
