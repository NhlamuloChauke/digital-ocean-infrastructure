output "droplet_id" { value = digitalocean_droplet.this.id }
output "ipv4_address" { value = digitalocean_droplet.this.ipv4_address }
output "private_ip" { value = digitalocean_droplet.this.ipv4_address_private }
output "droplet_name" { value = digitalocean_droplet.this.name }
