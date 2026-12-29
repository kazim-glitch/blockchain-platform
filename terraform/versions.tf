terraform {
  required_version = ">= 1.11.0" # native "oci" backend

  required_providers {
    oci        = { source = "oracle/oci", version = "~> 6.0" }
    cloudflare = { source = "cloudflare/cloudflare", version = "~> 4.40" }
    random     = { source = "hashicorp/random", version = "~> 3.6" }
  }

  # Remote state in OCI Object Storage via Terraform's NATIVE "oci" backend
  # (Terraform >= 1.11). Authenticates with the API signing key in
  # ~/.oci/config — the same credential that provisions this stack — so it
  # avoids the S3-compat Customer Secret Key path entirely (that path kept
  # failing with SignatureDoesNotMatch; see git history).
  #
  # Bucket "blockchain-platform-tfstate" must already exist (it does).
  # First switch: `terraform init -migrate-state` to copy local state up.
  backend "oci" {
    bucket              = "blockchain-platform-tfstate"
    namespace           = "axbdv35lrfw2"
    key                 = "p0-platform/terraform.tfstate"
    region              = "me-abudhabi-1"
    auth                = "APIKey"
    config_file_profile = "DEFAULT"
  }
}
