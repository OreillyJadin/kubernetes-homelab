# BIOS

The machine is an HP EliteDesk 800 G6 Small Form Factor, part number
`537G4US#ABA`, with an Intel Core i5-10500. Proxmox needs hardware
virtualization, AHCI, and a predictable boot order. Do this before wiping
Windows, while a BIOS update from HP can still be applied from the existing
install if you want one. A BIOS update is optional.

## Enter Computer Setup

1. Connect a display and a keyboard.
2. Power on and press `Esc` until the startup menu appears.
3. Press `F10` for Computer Setup.

## Required settings

On the 800 G6 these items are in the following menus. A later BIOS revision
can move a label by one level. The setting name is what matters.

1. **Virtualization.** Advanced, System Options.
   - Virtualization Technology (VTx): Enable.
   - Virtualization Technology Directed I/O (VTd): Enable.
   - Leave Hyper-Threading enabled. The i5-10500 should present 6 cores and
     12 threads to Proxmox.
2. **SATA mode.** Advanced, System Options, or Storage Options, depending on
   the BIOS revision. Set SATA emulation to AHCI. Intel RST is the wrong mode
   for Proxmox on this board.
3. **Boot mode.** Advanced, Boot Options.
   - Boot Mode: UEFI.
   - Disable Fast Boot so USB install media and `F10` are detected reliably.
   - Enable USB storage boot.
4. **Secure Boot.** Security, Secure Boot Configuration. Disable Secure Boot
   for the install. Proxmox VE 9 ships a signed shim and Secure Boot can be
   turned back on later. Leaving it on during the first boot is a common
   cause of the firmware rejecting the installer.
5. **Power restoration.** Advanced, Power Management Options. Set After Power
   Loss to Power On so the host returns after an outage. The virtual machines
   are marked to start with the host.

## Disks to expect

- The PNY CS900 500 GB SATA SSD is the install target.
- The WD Blue 1 TB (`WD10EZEX`) must not be selected as the Proxmox disk.
  It is formatted later.
- M.2 slots SSD1 and SSD2 are empty. Leave them empty. A later NVMe can
  become a second Proxmox datastore for virtual-machine disks. This guide
  does not use them.
- Four DDR4 DIMM slots are present. The i5-10500's official memory speed is
  DDR4-2666. 16 GB is installed today. Note which slots are populated before
  buying more memory. Do not pull DIMMs as part of this install.
- The supply is a 260 W 80 Plus Platinum unit. Do not add a discrete GPU.

Save changes and exit. The machine will reboot.
