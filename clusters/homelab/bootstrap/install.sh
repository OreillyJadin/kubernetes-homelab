#!/usr/bin/env bash
# Install Argo CD from the pinned chart, then apply the AppProject and root Application.
# Usage, from a checkout, with KUBECONFIG pointing at the cluster:
#   clusters/homelab/bootstrap/install.sh

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"
cd "${repo_root}"

if [[ -z "${KUBECONFIG:-}" ]]; then
  echo "Set KUBECONFIG to the kubeconfig written by the Ansible playbook." >&2
  exit 1
fi

helm repo add argo https://argoproj.github.io/argo-helm
helm repo update argo
helm upgrade --install argocd argo/argo-cd \
  --namespace argocd \
  --create-namespace \
  --version 10.20.12 \
  --values "${repo_root}/clusters/homelab/bootstrap/values.yaml" \
  --wait \
  --timeout 10m

# The project has to exist before the root Application references it.
kubectl apply --filename "${repo_root}/clusters/homelab/apps/project.yaml"
kubectl apply --filename "${repo_root}/clusters/homelab/bootstrap/root-app.yaml"

kubectl --namespace argocd rollout status statefulset/argocd-application-controller --timeout=180s
kubectl --namespace argocd rollout status deployment/argocd-server --timeout=180s

echo
echo "Argo CD is installed. The initial admin password is in the cluster, not in git:"
echo "  kubectl --namespace argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 --decode; echo"
echo "The UI is served at http://argocd.home.arpa after the ingress Application syncs."
echo "Log in as admin and change the password. Argo CD then deletes the initial Secret."
