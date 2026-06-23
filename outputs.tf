output "servers" {
  description = "Summary of all provisioned servers: name, type, IP, SSH command."
  value = {
    for k, v in module.droplet : k => {
      type       = local.service_configs[k].service_type
      stack      = local.service_configs[k].stack
      public_ip  = v.ipv4_address
      private_ip = v.private_ip
      ssh        = "ssh root@${k}"
      region     = local.service_configs[k].region
    }
  }
}

output "databases" {
  description = "Private connection details for each managed database."
  value = {
    for k, v in module.database : k => {
      host   = v.private_host
      port   = v.port
      engine = local.service_configs[k].database.engine
    }
  }
}

output "database_urls" {
  description = "Full private database connection URIs (sensitive)."
  sensitive   = true
  value = {
    for k, v in module.database : k => v.connection_url
  }
}

# Paste this block into ~/.ssh/config on your local machine
# so you can ssh root@<service-name> instead of using the IP.
output "ssh_config" {
  description = "Paste into ~/.ssh/config to SSH by service name instead of IP."
  value = join("\n", [
    for k, v in module.droplet :
    "Host ${k}\n  HostName ${v.ipv4_address}\n  User root\n  IdentityFile ~/.ssh/code_do\n  StrictHostKeyChecking no"
  ])
}
