# Data disk

The WD Blue `WD10EZEX` is a 7200 RPM 1 TB SATA disk. It is the right place
for backups and for files that are large and read mostly in order. It is the
wrong place for the Proxmox root filesystem, for etcd or SQLite, and for
Prometheus. Those stay on the SSD.

The script `infra/scripts/prepare-data-disk.sh` refuses to touch a disk
unless all of the following are true:

- It is running as root on the Proxmox host.
- Exactly one disk reports the model `WD10EZEX`.
- That disk is about 1 TB, has no partitions, and has no filesystem signature.
- It is not the disk that holds `/`.
- `CONFIRM_DEVICE` is set to the device the script just detected.

Run it from a checkout on the host, or copy the script up and run it there.

```bash
chmod +x infra/scripts/prepare-data-disk.sh
sudo ./infra/scripts/prepare-data-disk.sh
```

The first run prints the device, for example `/dev/sdb`, and exits. Read
`lsblk` and confirm that device is the WD Blue. Then:

```bash
sudo CONFIRM_DEVICE=/dev/sdb \
  EXPORT_CIDR=192.168.1.0/24 \
  K3S_SERVER_IP=192.168.1.21 \
  ./infra/scripts/prepare-data-disk.sh
```

Use the CIDR and server address from your `terraform.tfvars`. The defaults
match the examples in this repository.

## Layout

| Path | Use |
| --- | --- |
| `/mnt/bulk/backups/vzdump` | Proxmox backup storage named `bulk` |
| `/mnt/bulk/backups/k3s` | SQLite snapshots from the K3s server only |
| `/mnt/bulk/nfs/k8s` | NFS export for the optional `nfs-bulk` StorageClass |

The filesystem is ext4, mounted by UUID with `noatime,nofail`. `nofail` lets
the host boot when the disk is missing instead of dropping to an emergency
shell.

## NFS

Two exports are written to `/etc/exports.d/homelab.exports`:

- `/mnt/bulk/nfs/k8s` to `EXPORT_CIDR`
- `/mnt/bulk/backups/k3s` to `K3S_SERVER_IP` only

Both use `no_root_squash` so the CSI plugin and the backup script can write
as root. That is acceptable on a home LAN and unacceptable on any interface
that faces the internet. Do not forward TCP 2049.

A second run, after the disk is mounted and labeled `bulk`, does not format
anything. It refreshes directories, the export file, and the `bulk` storage
definition.

## What this backup does not cover

The SSD and the hard disk are in the same chassis. A vzdump on the WD Blue
survives an SSD failure. It does not survive a dead power supply, a fire, or
someone walking off with the machine. Copying `bulk` to a disk that leaves
the house is the next step, and it is not automated here because it needs a
destination you choose.
