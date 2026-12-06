# 1. Virtual Cloud Network & Subnet
module "vcn" {
  source         = "../../modules/oci/vcn"
  compartment_id = var.compartment_id
  environment    = var.environment
}

# 2. Compute Instances: 1 Master, 1 Infra, 3 Workers
module "compute" {
  source                  = "../../modules/oci/compute"
  compartment_id          = var.compartment_id
  environment             = var.environment
  subnet_id               = module.vcn.subnet_id
  ssh_public_key          = file(var.ssh_public_key_path)
  boot_volume_size_in_gbs = var.boot_volume_size_in_gbs

  # Master
  master_shape         = var.master_shape
  master_ocpus         = var.master_ocpus
  master_memory_in_gbs = var.master_memory_in_gbs

  # Infra
  infra_shape         = var.infra_shape
  infra_ocpus         = var.infra_ocpus
  infra_memory_in_gbs = var.infra_memory_in_gbs

  # Workers
  worker_shape         = var.worker_shape
  worker_ocpus         = var.worker_ocpus
  worker_memory_in_gbs = var.worker_memory_in_gbs
  worker_count         = var.worker_count
}

# 3. OCI Container Registry (OCIR)
module "ocir" {
  source         = "../../modules/oci/ocir"
  compartment_id = var.compartment_id
  environment    = var.environment
  is_public      = var.is_ocir_public
}

# 4. OCI MySQL Database Service (MDS)
module "mysql" {
  count          = var.enable_mysql_service ? 1 : 0
  source         = "../../modules/oci/mysql"
  compartment_id = var.compartment_id
  environment    = var.environment
  subnet_id      = module.vcn.subnet_id

  mysql_shape_name        = var.mysql_shape_name
  admin_username          = var.mysql_admin_username
  admin_password          = var.mysql_admin_password
  is_highly_available     = var.mysql_is_ha
  security_certificate_id = var.mysql_security_certificate_id
}
