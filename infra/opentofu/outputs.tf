output "k3s_nodes" {
  description = "VMIDs and static addresses. Use these when copying the Ansible inventory example."
  value = {
    for name, node in var.k3s_nodes : name => {
      vm_id   = node.vm_id
      address = node.ipv4_address
      role    = node.role
    }
  }
}

output "template_vm_id" {
  description = "Stopped cloud-image template VMID."
  value       = proxmox_virtual_environment_vm.template.vm_id
}
