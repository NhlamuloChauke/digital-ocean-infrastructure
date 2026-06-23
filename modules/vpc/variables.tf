variable "name" { type = string }
variable "region" { type = string }

variable "ip_range" {
  type        = string
  default     = null
  description = "Optional CIDR block for the VPC. Omit to let DigitalOcean auto-assign."
}
