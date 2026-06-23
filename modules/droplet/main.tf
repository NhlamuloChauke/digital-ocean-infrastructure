locals {
  template_file = var.service_type == "frontend" ? "user-data-frontend.sh.tpl" : "user-data-backend.sh.tpl"
}

resource "digitalocean_droplet" "this" {
  # Droplet name = service key from YAML filename → ssh root@<service-name>
  name     = var.name
  region   = var.region
  size     = var.size
  image    = "ubuntu-22-04-x64"
  ssh_keys = [var.ssh_fingerprint]
  vpc_uuid = var.vpc_uuid
  tags     = [var.name, var.service_type, var.stack, "iac-managed"]

  user_data = templatefile("${path.module}/../../templates/${local.template_file}", {
    service_name = var.name
    stack        = var.stack
    service_type = var.service_type
    ports        = var.ports
    db_host      = var.db_host
    db_port      = var.db_port
    db_user      = var.db_user
    db_password  = var.db_password
    db_name      = var.db_name
    db_engine    = var.db_engine
  })
}

resource "digitalocean_volume_attachment" "this" {
  count      = var.volume_id != null ? 1 : 0
  droplet_id = digitalocean_droplet.this.id
  volume_id  = var.volume_id
}
