resource "proxmox_download_file" "ubuntu_2604" {
  content_type = "import"
  datastore_id = var.import_datastore
  node_name    = var.proxmox_node_name
  url          = "https://cloud-images.ubuntu.com/releases/26.04/release/ubuntu-26.04-server-cloudimg-amd64.img"
  # The published .img is a qcow2. The extension tells Proxmox how to import it.
  file_name = "ubuntu-26.04-server-cloudimg-amd64.qcow2"
}

resource "proxmox_virtual_environment_file" "user_data" {
  content_type = "snippets"
  datastore_id = var.snippet_datastore
  node_name    = var.proxmox_node_name

  source_raw {
    data = templatefile("${path.module}/cloud-init/user-data.yaml.tftpl", {
      vm_user        = var.vm_user
      ssh_public_key = trimspace(var.ssh_public_key)
    })
    file_name = "k3s-user-data.yaml"
  }
}

resource "proxmox_virtual_environment_vm" "template" {
  name      = "ubuntu-2604-cloudinit"
  node_name = var.proxmox_node_name
  vm_id     = var.template_vm_id
  template  = true
  started   = false
  on_boot   = false

  description = "Ubuntu 26.04 cloud image template for the K3s nodes. Left stopped."
  tags        = ["template", "homelab"]

  machine       = "q35"
  bios          = "seabios"
  scsi_hardware = "virtio-scsi-pci"

  operating_system {
    type = "l26"
  }

  cpu {
    cores   = 2
    sockets = 1
    type    = "host"
  }

  memory {
    dedicated = 2048
    floating  = 2048
  }

  agent {
    enabled = true
    wait_for_ip {
      disabled = true
    }
  }

  disk {
    datastore_id = var.vm_datastore
    import_from  = proxmox_download_file.ubuntu_2604.id
    interface    = "scsi0"
    size         = 8
    file_format  = "raw"
    iothread     = true
    discard      = "on"
    ssd          = true
  }

  network_device {
    bridge = var.bridge
    model  = "virtio"
  }

  serial_device {}

  initialization {
    datastore_id = var.vm_datastore
    interface    = "ide2"

    dns {
      domain  = var.dns_domain
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    user_data_file_id = proxmox_virtual_environment_file.user_data.id
  }
}

resource "proxmox_virtual_environment_vm" "k3s" {
  for_each = var.k3s_nodes

  name        = each.key
  node_name   = var.proxmox_node_name
  vm_id       = each.value.vm_id
  description = "K3s ${each.value.role} managed by OpenTofu"
  tags        = ["k3s", "homelab", each.value.role]

  started = true
  on_boot = true

  clone {
    vm_id = proxmox_virtual_environment_vm.template.vm_id
    full  = true
  }

  machine       = "q35"
  scsi_hardware = "virtio-scsi-pci"

  operating_system {
    type = "l26"
  }

  # host exposes the i5-10500's features. This cluster never live-migrates.
  cpu {
    cores   = each.value.cores
    sockets = 1
    type    = "host"
  }

  # floating equal to dedicated enables the balloon device without giving
  # Proxmox permission to shrink the guest below its budget.
  memory {
    dedicated = each.value.memory_mb
    floating  = each.value.memory_mb
  }

  agent {
    enabled = true
    timeout = "15m"
    trim    = true

    wait_for_ip {
      ipv4  = true
      cidrs = [var.lan_cidr]
    }
  }

  # Same SCSI slot as the clone, with a larger size, so OpenTofu resizes the root disk.
  disk {
    datastore_id = var.vm_datastore
    interface    = "scsi0"
    size         = each.value.disk_gb
    file_format  = "raw"
    iothread     = true
    discard      = "on"
    ssd          = true
  }

  network_device {
    bridge = var.bridge
    model  = "virtio"
  }

  serial_device {}

  initialization {
    datastore_id = var.vm_datastore
    interface    = "ide2"

    dns {
      domain  = var.dns_domain
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = each.value.ipv4_address
        gateway = var.ipv4_gateway
      }
    }

    user_data_file_id = proxmox_virtual_environment_file.user_data.id
  }

  startup {
    order    = each.value.startup_order
    up_delay = each.value.role == "server" ? "30" : "0"
  }
}
