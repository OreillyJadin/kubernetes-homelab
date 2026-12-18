# Architecture

One HP EliteDesk 800 G6 Small Form Factor runs Proxmox VE. Proxmox runs three
K3s virtual machines. Argo CD on that cluster syncs this repository.

```mermaid
flowchart TB
  subgraph desk [HP EliteDesk 800 G6 SFF]
    pve[Proxmox VE 9.3]
    ssd[(PNY CS900 500 GB SSD)]
    hdd[(WD Blue WD10EZEX 1 TB)]
    subgraph k3s [K3s]
      server[k3s-server]
      w1[k3s-worker-01]
      w2[k3s-worker-02]
    end
  end
  git[github.com/OreillyJadin/kubernetes-homelab]
  pve --> ssd
  pve --> hdd
  pve --> k3s
  server --> w1
  server --> w2
  git --> argo[Argo CD]
  argo --> ingress[ingress-nginx]
  argo --> sealed[Sealed Secrets]
  argo --> mon[kube-prometheus-stack]
  argo --> app[linkding]
```

## Why this shape

The machine has 16 GiB of RAM and a 260 W supply. A three-server etcd
cluster, Longhorn, and a full Prometheus retention window do not fit. The
layout is therefore:

- One K3s server and two agents. The server is tainted so workloads stay on
  the agents. The server is a single point of failure. Nightly VM backups are
  the recovery path.
- K3s uses its embedded SQLite datastore (Kine), not an external etcd.
- Traefik is disabled. ingress-nginx is the only ingress controller.
- Argo CD runs as a single replica set, without Dex or the notifications
  controller.
- Prometheus stores metrics on `local-path` (the SSD, via the worker disk).
  The 1 TB hard disk holds Proxmox backups, SQLite snapshots, and an optional
  NFS class for bulk data.

## Network

Example only. Replace it with the real LAN.

| Host | Address | Role |
| --- | --- | --- |
| Gateway and DNS | 192.168.1.1 | router |
| `pve.home.arpa` | 192.168.1.10 | Proxmox, NFS server |
| `k3s-server` | 192.168.1.21 | API server |
| `k3s-worker-01` | 192.168.1.22 | workloads |
| `k3s-worker-02` | 192.168.1.23 | workloads |

Cluster CIDR `10.42.0.0/16`. Service CIDR `10.43.0.0/16`. The VMs share
`vmbr0` on the onboard Intel I219-LM NIC, so pod traffic stays on one L2
bridge. Flannel VXLAN (UDP 8472) and the API (TCP 6443) must be allowed
between the three guests. The Proxmox firewall is left disabled at the
datacenter unless those ports are added.

DNS names used by Ingress are `argocd.home.arpa`, `grafana.home.arpa`, and
`linkding.home.arpa`. `home.arpa` is the RFC 8375 name for a home network.
Create the records on the LAN DNS server, or in the hosts file of a client,
pointing at the ingress Service's external address.

## What GitOps owns

`clusters/homelab/bootstrap/install.sh` installs Argo CD with Helm and
applies the root Application once. After that, Argo CD reconciles
`clusters/homelab/apps`. That directory is the app-of-apps: ingress,
Sealed Secrets, monitoring, the Argo CD ingress, and Linkding.

Argo CD does not manage its own Helm release. Upgrades are a second run of
the install script with the chart version bumped. That avoids a loop where
the root app tries to delete the server it is running on.
