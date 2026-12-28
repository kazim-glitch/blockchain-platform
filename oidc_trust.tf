# Identity Propagation Trust: lets GitHub Actions authenticate to OCI via OIDC,
# with no long-lived API key stored in GitHub. Requires the Confidential
# Application and github-terraform user/group created manually in the console
# (see docs/architecture.md for that part — no Terraform resource type exists
# for the Confidential Application's client credentials grant).

data "oci_identity_domain" "default" {
  domain_id = var.identity_domain_ocid
}

resource "oci_identity_domains_identity_propagation_trust" "github_actions" {
  idcs_endpoint = data.oci_identity_domain.default.url
  schemas       = ["urn:ietf:params:scim:schemas:oracle:idcs:IdentityPropagationTrust"]

  name        = "github-actions-${var.github_repo_name}"
  description = "Trust for GitHub Actions OIDC tokens, scoped to ${var.github_org}/${var.github_repo_name}"
  issuer      = "https://token.actions.githubusercontent.com"
  active      = true

  # Token type for a JWT/OIDC bearer. Confirmed against Oracle A-Team's
  # GitHub-Actions-to-OCI guide (its trust-creation payload uses "type":"JWT").
  type = "JWT"

  # OCI fetches GitHub's public signing keys from this JWKS endpoint to verify
  # the token signature. Confirmed field name + value against the same guide.
  public_key_endpoint = "https://token.actions.githubusercontent.com/.well-known/jwks"

  # Only tokens presented by our Confidential App may use this trust.
  oauth_clients = [var.github_oidc_client_id]

  subject_claim_name        = "sub"
  subject_mapping_attribute = "userName"
  subject_type              = "User"

  # Impersonation: the exchanged UPST represents a dedicated Service User,
  # not the raw JWT subject. This is the recommended model for CI/CD.
  allow_impersonation = true

  # THE repo/branch restriction. Only a GitHub token whose "sub" claim is
  # exactly this repo's main branch maps to the service user; anything else
  # (a fork, another branch, a PR ref) matches no rule and is denied.
  # NOTE: var.github_service_user_ocid MUST be an OCI *Service User*
  # (serviceUser=true, non-interactive). Verify github-terraform is one, or
  # recreate it as a service user — a regular user may be rejected here.
  impersonation_service_users {
    rule  = "sub eq 'repo:${var.github_org}/${var.github_repo_name}:ref:refs/heads/main'"
    value = var.github_service_user_ocid
  }
}
