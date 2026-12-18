# Kubernetes homelab

Proxmox VE, K3s, and Argo CD for one HP EliteDesk 800 G6 Small Form Factor.
The GitOps source is this repository:
`https://github.com/OreillyJadin/kubernetes-homelab`.

## Hardware

| Part | What is installed |
| --- | --- |
| Host | HP EliteDesk 800 G6 SFF, `537G4US#ABA` |
| CPU | Intel Core i5-10500, 6 cores / 12 threads |
| Memory | 16 GB DDR4 across 4 slots. Official speed for this CPU is DDR4-2666 |
| Power | 260 W 80 Plus Platinum. No discrete GPU |
| Boot disk | PNY CS900 500 GB SATA SSD. Proxmox and VM disks |
| Data disk | WD Blue 1 TB 3.5 inch, `WD10EZEX`. Backups and bulk NFS |
| Later | Two empty M.2 NVMe slots, SSD1 and SSD2 |

Windows 10 Pro is replaced by Proxmox VE 9.3. The install guide says which
disk that erases.

## Resource budget

The three running guests take 6 of 12 threads and 11 GiB of 16 GiB. The host
keeps about 5 GiB and 6 threads for Proxmox, NFS, and backups. The cloud
image template stays stopped.

| Guest | vCPU | RAM | Disk | Job |
| --- | --- | --- | --- | --- |
| Proxmox host | 6 threads left | ~5 GiB left | SSD root, HDD for backups | Hypervisor, NFS, vzdump |
| `k3s-server` | 2 | 3072 MiB | 32 GB | API and SQLite. Tainted, no workloads |
| `k3s-worker-01` | 2 | 4096 MiB | 40 GB | Ingress, Argo CD, apps |
| `k3s-worker-02` | 2 | 4096 MiB | 40 GB | Monitoring and apps |

VM disks are thin-provisioned on `local-lvm` on the SSD. The hard disk is
ext4, not ZFS. ZFS on 16 GB would spend RAM the guests need.

## How it is wired

```mermaid
flowchart LR
  tofu[OpenTofu] --> pve[Proxmox VE]
  ansible[Ansible] --> k3s[K3s]
  pve --> k3s
  k3s --> argo[Argo CD]
  git[This repository] --> argo
  argo --> platform[ingress, secrets, monitoring, linkding]
```

K3s is one server plus two agents. Argo CD runs an app-of-apps from
`clusters/homelab/apps` and tracks `main`. Traefik is off. ingress-nginx is
the ingress controller. Sealed Secrets is the secrets controller. Prometheus
is sized for a couple of days of metrics. Linkding is the sample app, kept
from the original tree and published at `linkding.home.arpa`.

`home.arpa` and `192.168.1.0/24` are examples. Nothing in git is a password,
an API token, or a kubeconfig.

## Repository

| Path | Contents |
| --- | --- |
| `docs/` | BIOS, Proxmox, the data disk, VMs, K3s, Argo CD, backups |
| `infra/opentofu/` | VM provisioning. Copy `terraform.tfvars.example` |
| `infra/ansible/` | K3s install. Copy the inventory and group_vars examples |
| `infra/scripts/` | Data-disk setup and the SQLite backup |
| `clusters/homelab/` | Argo CD install values, root app, app-of-apps |
| `infrastructure/` | Helm values for the platform charts |
| `apps/` | Linkding base and the homelab overlay |

## Quickstart

The long form is [docs/README.md](docs/README.md). The short form, once the
LAN addresses in the examples match your network:

1. Set the BIOS, install Proxmox VE 9.3 on the CS900, and switch apt to the no-subscription repository.
2. `sudo CONFIRM_DEVICE=/dev/sdX infra/scripts/prepare-data-disk.sh` after the script has shown you the WD Blue.
3. `cd infra/opentofu && cp terraform.tfvars.example terraform.tfvars`, edit it, `tofu init && tofu apply`.
4. `cd infra/ansible`, install the Ansible collection from `requirements.yml`, copy the two example files, and run `ansible-playbook site.yml`.
5. `export KUBECONFIG=infra/ansible/.kube/config` and run `clusters/homelab/bootstrap/install.sh`.
6. Point `argocd.home.arpa`, `grafana.home.arpa`, and `linkding.home.arpa` at the ingress address.

## Check the tree

`make validate` runs yamllint, Kustomize, kubeconform, Helm template,
OpenTofu validate, ShellCheck, and ansible-lint. It needs network access the
first time so Helm and OpenTofu can download providers and charts.

Pinned versions are listed in [docs/versions.md](docs/versions.md).
