# Platform manifests

Helm value files and a small Kustomize bundle. Argo CD Applications in
`clusters/homelab/apps` point here. Versions are pinned on those Applications.

| Path | What it installs | Synced by default |
| --- | --- | --- |
| `ingress-nginx/` | ingress-nginx | yes |
| `sealed-secrets/` | Sealed Secrets controller | yes |
| `kube-prometheus-stack/` | Prometheus, Alertmanager, Grafana | yes |
| `ingresses/` | Ingress for the Argo CD server | yes |
| `nfs-csi/` | NFS CSI and the `nfs-bulk` class | no, see the README there |

No Secret values, tokens, or hostnames from outside this homelab are stored
in these files. `home.arpa` and `192.168.1.0/24` are documented examples.
