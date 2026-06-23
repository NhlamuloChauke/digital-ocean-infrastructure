resource "digitalocean_volume" "this" {
  name                    = "${var.name}-vol"
  region                  = var.region
  size                    = var.size
  initial_filesystem_type = "ext4"
  description             = "Persistent storage for ${var.name}"
  tags                    = [var.name]
}
