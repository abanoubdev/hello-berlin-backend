variable "project" {
  description = "Project name, used in resource names."
  type        = string
}

variable "environment" {
  description = "Environment name, e.g. prod or dev."
  type        = string
}

variable "cidr_block" {
  description = "IP address range of the whole network."
  type        = string
  default     = "10.0.0.0/16"
}

variable "az_count" {
  description = "How many availability zones (separate data centers) to spread subnets over."
  type        = number
  default     = 2

  validation {
    condition     = var.az_count >= 2
    error_message = "RDS needs subnets in at least 2 availability zones."
  }
}
