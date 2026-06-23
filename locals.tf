# Reads services/backend/*.yml and services/frontend/*.yml.
# Each file becomes one isolated server environment.
# Terraform detects NEW files automatically — existing servers are never recreated.

locals {
  backend_configs = {
    for f in fileset(path.module, "services/backend/*.yml") :
    trimsuffix(basename(f), ".yml") => merge(
      yamldecode(file("${path.module}/${f}")),
      { service_type = "backend" }
    )
  }

  frontend_configs = {
    for f in fileset(path.module, "services/frontend/*.yml") :
    trimsuffix(basename(f), ".yml") => merge(
      yamldecode(file("${path.module}/${f}")),
      { service_type = "frontend" }
    )
  }

  # Combined map of all services — key is the filename without .yml
  service_configs = merge(local.backend_configs, local.frontend_configs)

  # Subset: only services that declared a database block
  services_with_db = {
    for k, v in local.service_configs : k => v
    if try(v.database, null) != null
  }

  # Subset: only services that declared a storage block
  services_with_volume = {
    for k, v in local.service_configs : k => v
    if try(v.storage, null) != null
  }
}
