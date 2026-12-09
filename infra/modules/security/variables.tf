variable "project" {
  description = "Project name, used in resource names."
  type        = string
}

variable "environment" {
  description = "Environment name, e.g. prod or dev."
  type        = string
}

variable "vpc_id" {
  description = "VPC the security groups belong to."
  type        = string
}

variable "db_port" {
  description = "Port the database listens on."
  type        = number
  default     = 3306 # MySQL
}
