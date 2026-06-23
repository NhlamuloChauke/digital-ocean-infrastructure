variable "name" { type = string }
variable "region" { type = string }
variable "size" { type = string }
variable "stack" { type = string }
variable "ssh_fingerprint" { type = string }
variable "vpc_uuid" { type = string }

variable "service_type" {
  type        = string
  description = "backend or frontend — selects the correct bootstrap template."
  validation {
    condition     = contains(["backend", "frontend"], var.service_type)
    error_message = "service_type must be 'backend' or 'frontend'."
  }
}

variable "volume_id" {
  type    = string
  default = null
}

variable "ports" {
  type    = list(number)
  default = []
}

variable "db_host" {
  type    = string
  default = null
}

variable "db_port" {
  type    = number
  default = null
}

variable "db_user" {
  type    = string
  default = null
}

variable "db_name" {
  type    = string
  default = null
}

variable "db_engine" {
  type    = string
  default = null
}

variable "db_password" {
  type      = string
  default   = null
  sensitive = true
}
