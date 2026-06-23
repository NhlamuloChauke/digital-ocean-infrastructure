variable "do_token" {
  description = "DigitalOcean personal access token with read and write scopes."
  type        = string
  sensitive   = true
}

variable "ssh_fingerprint" {
  description = "Fingerprint of the SSH key registered in your DigitalOcean account."
  type        = string
}
