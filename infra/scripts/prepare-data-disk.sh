#!/usr/bin/env bash
# Format the WD Blue 1TB (WD10EZEX) as an ext4 data disk and export NFS.
# Run as root on the Proxmox host, after Proxmox itself is installed on the SSD.
#
# The script refuses to partition a disk that already has a filesystem.
# Re-running it after a successful format only refreshes directories, exports,
# and the Proxmox backup storage definition.
#
# Required only when the disk still needs formatting:
#   CONFIRM_DEVICE=/dev/sdX
# Optional:
#   EXPORT_CIDR=192.168.1.0/24
#   K3S_SERVER_IP=192.168.1.21

set -euo pipefail

MOUNTPOINT="/mnt/bulk"
LABEL="bulk"
EXPORT_CIDR="${EXPORT_CIDR:-192.168.1.0/24}"
K3S_SERVER_IP="${K3S_SERVER_IP:-192.168.1.21}"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run this script as root on the Proxmox host." >&2
  exit 1
fi

if [[ ! "${EXPORT_CIDR}" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}/[0-9]{1,2}$ ]]; then
  echo "EXPORT_CIDR must be an IPv4 CIDR, for example 192.168.1.0/24." >&2
  exit 1
fi

if [[ ! "${K3S_SERVER_IP}" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]]; then
  echo "K3S_SERVER_IP must be an IPv4 address." >&2
  exit 1
fi

ensure_layout() {
  mkdir -p \
    "${MOUNTPOINT}/backups/vzdump" \
    "${MOUNTPOINT}/backups/k3s" \
    "${MOUNTPOINT}/nfs/k8s"
  chmod 0755 \
    "${MOUNTPOINT}" \
    "${MOUNTPOINT}/backups" \
    "${MOUNTPOINT}/backups/vzdump" \
    "${MOUNTPOINT}/backups/k3s" \
    "${MOUNTPOINT}/nfs" \
    "${MOUNTPOINT}/nfs/k8s"

  export DEBIAN_FRONTEND=noninteractive
  apt-get update
  apt-get install -y nfs-kernel-server

  mkdir -p /etc/exports.d
  cat > /etc/exports.d/homelab.exports <<EOF
${MOUNTPOINT}/nfs/k8s ${EXPORT_CIDR}(rw,sync,no_subtree_check,no_root_squash)
${MOUNTPOINT}/backups/k3s ${K3S_SERVER_IP}(rw,sync,no_subtree_check,no_root_squash)
EOF
  exportfs -ra

  if command -v pvesm >/dev/null 2>&1; then
    if ! pvesm status | awk 'NR > 1 && $1 == "bulk" { found = 1 } END { exit !found }'; then
      pvesm add dir bulk --path "${MOUNTPOINT}/backups/vzdump" --content backup
    fi
  fi
}

if findmnt --noheadings --output TARGET "${MOUNTPOINT}" >/dev/null 2>&1; then
  source_dev="$(findmnt --noheadings --output SOURCE "${MOUNTPOINT}")"
  current_label="$(blkid -s LABEL -o value "${source_dev}" || true)"
  if [[ "${current_label}" != "${LABEL}" ]]; then
    echo "${MOUNTPOINT} is mounted from ${source_dev}, which is not labeled ${LABEL}." >&2
    exit 1
  fi
  ensure_layout
  echo "${MOUNTPOINT} is already the ${LABEL} disk. Exports and directories are up to date."
  exit 0
fi

mapfile -t disks < <(lsblk --nodeps --noheadings --output NAME,MODEL | awk 'index($0, "WD10EZEX") { print $1 }')

if [[ "${#disks[@]}" -eq 0 ]]; then
  echo "No disk with model WD10EZEX was found. lsblk -d -o NAME,MODEL,SIZE follows." >&2
  lsblk --nodeps --output NAME,MODEL,SIZE >&2
  exit 1
fi

if [[ "${#disks[@]}" -gt 1 ]]; then
  echo "More than one WD10EZEX was found: ${disks[*]}. Refusing to guess." >&2
  exit 1
fi

disk="${disks[0]}"
device="/dev/${disk}"

root_source="$(findmnt --noheadings --output SOURCE / || true)"
if [[ "${root_source}" == "${device}"* ]]; then
  echo "Refusing to format ${device} because it backs the root filesystem." >&2
  exit 1
fi

size_bytes="$(lsblk --nodeps --bytes --noheadings --output SIZE "${device}")"
min_bytes=$((900 * 1024 * 1024 * 1024))
max_bytes=$((1100 * 1024 * 1024 * 1024))
if [[ "${size_bytes}" -lt "${min_bytes}" || "${size_bytes}" -gt "${max_bytes}" ]]; then
  echo "${device} is ${size_bytes} bytes, which is not a 1 TB disk. Refusing to format it." >&2
  exit 1
fi

partition_count="$(lsblk --list --noheadings --output NAME "${device}" | wc -l)"
if [[ "${partition_count}" -gt 1 ]]; then
  echo "${device} already has partitions. Inspect it and do not point this script at a disk you want to keep." >&2
  exit 1
fi

if wipefs --no-act "${device}" | grep -q .; then
  echo "${device} already has a filesystem signature. Refusing to erase it." >&2
  exit 1
fi

if [[ "${CONFIRM_DEVICE:-}" != "${device}" ]]; then
  echo "The WD10EZEX is ${device}." >&2
  echo "Re-run with CONFIRM_DEVICE=${device} to partition and format it." >&2
  exit 1
fi

for tool in parted mkfs.ext4 blkid wipefs; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    echo "Required command not found: ${tool}" >&2
    exit 1
  fi
done

if [[ "${disk}" == nvme* || "${disk}" == mmcblk* ]]; then
  partition="${device}p1"
else
  partition="${device}1"
fi

parted --script "${device}" mklabel gpt
parted --script "${device}" mkpart primary ext4 1MiB 100%
udevadm settle
mkfs.ext4 -F -L "${LABEL}" "${partition}"

uuid="$(blkid -s UUID -o value "${partition}")"
mkdir -p "${MOUNTPOINT}"
if ! grep -q "${uuid}" /etc/fstab; then
  echo "UUID=${uuid} ${MOUNTPOINT} ext4 defaults,noatime,nofail 0 2" >> /etc/fstab
fi
mount "${MOUNTPOINT}"
ensure_layout

echo "Formatted ${device} as ${LABEL} and mounted it at ${MOUNTPOINT}."
echo "NFS exports the Kubernetes share to ${EXPORT_CIDR} and the database backups to ${K3S_SERVER_IP}."
echo "no_root_squash is limited to that LAN. Do not forward NFS to the internet."
