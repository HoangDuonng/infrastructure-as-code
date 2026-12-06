# Fetch availability domains
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

resource "oci_mysql_mysql_db_system" "this" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  subnet_id           = var.subnet_id
  shape_name          = var.mysql_shape_name
  display_name        = "todo-mysql-${var.environment}"
  description         = "OCI MySQL Database Service for Todo Microservices"

  admin_username = var.admin_username
  admin_password = var.admin_password

  data_storage_size_in_gb = var.data_storage_size_in_gb
  is_highly_available     = var.is_highly_available
  port                    = 3306
  port_x                  = 33060

  # Changing certificate configuration restarts the DB system. Review the
  # certificate identity, resource-principal access and maintenance window first.
  secure_connections {
    certificate_generation_type = var.security_certificate_id == null ? "SYSTEM" : "BYOC"
    certificate_id              = var.security_certificate_id
  }

  # Oracle recommends enabling automatic backups and retaining them on delete.
  backup_policy {
    is_enabled        = true
    retention_in_days = 7
  }

  deletion_policy {
    automatic_backup_retention = "RETAIN"
    final_backup               = "REQUIRE_FINAL_BACKUP"
    is_delete_protected        = false
  }
}
