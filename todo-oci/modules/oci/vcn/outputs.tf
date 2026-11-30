output "vcn_id" {
  description = "The OCID of the VCN"
  value       = oci_core_vcn.this.id
}

output "subnet_id" {
  description = "The OCID of the public subnet"
  value       = oci_core_subnet.public.id
}

output "security_list_id" {
  description = "The OCID of the security list"
  value       = oci_core_security_list.this.id
}
