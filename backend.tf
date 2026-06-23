# Remote state stored in DigitalOcean Spaces (S3-compatible).
#
# Credentials are NEVER hardcoded here. They are passed via -backend-config
# flags at terraform init time (done automatically by GitHub Actions).
#
# Before first use, create the bucket manually:
#   DigitalOcean Console → Spaces → nyc3 region → create "code-tf-state"
#
# Local init:
#   terraform init \
#     -backend-config="access_key=<DO_SPACES_ACCESS_KEY>" \
#     -backend-config="secret_key=<DO_SPACES_SECRET_KEY>"

terraform {
  backend "s3" {
    endpoints = {
      s3 = "https://nyc3.digitaloceanspaces.com"
    }
    bucket = "code-tf-state"
    key    = "infrastructure/terraform.tfstate"
    region = "us-east-1" # required placeholder — Spaces ignores this value

    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_region_validation      = true
    skip_s3_checksum            = true
  }
}
