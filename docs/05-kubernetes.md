# Kubernetes

K3s `v1.37.4+k3s1` is installed by Ansible. The server uses the embedded
SQLite datastore. Traefik is disabled in `/etc/rancher/k3s/config.yaml`
because ingress-nginx replaces it. The server is tainted
`node-role.kubernetes.io/control-plane:NoSchedule`.

Agents join with the node token read from the server during the play.
The token is not written to git. Ansible marks the tasks that handle it
`no_log`.

## Inventory

```bash
cd infra/ansible
ansible-galaxy collection install -r requirements.yml
cp inventory/hosts.yml.example inventory/hosts.yml
cp group_vars/all.yml.example group_vars/all.yml
```

Edit both copies if the LAN is not the example `192.168.1.0/24`.
`k3s_tls_san` must include the server's address and any name you will use
for the API. The playbook SSHes in as `ansible_user` and uses sudo.

```bash
ansible-playbook site.yml
```

The playbook is safe to run again. It reinstalls K3s only when
`k3s --version` does not already contain `k3s_version`, and it restarts
K3s when the config file changes.

On the server it also:

- installs `sqlite3`
- mounts `192.168.1.10:/mnt/bulk/backups/k3s` at `/mnt/nfs-backups`
- installs `/usr/local/sbin/backup-k3s-db.sh`
- schedules that script at 03:20 UTC

The data-disk script has to have created that export first. To skip the
mount on a practice run, set `k3s_configure_backup: false` in `group_vars/all.yml`.

## Kubeconfig

The last play writes `infra/ansible/.kube/config` with the server's LAN
address in place of `127.0.0.1`. That directory is gitignored.

```bash
export KUBECONFIG="${PWD}/.kube/config"
kubectl get nodes
```

Expect one control-plane node and two workers, all `Ready`. The server
reports the control-plane taint.

## What you can break on purpose

A worker can be rebuilt from the OpenTofu config and rejoined. The server
cannot. Restoring the server means restoring its VM from the `bulk` storage,
or restoring a SQLite snapshot onto a new server VM that was installed with
the same token and cluster identity. The VM backup is the method this guide
relies on. The SQLite cron is a smaller, more frequent copy of cluster state
only. It does not include `local-path` volumes.
