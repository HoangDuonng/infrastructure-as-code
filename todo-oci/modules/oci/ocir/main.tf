# Get tenancy namespace for OCIR
data "oci_objectstorage_namespace" "this" {
  compartment_id = var.compartment_id
}

# Container Repositories for services
resource "oci_artifacts_container_repository" "services" {
  for_each       = toset(var.services)
  compartment_id = var.compartment_id
  display_name   = "todo-${var.environment}/${each.value}"
  is_public      = var.is_public

  readme {
    content = "Container repository for ${each.value} (${var.environment})"
    format  = "TEXT_MARKDOWN"
  }
}
