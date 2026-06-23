variable "name" { type = string }
variable "droplet_id" { type = number }

variable "ports" {
  type        = list(number)
  default     = []
  description = "Application TCP ports to open to the internet."
}

variable "ssh_source_ips" {
  type        = list(string)
  default     = ["0.0.0.0/0", "::/0"]
  description = "CIDR blocks allowed to SSH. Restrict to your office IP for hardened deployments."
}
