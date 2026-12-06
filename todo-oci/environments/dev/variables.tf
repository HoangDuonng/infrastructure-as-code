variable "compartment_id" {
  description = "OCID of the compartment where resources will be provisioned (can be your root tenancy OCID)"
  type        = string
}

variable "region" {
  description = "Oracle Cloud region identifier"
  type        = string
  default     = "ap-singapore-1"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "ssh_public_key_path" {
  description = "Path to the SSH public key file"
  type        = string
  default     = "../../../../Key/id_rsa.pub"
}

variable "boot_volume_size_in_gbs" {
  description = "Boot volume size in GB for each VM"
  type        = number
  default     = 50
}

# --- Sizing: Master Node (Control Plane) ---
variable "master_shape" {
  description = "Shape for Master Node"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "master_ocpus" {
  description = "OCPUs for Master Node"
  type        = number
  default     = 1
}

variable "master_memory_in_gbs" {
  description = "Memory (GB) for Master Node"
  type        = number
  default     = 4
}

# --- Sizing: Infra Node (ArgoCD, Monitoring, Ingress) ---
variable "infra_shape" {
  description = "Shape for Infra Node"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "infra_ocpus" {
  description = "OCPUs for Infra Node"
  type        = number
  default     = 1
}

variable "infra_memory_in_gbs" {
  description = "Memory (GB) for Infra Node"
  type        = number
  default     = 4
}

# --- Sizing: Worker Nodes (App Pods) ---
variable "worker_shape" {
  description = "Shape for Worker Nodes"
  type        = string
  default     = "VM.Standard3.Flex"
}

variable "worker_ocpus" {
  description = "OCPUs for Worker Nodes (lightweight for easy autoscaling testing)"
  type        = number
  default     = 1
}

variable "worker_memory_in_gbs" {
  description = "Memory (GB) for Worker Nodes"
  type        = number
  default     = 2
}

variable "worker_count" {
  description = "Number of Worker Nodes"
  type        = number
  default     = 3
}

# --- OCIR Settings ---
variable "is_ocir_public" {
  description = "Set OCIR repositories to public for simple pull without credentials"
  type        = bool
  default     = true
}

# --- OCI MySQL Database Service (MDS) Settings ---
variable "enable_mysql_service" {
  description = "Enable OCI Managed MySQL Database Service"
  type        = bool
  default     = true
}

variable "mysql_shape_name" {
  description = "Shape for MySQL DB System (New ECPU shape: MySQL.2, MySQL.4, MySQL.Free)"
  type        = string
  default     = "MySQL.2"
}

variable "mysql_admin_username" {
  description = "MySQL Admin Username"
  type        = string
  default     = "todouser"
}

variable "mysql_admin_password" {
  description = "MySQL Admin Password"
  type        = string
  sensitive   = true
}

variable "mysql_is_ha" {
  description = "Enable High Availability (HA) for MySQL"
  type        = bool
  default     = false
}

variable "mysql_security_certificate_id" {
  description = "Approved OCI Certificates certificate OCID for MySQL BYOC; null keeps SYSTEM. Changes require a DB restart maintenance gate."
  type        = string
  default     = null
}
