# OpenTofu

Provider `bpg/proxmox` 0.126.0. State stays on the workstation.
`.terraform/` and `*.tfstate` are gitignored. `.terraform.lock.hcl` is not,
once `tofu init` has written it.

`terraform.tfvars.example` is the resource budget for this machine. Copy it
to `terraform.tfvars` and replace the endpoint, the API token, and the SSH
public key. A token looks like `tofu@pve!homelab=<secret>`.

Before the first apply, the `local` storage in Proxmox must allow content
types Import and Snippets. `local-lvm` holds the VM disks. Both steps are in
`docs/02-proxmox-install.md`.

```bash
tofu init
tofu plan
tofu apply
```

The template VM is VMID 800 and is left stopped. The three K3s guests are
full clones with their own cloud-init addresses. `user_data_file_id` and
`user_account` cannot be set together in this provider, so the SSH user lives
in `cloud-init/user-data.yaml.tftpl` and the IP address lives in the
`initialization` block.
