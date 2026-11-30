output "db_system_id" {
  description = "The OCID of the MySQL DB System"
  value       = oci_mysql_mysql_db_system.this.id
}

output "ip_address" {
  description = "The private IP address of the MySQL DB System"
  value       = oci_mysql_mysql_db_system.this.ip_address
}

output "port" {
  description = "The port of the MySQL DB System"
  value       = oci_mysql_mysql_db_system.this.port
}
