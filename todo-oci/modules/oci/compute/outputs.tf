output "master_public_ip" {
  description = "Public IP of Master Node"
  value       = oci_core_instance.master.public_ip
}

output "master_private_ip" {
  description = "Private IP of Master Node"
  value       = oci_core_instance.master.private_ip
}

output "infra_public_ip" {
  description = "Public IP of Infra Node"
  value       = oci_core_instance.infra.public_ip
}

output "infra_private_ip" {
  description = "Private IP of Infra Node"
  value       = oci_core_instance.infra.private_ip
}

output "worker_public_ips" {
  description = "List of Public IPs of Worker Nodes"
  value       = oci_core_instance.workers[*].public_ip
}

output "worker_private_ips" {
  description = "List of Private IPs of Worker Nodes"
  value       = oci_core_instance.workers[*].private_ip
}
