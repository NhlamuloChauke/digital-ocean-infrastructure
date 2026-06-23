resource "digitalocean_database_cluster" "this" {
  name                 = "${var.name}-db"
  engine               = var.engine
  version              = var.db_version
  size                 = var.size
  region               = var.region
  node_count           = var.node_count
  private_network_uuid = var.vpc_uuid

  maintenance_window {
    day  = "sunday"
    hour = "02:00:00"
  }

  tags = [var.name, "managed-db"]
}

resource "digitalocean_database_db" "this" {
  cluster_id = digitalocean_database_cluster.this.id
  name       = var.db_name
}

resource "digitalocean_database_user" "this" {
  cluster_id = digitalocean_database_cluster.this.id
  name       = var.db_user
}
