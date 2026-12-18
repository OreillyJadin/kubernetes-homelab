# Ansible

`site.yml` prepares packages, installs the K3s server, reads the node token
from that server, joins the agents, and writes a kubeconfig to `.kube/config`.

```bash
ansible-galaxy collection install -r requirements.yml
cp inventory/hosts.yml.example inventory/hosts.yml
cp group_vars/all.yml.example group_vars/all.yml
ansible-playbook site.yml
```

`requirements.yml` pulls in `ansible.posix` for the NFS mount task.

Role defaults match the example group_vars, so a forgotten copy still targets
the documented lab network. Change the copy, not the defaults, when your LAN
is different. Do not put a token or a password in group_vars. The join token
is slurped from `/var/lib/rancher/k3s/server/node-token` during the run.

The server config disables Traefik and taints the control plane. Agent config
contains the token and is written with `no_log` so the play output does not
record it.
