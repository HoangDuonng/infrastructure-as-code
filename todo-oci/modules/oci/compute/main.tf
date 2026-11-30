# Fetch availability domains in the region
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.compartment_id
}

# Fetch the latest Canonical Ubuntu 22.04 LTS image
data "oci_core_images" "ubuntu" {
  compartment_id           = var.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"
  shape                    = var.master_shape
  sort_by                  = "TIMECREATED"
  sort_order               = "DESC"
}

# 1. Master Node (K8s Control Plane)
resource "oci_core_instance" "master" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  display_name        = "todo-master-node-${var.environment}"
  shape               = var.master_shape

  dynamic "shape_config" {
    for_each = length(regexall(".*\\.Flex", var.master_shape)) > 0 ? [1] : []
    content {
      ocpus         = var.master_ocpus
      memory_in_gbs = var.master_memory_in_gbs
    }
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    display_name     = "todo-master-vnic-${var.environment}"
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
  }
}

# 2. Infra Node (ArgoCD, Prometheus, Grafana, Loki, Ingress)
resource "oci_core_instance" "infra" {
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  display_name        = "todo-infra-node-${var.environment}"
  shape               = var.infra_shape

  dynamic "shape_config" {
    for_each = length(regexall(".*\\.Flex", var.infra_shape)) > 0 ? [1] : []
    content {
      ocpus         = var.infra_ocpus
      memory_in_gbs = var.infra_memory_in_gbs
    }
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    display_name     = "todo-infra-vnic-${var.environment}"
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
  }
}

# 3. Worker Nodes (Application Pods)
resource "oci_core_instance" "workers" {
  count               = var.worker_count
  availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
  compartment_id      = var.compartment_id
  display_name        = "todo-worker-node-${var.environment}-${count.index + 1}"
  shape               = var.worker_shape

  dynamic "shape_config" {
    for_each = length(regexall(".*\\.Flex", var.worker_shape)) > 0 ? [1] : []
    content {
      ocpus         = var.worker_ocpus
      memory_in_gbs = var.worker_memory_in_gbs
    }
  }

  source_details {
    source_type             = "image"
    source_id               = data.oci_core_images.ubuntu.images[0].id
    boot_volume_size_in_gbs = var.boot_volume_size_in_gbs
  }

  create_vnic_details {
    subnet_id        = var.subnet_id
    display_name     = "todo-worker-vnic-${var.environment}-${count.index + 1}"
    assign_public_ip = true
  }

  metadata = {
    ssh_authorized_keys = var.ssh_public_key
  }
}
