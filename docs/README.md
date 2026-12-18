# Install guide

Work through these in order. The addresses in every example are `192.168.1.0/24`
and `home.arpa`. Change them together in `infra/opentofu/terraform.tfvars` and
`infra/ansible/inventory/hosts.yml` so the host, the VMs, and DNS agree.

| Step | Guide |
| --- | --- |
| 1 | [BIOS](01-bios.md) |
| 2 | [Proxmox VE](02-proxmox-install.md) |
| 3 | [1 TB data disk](03-data-disk.md) |
| 4 | [Virtual machines](04-virtual-machines.md) |
| 5 | [K3s](05-kubernetes.md) |
| 6 | [Argo CD](06-argocd.md) |
| 7 | [Storage and backups](07-storage-and-backups.md) |

The picture of how the pieces fit is in [architecture](architecture.md).
Pinned versions are in [versions](versions.md).
