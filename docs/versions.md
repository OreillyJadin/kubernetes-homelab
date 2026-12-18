# Pinned versions

Checked against upstream releases on 18 December 2026. Bump a pin in the
manifest that installs it, then re-run `make validate`.

| Component | Version | Where it is pinned |
| --- | --- | --- |
| Proxmox VE | 9.3 (Debian 13, Trixie) | [02-proxmox-install.md](02-proxmox-install.md) |
| Ubuntu guest | 26.04 LTS cloud image | `infra/opentofu/main.tf` |
| OpenTofu provider `bpg/proxmox` | 0.126.0 | `infra/opentofu/versions.tf` |
| K3s | v1.37.4+k3s1 (Kubernetes v1.37.4) | Ansible defaults and `group_vars/all.yml.example` |
| Argo CD chart / app | 10.20.12 / v3.6.6 | `clusters/homelab/bootstrap/install.sh` |
| ingress-nginx chart | 4.15.1 | `clusters/homelab/apps/ingress-nginx.yaml` |
| sealed-secrets chart / app | 2.22.0 / 0.41.2 | `clusters/homelab/apps/sealed-secrets.yaml` |
| kube-prometheus-stack chart | 96.8.1 | `clusters/homelab/apps/kube-prometheus-stack.yaml` |
| csi-driver-nfs chart | 4.13.6 | `clusters/homelab/apps/optional/nfs-csi.yaml` |
| linkding image | 1.47.0 | `apps/base/linkding/deployment.yaml` |
