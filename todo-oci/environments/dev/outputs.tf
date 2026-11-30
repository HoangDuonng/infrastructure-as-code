output "master_public_ip" {
  description = "Public IP of Master Node"
  value       = module.compute.master_public_ip
}

output "infra_public_ip" {
  description = "Public IP of Infra Node"
  value       = module.compute.infra_public_ip
}

output "worker_public_ips" {
  description = "Public IPs of Worker Nodes"
  value       = module.compute.worker_public_ips
}

output "mysql_private_ip" {
  description = "Private IP of OCI MySQL Database Service"
  value       = var.enable_mysql_service ? module.mysql[0].ip_address : null
}

output "ocir_namespace" {
  description = "OCIR Tenancy Namespace"
  value       = module.ocir.namespace
}

output "ocir_repositories" {
  description = "OCIR container repository names"
  value       = module.ocir.repository_names
}

output "ssh_commands" {
  description = "SSH Commands to connect to instances"
  value = {
    master  = "ssh -i ../../../../Key/id_rsa ubuntu@${module.compute.master_public_ip}"
    infra   = "ssh -i ../../../../Key/id_rsa ubuntu@${module.compute.infra_public_ip}"
    workers = [for ip in module.compute.worker_public_ips : "ssh -i ../../../../Key/id_rsa ubuntu@${ip}"]
  }
}
