# Virtual machines

OpenTofu (the `bpg/proxmox` provider) downloads the Ubuntu 26.04 LTS cloud
image, builds a stopped template, and clones three K3s guests. Cloud-init
creates the user, installs the QEMU guest agent, and applies the static
address. There is no password. The SSH public key is the only login.

## Budget

| Guest | VMID | vCPU | RAM | Root disk | Example address |
| --- | --- | --- | --- | --- | --- |
| `ubuntu-2604-cloudinit` | 800 | 2 | stopped | 8 GB | DHCP, never booted |
| `k3s-server` | 801 | 2 | 3072 MiB | 32 GB | 192.168.1.21 |
| `k3s-worker-01` | 802 | 2 | 4096 MiB | 40 GB | 192.168.1.22 |
| `k3s-worker-02` | 803 | 2 | 4096 MiB | 40 GB | 192.168.1.23 |

The three running guests take 6 vCPU and 11264 MiB. The host keeps about
5 GiB and the other 6 threads for Proxmox, NFS, and backups. CPU type is
`host` because this node never live-migrates. Disks are raw on `local-lvm`,
with discard and SSD emulation, so TRIM reaches the CS900.

The balloon device is enabled with its floor equal to the assigned RAM.
Proxmox can see guest memory use. It is not allowed to shrink a guest below
the budget and push K3s into an OOM kill.

`k3s-server` is ordered to start first, with a 30 second delay before the
workers. All three start on host boot.

## Apply

From a workstation that can reach port 8006:

```bash
cd infra/opentofu
cp terraform.tfvars.example terraform.tfvars
# Edit the endpoint, the API token, the SSH public key, and the addresses.
tofu init
tofu plan
tofu apply
```

`terraform.tfvars` is gitignored. `tofu init` writes
`.terraform.lock.hcl`, which is committed so the provider does not float.

The apply waits until the guest agent reports an address inside `lan_cidr`.
That takes a few minutes on the first boot while cloud-init installs
packages. If it times out, open the VM console and read
`/var/log/cloud-init.log`. The serial port is attached for the same log.

Confirm SSH as the cloud-init user:

```bash
ssh jadin@192.168.1.21
```

The same key and user are what Ansible uses.
