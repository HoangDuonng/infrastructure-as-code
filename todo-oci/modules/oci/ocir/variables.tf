variable "compartment_id" {
  description = "OCID of the compartment where repositories will be created"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "services" {
  description = "List of microservice repository names to create"
  type        = list(string)
  default     = ["auth-service", "task-service", "profile-service", "todo-fe"]
}

variable "is_public" {
  description = "Whether the container repositories are public"
  type        = bool
  default     = true
}
