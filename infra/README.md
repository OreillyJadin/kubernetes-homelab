# Infrastructure automation

OpenTofu creates the guests. Ansible installs K3s on them. Shell scripts
prepare the 1 TB disk and snapshot the K3s database.

Copy the example files before you apply anything:

```bash
cp infra/opentofu/terraform.tfvars.example infra/opentofu/terraform.tfvars
cp infra/ansible/inventory/hosts.yml.example infra/ansible/inventory/hosts.yml
cp infra/ansible/group_vars/all.yml.example infra/ansible/group_vars/all.yml
```

Those three copies are gitignored. The OpenTofu copy holds the Proxmox API
token. The Ansible copies hold LAN addresses. The node token and the
kubeconfig are created at runtime and are also gitignored.

Details are in `docs/03-data-disk.md`, `docs/04-virtual-machines.md`, and
`docs/05-kubernetes.md`.
