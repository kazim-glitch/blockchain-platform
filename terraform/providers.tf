# OCI authentication is read from your LOCAL ~/.oci/config (the profile in
# var.oci_profile). Your API private key never leaves your machine and is
# never referenced in this repo. Set it up once with:  oci setup config
provider "oci" {
  auth                = var.oci_auth # ApiKey locally; SecurityToken in CI (UPST from OIDC)
  config_file_profile = var.oci_profile
  region              = var.region
}

# Cloudflare authentication comes from the environment variable
# CLOUDFLARE_API_TOKEN (keep it local, like the OCI key — never commit it).
# Create a scoped token: Account > Zero Trust + Zone > DNS edit.
provider "cloudflare" {}
