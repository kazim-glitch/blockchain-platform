#!/usr/bin/env bash
# One-time, admin-run bootstrap: the OCI Identity Propagation Trust that lets
# GitHub Actions exchange its OIDC token for a short-lived OCI UPST.
#
# Why this is NOT in the Terraform stack: the CI service user deliberately has
# no Identity Domain admin rights, so the CI plan cannot even read this
# resource (401). Oracle's guidance is that a separate admin identity
# configures the trust. Run this locally with your own admin OCI profile.
#
# Gotchas this script encodes (each cost a failed CI run to discover):
#  - The rule value is UNQUOTED:  sub eq repo:...:*   (quotes become literal
#    characters and nothing ever matches -> "No rules matched").
#  - GitHub's sub for this repo embeds numeric IDs:
#      repo:<owner>@<owner_id>/<repo>@<repo_id>:<event>
#  - Wildcards (*) work only with eq, not co.
#  - impersonationServiceUsers.value is the service user's SCIM id (32 chars),
#    not its OCID (the field is capped at 40 chars).
set -euo pipefail

: "${OCI_DOMAIN_URL:?e.g. https://idcs-xxxx.identity.oraclecloud.com}"
: "${OAUTH_CLIENT_ID:?Confidential App client ID}"
: "${SERVICE_USER_NAME:=github-terraform-svc}"
: "${GITHUB_OWNER:=kazim-glitch}"
: "${GITHUB_OWNER_ID:=55601862}"
: "${GITHUB_REPO:=blockchain-platform}"
: "${GITHUB_REPO_ID:=1503772409}"
TRUST_NAME="github-actions-${GITHUB_REPO}"
RULE="sub eq repo:${GITHUB_OWNER}@${GITHUB_OWNER_ID}/${GITHUB_REPO}@${GITHUB_REPO_ID}:*"

svc_id=$(oci identity-domains users list --endpoint "$OCI_DOMAIN_URL" \
  --filter "userName eq \"${SERVICE_USER_NAME}\"" --query 'data.resources[0].id' --raw-output)
[[ -n "$svc_id" && "$svc_id" != "null" ]] || { echo "service user ${SERVICE_USER_NAME} not found" >&2; exit 1; }

trust_id=$(oci identity-domains identity-propagation-trust list --endpoint "$OCI_DOMAIN_URL" \
  --filter "name eq \"${TRUST_NAME}\"" --query 'data.resources[0].id' --raw-output 2>/dev/null || true)

if [[ -z "$trust_id" || "$trust_id" == "null" ]]; then
  oci identity-domains identity-propagation-trust create --endpoint "$OCI_DOMAIN_URL" \
    --schemas '["urn:ietf:params:scim:schemas:oracle:idcs:IdentityPropagationTrust"]' \
    --name "$TRUST_NAME" --type JWT --active true \
    --issuer "https://token.actions.githubusercontent.com" \
    --public-key-endpoint "https://token.actions.githubusercontent.com/.well-known/jwks" \
    --oauth-clients "[\"${OAUTH_CLIENT_ID}\"]" \
    --subject-claim-name sub --subject-mapping-attribute userName --subject-type User \
    --allow-impersonation true \
    --impersonation-service-users "[{\"rule\":\"${RULE}\",\"value\":\"${svc_id}\"}]" >/dev/null
  echo "created trust ${TRUST_NAME}"
else
  oci identity-domains identity-propagation-trust patch --endpoint "$OCI_DOMAIN_URL" \
    --identity-propagation-trust-id "$trust_id" \
    --schemas '["urn:ietf:params:scim:api:messages:2.0:PatchOp"]' \
    --operations "[{\"op\":\"replace\",\"path\":\"allowImpersonation\",\"value\":true},{\"op\":\"replace\",\"path\":\"impersonationServiceUsers\",\"value\":[{\"rule\":\"${RULE}\",\"value\":\"${svc_id}\"}]}]" >/dev/null
  echo "updated trust ${TRUST_NAME} (${trust_id})"
fi
