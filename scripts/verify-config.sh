#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
# Verify that a kernel config contains the features this project expects.
set -euo pipefail

CONFIG="${1:-configs/nasha_unrestricted.config}"

if [ ! -r "$CONFIG" ]; then
  echo "Config not found: $CONFIG" >&2
  exit 2
fi

required=(
  'CONFIG_LOCALVERSION="-perf"'
  'CONFIG_NAMESPACES=y'
  'CONFIG_USER_NS=y'
  'CONFIG_PID_NS=y'
  'CONFIG_NET_NS=y'
  'CONFIG_CGROUP_DEVICE=y'
  'CONFIG_CGROUP_PIDS=y'
  'CONFIG_MEMCG=y'
  'CONFIG_OVERLAY_FS=y'
  'CONFIG_VETH=y'
  'CONFIG_BRIDGE=y'
  'CONFIG_NF_CONNTRACK=y'
  'CONFIG_NF_NAT=y'
  'CONFIG_NF_NAT_IPV4=y'
  'CONFIG_IP_NF_IPTABLES=y'
  'CONFIG_IP_NF_NAT=y'
  'CONFIG_IP_NF_TARGET_MASQUERADE=y'
  'CONFIG_NETFILTER_XT_MATCH_ADDRTYPE=y'
  'CONFIG_NETFILTER_XT_MATCH_CONNTRACK=y'
  'CONFIG_NETFILTER_XT_MATCH_STATE=y'
  'CONFIG_NETFILTER_XT_MATCH_CGROUP=y'
  'CONFIG_WIREGUARD=y'
  'CONFIG_TCP_CONG_BBR=y'
  'CONFIG_DEFAULT_BBR=y'
  'CONFIG_BPF_SYSCALL=y'
  'CONFIG_IP_SET=y'
  'CONFIG_BTRFS_FS=y'
  'CONFIG_CIFS=y'
  'CONFIG_NFS_V4=y'
  'CONFIG_USB_CONFIGFS_F_UVC=y'
  'CONFIG_KSM=y'
  'CONFIG_ZRAM=y'
  'CONFIG_OPLUS_SM7125R_CHARGER=y'
)

missing=0
for entry in "${required[@]}"; do
  if ! grep -Fqx "$entry" "$CONFIG"; then
    printf 'MISSING: %s\n' "$entry" >&2
    missing=1
  fi
done

if [ "$missing" -ne 0 ]; then
  echo "Kernel config verification failed: $CONFIG" >&2
  exit 1
fi

printf 'Kernel config OK: %s (%d required entries)\n' "$CONFIG" "${#required[@]}"
