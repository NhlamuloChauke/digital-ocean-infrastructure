# Each *.yml file in services/ becomes one fully isolated server environment.
# Add a YAML file → terraform apply → server + optional DB + firewall are created.

# ── VPC — private network per service ─────────────────────────────────────────
module "vpc" {
  for_each = local.service_configs
  source   = "./modules/vpc"

  name     = each.key
  region   = each.value.region
  ip_range = try(each.value.vpc_ip_range, null)
}

# ── Managed Database (only for services that declare a database block) ─────────
module "database" {
  for_each = local.services_with_db
  source   = "./modules/database"

  name       = each.key
  region     = each.value.region
  vpc_uuid   = module.vpc[each.key].vpc_uuid
  engine     = each.value.database.engine
  db_version = each.value.database.version
  size       = each.value.database.size
  db_name    = each.value.database.db_name
  db_user    = each.value.database.db_user
  node_count = try(each.value.database.node_count, 1)
}

# ── Block Volume — optional persistent storage ─────────────────────────────────
module "volume" {
  for_each = local.services_with_volume
  source   = "./modules/volume"

  name   = each.key
  region = each.value.region
  size   = each.value.storage.size_gb
}

# ── Droplet — the server itself ────────────────────────────────────────────────
module "droplet" {
  for_each = local.service_configs
  source   = "./modules/droplet"

  name            = each.key
  region          = each.value.region
  size            = each.value.size
  stack           = each.value.stack
  service_type    = each.value.service_type
  ssh_fingerprint = var.ssh_fingerprint
  vpc_uuid        = module.vpc[each.key].vpc_uuid
  volume_id       = try(module.volume[each.key].volume_id, null)
  ports           = try(each.value.ports, [])

  # Database connection — only populated when a database block is declared
  db_host     = try(module.database[each.key].private_host, null)
  db_port     = try(module.database[each.key].port, null)
  db_user     = try(each.value.database.db_user, null)
  db_password = try(module.database[each.key].password, null)
  db_name     = try(each.value.database.db_name, null)
  db_engine   = try(each.value.database.engine, null)

  depends_on = [module.database]
}

# ── Firewall — only declared ports open, plus SSH ─────────────────────────────
module "firewall" {
  for_each = local.service_configs
  source   = "./modules/firewall"

  name           = each.key
  droplet_id     = module.droplet[each.key].droplet_id
  ports          = try(each.value.ports, [])
  ssh_source_ips = try(each.value.ssh_source_ips, ["0.0.0.0/0", "::/0"])
}

# ── DB Firewall — only the service's own droplet can reach its database ────────
resource "digitalocean_database_firewall" "this" {
  for_each   = local.services_with_db
  cluster_id = module.database[each.key].cluster_id

  rule {
    type  = "droplet"
    value = tostring(module.droplet[each.key].droplet_id)
  }
}
