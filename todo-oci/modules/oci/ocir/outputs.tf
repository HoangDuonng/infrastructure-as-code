output "namespace" {
  description = "The tenancy Object Storage and OCIR namespace"
  value       = data.oci_objectstorage_namespace.this.namespace
}

output "repository_ids" {
  description = "Map of service names to repository OCIDs"
  value       = { for k, v in oci_artifacts_container_repository.services : k => v.id }
}

output "repository_names" {
  description = "Map of service names to repository display names"
  value       = { for k, v in oci_artifacts_container_repository.services : k => v.display_name }
}
