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
  description = "OCID of the subnet where MySQL DB system will be attached"
  type        = string
}

variable "mysql_shape_name" {
  description = "The shape of the MySQL DB system (e.g. MySQL.2, MySQL.4, MySQL.Free)"
  type        = string
  default     = "MySQL.2"
}

variable "admin_username" {
  description = "The username of the administrator user"
  type        = string
  default     = "todouser"
}

variable "admin_password" {
  description = "The password of the administrator user"
  type        = string
  sensitive   = true
}

variable "data_storage_size_in_gb" {
  description = "Initial data storage size in GBs"
  type        = number
  default     = 50
}

variable "is_highly_available" {
  description = "Specifies if the DB System has a High Availability (HA) setup"
  type        = bool
  default     = false
}
