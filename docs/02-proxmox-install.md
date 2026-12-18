# Proxmox VE

Install Proxmox VE 9.3 onto the PNY CS900. This erases that disk, including
a Windows 10 Pro installation if Windows is what is on it. Copy off anything
you still need. Unplug other USB disks so the installer cannot be pointed at
them by mistake.

The ISO is `proxmox-ve_9.3-1.iso` from the Proxmox download page. The
published SHA256 for that 9.3-1 image is
`cc4fc97b9ac3a5712ad5b665195753571923a18e11f5c2ebb113fdc29a50bd36`.
Check it before writing the USB stick.

## Installer choices

Boot the USB stick from the HP startup menu (`Esc`, then the USB device).

1. Target disk: the PNY CS900, identified by its model name. Do not select
   the WD Blue.
2. Filesystem: **ext4**. Do not select ZFS. On 16 GiB the ZFS ARC competes
   with the virtual machines, and a single consumer SSD is a poor ZFS pool.
3. Open the disk options and set:
   - `swapsize`: `4`
   - `maxroot`: `64`
   - `minfree`: `16`
   - `hdsize`: the full SSD
   The rest of the disk becomes the `local-lvm` thin pool, which is where
   the virtual-machine disks go. 64 GB of root is enough for the OS, a
   cloud image, and the Proxmox ISO.
4. Country, time zone, and keyboard: yours. The guest cloud-init keyboard
   stays `en-us` unless you change the provider default later.
5. Password and email: choose a password and store it in a password manager.
   This repository never contains it.
6. Management network, as an example to replace with the real LAN:
   - Hostname: `pve.home.arpa`
   - Address: `192.168.1.10/24`
   - Gateway: `192.168.1.1`
   - DNS: `192.168.1.1`

Set the hostname to `pve.home.arpa`. Proxmox uses the short hostname as the
node name, which is `pve` for that FQDN. `proxmox_node_name` has to match
the name in the web UI. If the UI shows something else, put that name in
`terraform.tfvars`.

Reboot, remove the USB stick, and open `https://192.168.1.10:8006`. The
certificate is self-signed.

## No-subscription repository

A fresh install points apt at the enterprise repository, which answers 401
without a subscription key. Proxmox VE 9 uses deb822 source files.

Add the no-subscription repository:

```bash
cat > /etc/apt/sources.list.d/proxmox.sources <<'EOF'
Types: deb
URIs: http://download.proxmox.com/debian/pve
Suites: trixie
Components: pve-no-subscription
Signed-By: /usr/share/keyrings/proxmox-archive-keyring.gpg
EOF
```

Disable the enterprise entry by adding `Enabled: no` to its stanza in
`/etc/apt/sources.list.d/pve-enterprise.sources`. Do the same for
`ceph.sources` if that file exists and you are not running Ceph. This host
does not run Ceph.

```bash
apt update
apt dist-upgrade
reboot
```

Proxmox documents this repository as appropriate for testing and
non-production use. That matches a homelab. The packages are the same ones
that later reach the enterprise repository.

## Storage content types

OpenTofu uploads a cloud image and a cloud-init snippet through the API.

1. Datacenter, Storage, `local`, Edit.
2. Under Content, enable **Import**, **Snippets**, and **ISO**.
3. Leave `local-lvm` as the VM disk datastore. Do not put VM disks on the
   hard disk.

## API token for OpenTofu

Create a dedicated user rather than pasting the root password into a file.

1. Datacenter, Permissions, Users. Add `tofu@pve`.
2. Permissions, Add. Path `/`, user `tofu@pve`, role `Administrator`.
   On a single-user host this is the practical grant. The token can create
   and destroy every guest. Keep it only in `terraform.tfvars`.
3. Open the user, API Tokens, Add. Token ID `homelab`. Uncheck Privilege
   Separation so the token inherits the user's role. Copy the secret once.

The value OpenTofu expects is:

```text
tofu@pve!homelab=<the secret shown once>
```

## Guest agent on the host side

No extra host package is required. Each VM enables the QEMU guest agent in
its hardware config, and cloud-init installs the agent inside the guest.
Proxmox uses that agent for filesystem freeze during snapshot backups.
