variable "proxmox_endpoint" {
  description = "Proxmox API URL, including the port and trailing slash. Example: https://192.168.1.10:8006/api2/json"
  type        = string
}

variable "proxmox_api_token" {
  description = "API token in the form user@realm!tokenid=secret. Keep this in terraform.tfvars, which is gitignored."
  type        = string
  sensitive   = true
}

variable "proxmox_tls_insecure" {
  description = "Skip TLS verification for the Proxmox API. The installer uses a self-signed certificate."
  type        = bool
  default     = true
}

variable "proxmox_node_name" {
  description = "Proxmox node name shown in the web UI. A default install names the node pve."
  type        = string
  default     = "pve"
}

variable "vm_datastore" {
  description = "Datastore for VM disks and the cloud-init drive. local-lvm is the SSD thin pool."
  type        = string
  default     = "local-lvm"
}

variable "snippet_datastore" {
  description = "Datastore that is allowed to store snippets. Enable Snippets on local."
  type        = string
  default     = "local"
}

variable "import_datastore" {
  description = "Datastore that is allowed to store import images. Enable Import on local."
  type        = string
  default     = "local"
}

variable "bridge" {
  description = "Linux bridge the VM NICs attach to."
  type        = string
  default     = "vmbr0"
}

variable "lan_cidr" {
  description = "IPv4 LAN CIDR. OpenTofu waits until the guest agent reports an address in this range."
  type        = string
  default     = "192.168.1.0/24"
}

variable "ipv4_gateway" {
  description = "IPv4 default gateway for the virtual machines."
  type        = string
}

variable "dns_servers" {
  description = "DNS servers written into cloud-init."
  type        = list(string)
}

variable "dns_domain" {
  description = "DNS search domain. home.arpa is the special-use domain for home networks (RFC 8375)."
  type        = string
  default     = "home.arpa"
}

variable "vm_user" {
  description = "Unprivileged sudo user created by cloud-init. Authentication is SSH key only."
  type        = string
  default     = "jadin"
}

variable "ssh_public_key" {
  description = "OpenSSH public key installed for vm_user. A private key never belongs in this repository."
  type        = string
}

variable "template_vm_id" {
  description = "VMID of the stopped Ubuntu cloud-init template."
  type        = number
  default     = 800
}

variable "k3s_nodes" {
  description = "K3s virtual machines. Map keys are the VM and host names."
  type = map(object({
    vm_id         = number
    cores         = number
    memory_mb     = number
    disk_gb       = number
    ipv4_address  = string
    startup_order = string
    role          = string
  }))
}
