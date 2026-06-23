output "cluster_id" { value = digitalocean_database_cluster.this.id }
output "private_host" { value = digitalocean_database_cluster.this.private_host }
output "port" { value = digitalocean_database_cluster.this.port }

output "connection_url" {
  value     = digitalocean_database_cluster.this.private_uri
  sensitive = true
}

output "password" {
  value     = digitalocean_database_user.this.password
  sensitive = true
}
