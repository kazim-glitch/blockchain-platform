# P0 — IaC (Terraform)

Provisions the OCI base for the P0 platform: a guarded compartment, a private VCN, and a private **OKE** cluster (Basic, k8s 1.37) with **VCN-native pod networking** (Cilium chains on top, installed later via the GitOps repo). The single worker is a `VM.Standard.E4.Flex` (4 OCPU / 24 GB) because Always-Free A1 capacity was unavailable in me-abudhabi-1.

## Layout
| Path | What it is |
|---|---|
| `terraform/` | The Terraform root module. Run every `terraform` command from here. |
| `terraform/governance.tf` | Compartment + compute quota guardrail (caps A1/E4 cores, blocks other paid shapes) |
| `terraform/network.tf` | VCN, private subnets (API / nodes / pods), NAT + Service gateways, NSGs — no public ingress |
| `terraform/compute.tf` | OKE Basic cluster (private endpoint) + one-node E4.Flex pool (VCN-native) |
| `terraform/versions.tf` | Provider pins + remote state in OCI Object Storage (native `oci` backend) |
| `bootstrap/oidc-trust.sh` | One-time, admin-run: the OCI trust that lets GitHub Actions sign in via OIDC |
| `.github/workflows/terraform.yml` | Plan on every PR, posted as a single PR comment |

## Auth — nothing secret lives in this repo
- **Locally:** your `~/.oci/config` API key (`oci_profile`). The private key never leaves your machine.
- **CI:** GitHub's OIDC token is exchanged for a short-lived OCI session that impersonates the `github-terraform-svc` service user. No OCI keys are stored in GitHub.

## Run locally
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars   # fill in your OCIDs
terraform init
terraform plan
terraform apply
```
The OKE API endpoint is private, so fetch the kubeconfig (see the `kubeconfig_hint` output) from somewhere with network reach — OCI Bastion or Cloudflare Access.

## CI
- Every PR that touches `terraform/` runs `terraform plan` with a **read-only** CI identity and updates one PR comment: counts, a table of affected resources, and the full plan as a collapsed diff. The tenancy OCID, domain URL and email addresses are masked in the comment and in the public run log.
- An `apply` job exists in the workflow but is **not active yet**: it has no trigger, and the CI identity can't write.

## State
Remote state lives in the `blockchain-platform-tfstate` bucket, key `p0-platform/terraform.tfstate`.

## Bootstrap (admin only)
`bootstrap/oidc-trust.sh` creates or updates the GitHub → OCI trust. It is deliberately outside Terraform: the CI identity has no Identity Domain admin rights, and Oracle recommends a separate admin configures the trust. Run it with your own admin OCI profile:
```bash
OCI_DOMAIN_URL=https://idcs-....identity.oraclecloud.com OAUTH_CLIENT_ID=<client id> ./bootstrap/oidc-trust.sh
```
