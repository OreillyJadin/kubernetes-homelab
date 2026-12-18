# Storage and backups

## Two speeds of disk

| Data | Where it lives | Why |
| --- | --- | --- |
| Proxmox OS and VM disks | PNY CS900, `local` and `local-lvm` | The guests need the SSD |
| Linkding and Prometheus | `local-path` on a worker VM disk | Small, random, worth the SSD |
| VM backups | WD Blue, storage `bulk` | Large, sequential, replaceable |
| K3s SQLite snapshots | WD Blue, NFS to the server only | A second copy of cluster state |
| Bulk ReadWriteMany | WD Blue, optional `nfs-bulk` class | Media and exports, not databases |

`local-path` volumes are tied to the node where the pod was scheduled, and
they are ReadWriteOnce. Linkding stays at one replica for that reason. A
vzdump of all three VMs captures those volumes because they are files on the
virtual disks. A backup of only the server VM does not capture a volume that
landed on a worker.

## Proxmox backup job

In the web UI: Datacenter, Backup, Add.

- Storage: `bulk`
- Schedule: daily, 02:30
- Selection: VMIDs 801, 802, and 803
- Mode: Snapshot
- Compression: ZSTD
- Retention: keep last 3

Snapshot mode asks the guest agent to freeze the filesystems. The agent is
installed by cloud-init and enabled in the OpenTofu config. Three compressed
VM backups of this size fit in a small slice of the 1 TB disk. Raise
retention only after you have seen a week of real backup sizes.

The stopped template, VMID 800, can be rebuilt by `tofu apply`. It does not
need a backup seat.

## SQLite snapshot

`/usr/local/sbin/backup-k3s-db.sh` on the server uses `sqlite3 .backup`,
which is a consistent copy while K3s is running. A plain `cp` of `state.db`
is not. The script refuses to run when `/mnt/nfs-backups` is not a mount, so
a forgotten NFS mount cannot fill the VM disk. It keeps 7 files.

Cron is 03:20. That is after the 02:30 vzdump so the two jobs are not
copying the same disk at once.

## Restore, in the order you would actually do it

1. SSD failure, hard disk intact. Install Proxmox on a replacement SSD using
   the same hostname and management address. Add the existing ext4 filesystem
   at `/mnt/bulk` by UUID. Do not run the format path of the data-disk script.
   Reattach `bulk` with `pvesm add dir`. Restore the three VMs from the latest
   vzdump onto `local-lvm`. Start the server, then the workers.
2. Want cluster state without restoring a whole VM. Stop K3s on a replacement
   server and replace `/var/lib/rancher/k3s/server/db/state.db` with a snapshot
   from `/mnt/bulk/backups/k3s`. This is a last resort. The VM restore keeps
   certificates and `local-path` data together. A lone SQLite file does not.
3. Hard-disk failure. The cluster keeps running. Backups and anything that
   was only on `nfs-bulk` are gone. That is the gap an offsite copy closes.

## Secrets

Sealed Secrets stores its private key in the `sealed-secrets` namespace.
The server VM backup contains it, because the key lives in etcd's stand-in,
the SQLite file on that VM. After a restore, sealed objects decrypt again.
After a cluster rebuilt without that key, they do not. Treat a fresh cluster
as a new sealing key and re-seal.
