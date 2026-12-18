# Argo CD

Argo CD chart `10.20.12` (application v3.6.6) is installed into the `argocd`
namespace. The values file turns off Dex, notifications, and Redis HA, sets
memory limits that fit a 4 GiB worker, and serves the UI over plain HTTP
inside the cluster. ingress-nginx publishes it. TLS is not configured. Keep
the UI on the LAN.

```bash
export KUBECONFIG=infra/ansible/.kube/config
chmod +x clusters/homelab/bootstrap/install.sh
./clusters/homelab/bootstrap/install.sh
```

The script is idempotent: `helm upgrade --install`, then the AppProject,
then the root Application. The root Application syncs `clusters/homelab/apps`
from `https://github.com/OreillyJadin/kubernetes-homelab` at `main`.

The repository URL is HTTPS and public, so Argo CD needs no SSH key and no
deploy token. The old Flux install used `ssh://git@github.com/...` and a
`flux-system` secret. That secret is gone with the Flux manifests.

## First login

```bash
kubectl --namespace argocd get secret argocd-initial-admin-secret \
  --output jsonpath='{.data.password}' | base64 --decode
echo
```

The user is `admin`. Change the password in the UI. Argo CD removes the
initial Secret after the password changes. There is no password in git.

After the `ingresses` Application is synced, add a DNS record:

```text
argocd.home.arpa    <ingress external address>
grafana.home.arpa   <same address>
linkding.home.arpa  <same address>
```

Find the address with:

```bash
kubectl --namespace ingress-nginx get service ingress-nginx-controller
```

K3s ServiceLB places that address on a node IP. Use that IP in DNS.

## Sync order

| Wave | Application | Why this wave |
| --- | --- | --- |
| 1 | ingress-nginx, sealed-secrets | Everything else calls them |
| 2 | kube-prometheus-stack, ingresses | Grafana's ingress needs the class |
| 3 | linkding | Sample app, after ingress exists |

The first monitoring sync can fail while the Prometheus admission webhook
finishes installing its certificate. Sync it again. That job is part of the
upstream chart, and a retry is the expected recovery.

## Optional NFS class

`clusters/homelab/apps/optional/nfs-csi.yaml` is not in the root Kustomization.
When `/mnt/bulk/nfs/k8s` is exported and `infrastructure/nfs-csi/values.yaml`
names your Proxmox host, add the file to `clusters/homelab/apps/kustomization.yaml`.
Until then, `local-path` is the only StorageClass, and it is the default.

## Private repository

If you later make the GitHub repository private, create a read-only deploy
token outside this git history, seal it with `kubeseal`, and attach the
resulting Secret to the Applications' `repoURL`. Do not commit the token,
and do not put it in a Helm values file.
