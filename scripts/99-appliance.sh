#!/system/bin/sh
# /data/adb/service.d/99-appliance.sh
# Magisk post-boot script: keeps Wi-Fi awake, unlocks Kryo 465 Gold cores (2.32 GHz),
# switches ZRAM to zstd, and starts native dockerd inside a private cgroup v1 mount namespace.

LOG=/data/local/tmp/appliance.log
exec >> "$LOG" 2>&1
echo "=== Boot $(date) ==="

while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
sleep 10

# 1. Switch 6 GB ZRAM to zstd
if [ -b /dev/block/zram0 ]; then
  swapoff /dev/block/zram0 2>/dev/null
  echo 1 > /sys/block/zram0/reset 2>/dev/null
  echo zstd > /sys/block/zram0/comp_algorithm 2>/dev/null
  echo 6442450944 > /sys/block/zram0/disksize 2>/dev/null
  mkswap /dev/block/zram0 >/dev/null 2>&1
  swapon /dev/block/zram0 2>/dev/null
fi

# 2. Prevent Wi-Fi sleep, hold kernel wakelock, exempt Termux from Doze
settings put global wifi_sleep_policy 2
echo "appliance_stay_awake" > /sys/power/wake_lock 2>/dev/null
dumpsys deviceidle whitelist +com.termux >/dev/null 2>&1

# 3. Unlock Kryo 465 Gold cores (policy6) from Realme's 1.84 GHz cap -> 2.32 GHz
echo "6:2323200 7:2323200" > /sys/module/msm_performance/parameters/cpu_max_freq 2>/dev/null
echo 2323200 > /sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq 2>/dev/null
chmod 444 /sys/module/msm_performance/parameters/cpu_max_freq /sys/devices/system/cpu/cpufreq/policy6/scaling_max_freq 2>/dev/null

# 4. Launch native dockerd inside a private cgroup v1 mount namespace (fixes BPF_CGROUP_DEVICE on 4.14)
export PATH="/data/data/com.termux/files/usr/bin:/system/bin:/system/xbin:$PATH"
rm -f /var/run/docker.pid /data/docker/docker.pid /run/docker.sock

unshare -m /system/bin/sh -c '
  mount -t tmpfs -o mode=755 tmpfs /sys/fs/cgroup
  mkdir -p /sys/fs/cgroup/devices /sys/fs/cgroup/pids
  mount -t cgroup -o devices cgroup /sys/fs/cgroup/devices
  mount -t cgroup -o pids cgroup /sys/fs/cgroup/pids
  exec dockerd --iptables=false --ip-masq=false
' >/data/local/tmp/dockerd.log 2>&1 &

# Protect dockerd + containerd from Android LMK/OOM killer
sleep 8
for p in $(pidof dockerd containerd); do
  echo -1000 > "/proc/$p/oom_score_adj" 2>/dev/null
done

# Optional: start persistent Debian container
docker start debian >/dev/null 2>&1 || true
echo "=== Ready $(date) ==="
