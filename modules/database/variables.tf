variable "name" { type = string }
variable "region" { type = string }
variable "vpc_uuid" { type = string }
variable "db_name" { type = string }
variable "db_user" { type = string }
variable "db_version" { type = string }

variable "node_count" {
  type    = number
  default = 1
}

variable "engine" {
  type = string
  validation {
    condition     = contains(["pg", "mysql", "redis", "mongodb"], var.engine)
    error_message = "engine must be one of: pg, mysql, redis, mongodb."
  }
}

variable "size" {
  type        = string
  description = "DigitalOcean database slug, e.g. db-s-1vcpu-1gb."
}
