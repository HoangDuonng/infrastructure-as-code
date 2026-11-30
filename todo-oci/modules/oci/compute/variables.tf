variable "compartment_id" {
  description = "OCID of the compartment"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "subnet_id" {
  description = "OCID of the subnet where VMs will reside"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key to access the instances"
  type        = string
}

variable "boot_volume_size_in_gbs" {
  description = "Size of boot volume in GBs"
  type        = number
  default     = 50
}

# Master Node Sizing
variable "master_shape" {
  description = "Shape of the master node"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "master_ocpus" {
  description = "Number of OCPUs for master node"
  type        = number
  default     = 1
}

variable "master_memory_in_gbs" {
  description = "Memory in GBs for master node"
  type        = number
  default     = 4
}

# Infra Node Sizing
variable "infra_shape" {
  description = "Shape of the infra node"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "infra_ocpus" {
  description = "Number of OCPUs for infra node"
  type        = number
  default     = 1
}

variable "infra_memory_in_gbs" {
  description = "Memory in GBs for infra node"
  type        = number
  default     = 4
}

# Worker Nodes Sizing
variable "worker_shape" {
  description = "Shape of the worker nodes"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "worker_ocpus" {
  description = "Number of OCPUs for worker nodes"
  type        = number
  default     = 1
}

variable "worker_memory_in_gbs" {
  description = "Memory in GBs for worker nodes"
  type        = number
  default     = 2
}

variable "worker_count" {
  description = "Number of worker nodes to create"
  type        = number
  default     = 3
}
