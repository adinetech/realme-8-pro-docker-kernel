#!/system/bin/sh
# SPDX-License-Identifier: MIT
# Magisk post-boot script for native Docker on the Realme 8 Pro.
# Install as: /data/adb/service.d/99-appliance.sh
#
# Optional settings (edit the defaults below or export them before running):
#   START_CONTAINERS="debian myst"  # containers to start after boot
#   TAILSCALE_CONTAINER=debian      # container that runs tailscaled
#   WLAN_IFACE=wlan0                # Android's upstream interface
#   DOCKER_SUBNET=172.16.0.0/12     # range used by Docker bridge networks

TERMUX_PREFIX="${TERMUX_PREFIX:-/data/data/com.termux/files/usr}"
WLAN_IFACE="${WLAN_IFACE:-wlan0}"
DOCKER_SUBNET="${DOCKER_SUBNET:-172.16.0.0/12}"
START_CONTAINERS="${START_CONTAINERS:-}"
TAILSCALE_CONTAINER="${TAILSCALE_CONTAINER:-}"
DOCKER_SOCK="${DOCKER_SOCK:-$TERMUX_PREFIX/var/run/docker.sock}"
LOG="${LOG:-/data/local/tmp/appliance.log}"

export TERMUX_PREFIX WLAN_IFACE DOCKER_SUBNET DOCKER_SOCK

exec >>"$LOG" 2>&1
echo "=== appliance boot: $(date) ==="

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done
sleep 5

# Keep Wi-Fi, Termux, and the appliance workload alive.
settings put global wifi_sleep_policy 2 >/dev/null 2>&1
dumpsys deviceidle whitelist +com.termux >/dev/null 2>&1
dumpsys deviceidle whitelist +com.termux.boot >/dev/null 2>&1
cmd appops set com.termux RUN_IN_BACKGROUND allow >/dev/null 2>&1
cmd appops set com.termux RUN_ANY_IN_BACKGROUND allow >/dev/null 2>&1
am set-standby-bucket com.termux active >/dev/null 2>&1
echo appliance_stay_awake >/sys/power/wake_lock 2>/dev/null

# Optional performance/memory tuning for this device.
echo 1 >/sys/kernel/mm/ksm/run 2>/dev/null
echo 200 >/sys/kernel/mm/ksm/sleep_millisecs 2>/dev/null
sysctl -w net.ipv4.tcp_congestion_control=bbr >/dev/null 2>&1
echo "6:2323200 7:2323200" >/sys/module/msm_performance/parameters/cpu_max_freq 2>/dev/null
echo 2323200 >/sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq 2>/dev/null
chmod 444 /sys/module/msm_performance/parameters/cpu_max_freq \
  /sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq 2>/dev/null

# Optional: use a 6 GiB zstd-compressed zram swap device.
if [ -b /dev/block/zram0 ] && grep -qw zstd /sys/block/zram0/comp_algorithm; then
  swapoff /dev/block/zram0 2>/dev/null
  echo 1 >/sys/block/zram0/reset 2>/dev/null
  echo zstd >/sys/block/zram0/comp_algorithm 2>/dev/null
  echo 6442450944 >/sys/block/zram0/disksize 2>/dev/null
  mkswap /dev/block/zram0 >/dev/null 2>&1
  swapon /dev/block/zram0 2>/dev/null
fi

# Start Docker in a private cgroup v1 namespace.
"$TERMUX_PREFIX/bin/dockerd-up" >/data/local/tmp/dockerd-boot.log 2>&1

# ---------------------------------------------------------------------------
# Docker bridge networking on Android
# ---------------------------------------------------------------------------
# dockerd runs with --iptables=false --ip-masq=false. Install the equivalent
# NAT/forwarding rules and teach Android's policy routing about Docker subnets.
# These rules are idempotent and survive until the next reboot.

sysctl -w net.ipv4.ip_forward=1 >/dev/null 2>&1

/system/bin/iptables -w 5 -t nat -C POSTROUTING \
  -s "$DOCKER_SUBNET" -o "$WLAN_IFACE" -j MASQUERADE 2>/dev/null || \
  /system/bin/iptables -w 5 -t nat -A POSTROUTING \
    -s "$DOCKER_SUBNET" -o "$WLAN_IFACE" -j MASQUERADE

/system/bin/iptables -w 5 -C FORWARD \
  -i docker0 -o "$WLAN_IFACE" -j ACCEPT 2>/dev/null || \
  /system/bin/iptables -w 5 -I FORWARD 1 \
    -i docker0 -o "$WLAN_IFACE" -j ACCEPT
/system/bin/iptables -w 5 -C FORWARD \
  -i "$WLAN_IFACE" -o docker0 -j ACCEPT 2>/dev/null || \
  /system/bin/iptables -w 5 -I FORWARD 1 \
    -i "$WLAN_IFACE" -o docker0 -j ACCEPT
/system/bin/iptables -w 5 -C FORWARD \
  -i br-+ -o "$WLAN_IFACE" -j ACCEPT 2>/dev/null || \
  /system/bin/iptables -w 5 -I FORWARD 1 \
    -i br-+ -o "$WLAN_IFACE" -j ACCEPT
/system/bin/iptables -w 5 -C FORWARD \
  -i "$WLAN_IFACE" -o br-+ -j ACCEPT 2>/dev/null || \
  /system/bin/iptables -w 5 -I FORWARD 1 \
    -i "$WLAN_IFACE" -o br-+ -j ACCEPT

/system/bin/ip rule del pref 17500 2>/dev/null || true
/system/bin/ip rule del pref 17501 2>/dev/null || true
/system/bin/ip rule add pref 17500 to "$DOCKER_SUBNET" lookup main
/system/bin/ip rule add pref 17501 from "$DOCKER_SUBNET" lookup "$WLAN_IFACE"

# Start user-selected containers after networking is ready.
if [ -n "$START_CONTAINERS" ] && [ -S "$DOCKER_SOCK" ]; then
  # Intentional word splitting: START_CONTAINERS is a space-separated list.
  # shellcheck disable=SC2086
  DOCKER_HOST="unix://$DOCKER_SOCK" "$TERMUX_PREFIX/bin/docker" \
    start $START_CONTAINERS >/dev/null 2>&1 || true
fi

# Protect Docker's processes from Android's low-memory killer.
for p in $(pidof dockerd containerd containerd-shim-runc-v2); do
  echo -1000 >"/proc/$p/oom_score_adj" 2>/dev/null
done

# Optional: start tailscaled in a container that already has it installed.
if [ -n "$TAILSCALE_CONTAINER" ] && [ -S "$DOCKER_SOCK" ]; then
  DOCKER_HOST="unix://$DOCKER_SOCK" "$TERMUX_PREFIX/bin/docker" \
    exec -d "$TAILSCALE_CONTAINER" /bin/sh -c \
    'mkdir -p /var/lib/tailscale /var/run/tailscale /dev/net
     [ -e /dev/net/tun ] || mknod /dev/net/tun c 10 200
     exec tailscaled --state=/var/lib/tailscale/tailscaled.state --socket=/var/run/tailscale/tailscaled.sock'

  # Optional policy rules used by some Tailscale/Android routing setups.
  /system/bin/ip rule add fwmark 0x80000/0xff0000 lookup "$WLAN_IFACE" \
    pref 5220 2>/dev/null || true
  /system/bin/ip rule add fwmark 0x80000/0xff0000 lookup rmnet_data0 \
    pref 5225 2>/dev/null || true
fi

echo "=== appliance ready: $(date) ==="
