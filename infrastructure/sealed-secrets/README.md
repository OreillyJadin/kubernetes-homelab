# Sealed Secrets

The controller is the secrets path for this cluster. It needs no cloud
account. External Secrets and SOPS are reasonable later if a secret store
outside the cluster becomes worth running. They are not installed here.

The controller generates its own key pair on first start. Back up that key
with the server VM (Proxmox vzdump includes it). A sealed object can only be
decrypted by the private key in this cluster.

```bash
kubectl --namespace sealed-secrets \
  label secret sealed-secrets-controller sealedsecrets.bitnami.com/sealed-secrets-key=active

kubeseal --fetch-cert \
  --controller-name sealed-secrets-controller \
  --controller-namespace sealed-secrets \
  > /tmp/homelab-sealed-cert.pem

kubectl create secret generic example-placeholder \
  --namespace linkding \
  --from-literal=placeholder="${PLACEHOLDER}" \
  --dry-run=client \
  --output yaml \
  | kubeseal --format yaml --cert /tmp/homelab-sealed-cert.pem \
  > apps/homelab/linkding/example-sealed-secret.yaml
```

Commit the `SealedSecret` only. `secret.example.yaml` shows the unsealed
shape and is not part of a Kustomization.

Chart: `sealed-secrets` 2.22.0 (app 0.41.2) from
`https://bitnami.github.io/sealed-secrets`.
