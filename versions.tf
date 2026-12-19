terraform {
  required_version = ">= 1.6.0"

  required_providers {
    oci        = { source = "oracle/oci", version = "~> 6.0" }
    cloudflare = { source = "cloudflare/cloudflare", version = "~> 4.40" }
    random     = { source = "hashicorp/random", version = "~> 3.6" }
  }

  # Remote state in OCI Object Storage (S3-compatible API).
  # Chicken-and-egg: the state bucket is created by this stack on the FIRST
  # apply (see storage.tf). So run once with local state, then uncomment this
  # block and `terraform init -migrate-state`.
  #
  # backend "s3" {
  #   bucket                      = "infralab-tfstate"
  #   key                         = "p0-platform/terraform.tfstate"
  #   region                      = "me-abudhabi-1"
  #   endpoints                   = { s3 = "https://<namespace>.compat.objectstorage.me-abudhabi-1.oraclecloud.com" }
  #   use_path_style              = true
  #   skip_region_validation      = true
  #   skip_credentials_validation = true
  #   skip_metadata_api_check     = true
  #   skip_requesting_account_id  = true
  #   skip_s3_checksum            = true
  # }
}
