#!/usr/bin/env bash
# Online backup of the K3s embedded SQLite datastore.
# Install path on the server VM: /usr/local/sbin/backup-k3s-db.sh
# The destination must already be a mounted filesystem. The Ansible play
# mounts the Proxmox NFS export at /mnt/nfs-backups.

set -euo pipefail

dest="${K3S_BACKUP_DIR:-/mnt/nfs-backups}"
src="/var/lib/rancher/k3s/server/db/state.db"
keep="${K3S_BACKUP_KEEP:-7}"

if ! mountpoint -q "${dest}"; then
  echo "Backup destination ${dest} is not a mount point. Refusing to fill the VM disk." >&2
  exit 1
fi

if [[ ! -f "${src}" ]]; then
  echo "K3s datastore ${src} was not found. This script runs on the server VM." >&2
  exit 1
fi

if ! command -v sqlite3 >/dev/null 2>&1; then
  echo "sqlite3 is required so the copy uses the SQLite backup API." >&2
  exit 1
fi

stamp="$(date -u +%Y%m%dT%H%M%SZ)"
sqlite3 "${src}" ".backup '${dest}/state-${stamp}.db'"

mapfile -t stale < <(find "${dest}" -maxdepth 1 -type f -name 'state-*.db' -printf '%T@ %p\n' | sort -nr | awk -v keep="${keep}" 'NR > keep { print $2 }')
if [[ "${#stale[@]}" -gt 0 ]]; then
  rm -f "${stale[@]}"
fi

echo "Wrote ${dest}/state-${stamp}.db"
