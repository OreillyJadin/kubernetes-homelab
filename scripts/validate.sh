#!/usr/bin/env bash
# Lint and render everything that can be checked without a live cluster.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${repo_root}"

export PATH="${HOME}/.local/bin:${PATH}"

need() {
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "Missing required command: $1" >&2
    exit 1
  fi
}

need yamllint
need kustomize
need kubeconform
need helm
need tofu
need shellcheck
need ansible-lint
need ansible-playbook

echo "== yamllint =="
yamllint .

echo "== shellcheck =="
while IFS= read -r script; do
  shellcheck "${script}"
done < <(find . -name '*.sh' -not -path './.git/*')

echo "== kustomize and kubeconform =="
kubeconform_version="1.37.0"
while IFS= read -r manifest; do
  dir="$(dirname "${manifest}")"
  echo "-- ${dir}"
  rendered="$(mktemp --suffix=.yaml)"
  kustomize build "${dir}" > "${rendered}"
  kubeconform \
    -kubernetes-version "${kubeconform_version}" \
    -ignore-missing-schemas \
    -skip CustomResourceDefinition \
    -strict \
    -summary \
    "${rendered}"
  rm -f "${rendered}"
done < <(find . -name kustomization.yaml -not -path './.git/*' | sort)

echo "== helm template =="
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx >/dev/null
helm repo add sealed-secrets https://bitnami.github.io/sealed-secrets >/dev/null
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts >/dev/null
helm repo add argo https://argoproj.github.io/argo-helm >/dev/null
helm repo add csi-driver-nfs https://kubernetes-csi.github.io/csi-driver-nfs >/dev/null
helm repo update >/dev/null

render_chart() {
  local release="$1"
  local chart="$2"
  local version="$3"
  local namespace="$4"
  local values="$5"
  local rendered
  rendered="$(mktemp --suffix=.yaml)"
  helm template "${release}" "${chart}" \
    --version "${version}" \
    --namespace "${namespace}" \
    --values "${values}" > "${rendered}"
  kubeconform \
    -kubernetes-version "${kubeconform_version}" \
    -ignore-missing-schemas \
    -skip CustomResourceDefinition \
    -strict \
    -summary \
    "${rendered}"
  rm -f "${rendered}"
}

render_chart ingress-nginx ingress-nginx/ingress-nginx 4.15.1 ingress-nginx infrastructure/ingress-nginx/values.yaml
render_chart sealed-secrets sealed-secrets/sealed-secrets 2.22.0 sealed-secrets infrastructure/sealed-secrets/values.yaml
render_chart kube-prometheus-stack prometheus-community/kube-prometheus-stack 96.8.1 monitoring infrastructure/kube-prometheus-stack/values.yaml
render_chart argocd argo/argo-cd 10.20.12 argocd clusters/homelab/bootstrap/values.yaml
render_chart csi-driver-nfs csi-driver-nfs/csi-driver-nfs 4.13.6 kube-system infrastructure/nfs-csi/values.yaml

echo "== opentofu =="
(
  cd infra/opentofu
  tofu fmt -check -recursive
  tofu init -backend=false -input=false
  tofu validate
)

echo "== ansible =="
ansible-galaxy collection install --force -r infra/ansible/requirements.yml
work="$(mktemp -d)"
mkdir -p "${work}/scripts"
cp -a infra/ansible/. "${work}/ansible/"
cp infra/scripts/backup-k3s-db.sh "${work}/scripts/backup-k3s-db.sh"
cp "${work}/ansible/inventory/hosts.yml.example" "${work}/ansible/inventory/hosts.yml"
cp "${work}/ansible/group_vars/all.yml.example" "${work}/ansible/group_vars/all.yml"
# Give ansible-lint a project root so it does not walk up to /.
git -C "${work}" init -q
(
  cd "${work}/ansible"
  ansible-playbook site.yml --syntax-check
  ansible-lint
)
rm -rf "${work}"

echo "Validation passed."
