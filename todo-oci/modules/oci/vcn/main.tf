# VCN
resource "oci_core_vcn" "this" {
  compartment_id = var.compartment_id
  cidr_blocks    = [var.vcn_cidr]
  display_name   = "todo-vcn-${var.environment}"
  dns_label      = "todovcn${var.environment}"
}

# Internet Gateway
resource "oci_core_internet_gateway" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "todo-igw-${var.environment}"
  enabled        = true
}

# Default Route Table
resource "oci_core_default_route_table" "this" {
  manage_default_resource_id = oci_core_vcn.this.default_route_table_id
  display_name               = "todo-rt-${var.environment}"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.this.id
  }
}

# Security List
resource "oci_core_security_list" "this" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.this.id
  display_name   = "todo-sl-${var.environment}"

  # Allow all outbound traffic
  egress_security_rules {
    destination = "0.0.0.0/0"
    protocol    = "all"
    description = "Allow all outbound traffic"
  }

  # Allow internal VCN communication
  ingress_security_rules {
    protocol    = "all"
    source      = var.vcn_cidr
    description = "Allow internal VCN traffic"
  }

  # SSH (Port 22)
  ingress_security_rules {
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    description = "Allow SSH access"
    tcp_options {
      min = 22
      max = 22
    }
  }

  # HTTP (Port 80)
  ingress_security_rules {
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    description = "Allow HTTP access"
    tcp_options {
      min = 80
      max = 80
    }
  }

  # HTTPS (Port 443)
  ingress_security_rules {
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    description = "Allow HTTPS access"
    tcp_options {
      min = 443
      max = 443
    }
  }

  # Kubernetes API (Port 6443)
  ingress_security_rules {
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    description = "Allow Kubernetes API server access"
    tcp_options {
      min = 6443
      max = 6443
    }
  }

  # NodePort Range (30000 - 32767)
  ingress_security_rules {
    protocol    = "6" # TCP
    source      = "0.0.0.0/0"
    description = "Allow Kubernetes NodePort services"
    tcp_options {
      min = 30000
      max = 32767
    }
  }
}

# Public Subnet
resource "oci_core_subnet" "public" {
  compartment_id             = var.compartment_id
  vcn_id                     = oci_core_vcn.this.id
  cidr_block                 = var.subnet_cidr
  display_name               = "todo-public-subnet-${var.environment}"
  dns_label                  = "public${var.environment}"
  route_table_id             = oci_core_default_route_table.this.id
  security_list_ids          = [oci_core_security_list.this.id]
  prohibit_public_ip_on_vnic = false
}
