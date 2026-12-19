# P0 — IaC (Terraform)

Provisions the OCI base for the P0 platform: a guarded compartment, a private VCN, and a private **OKE** cluster (Basic, k8s 1.37, one Ampere A1 worker) with **VCN-native pod networking** (Cilium chains on top, installed later via `gitops/`). Full design + diagram: [../README.md](../README.md) and [../docs/architecture.md](../docs/architecture.md).

## Files
| File | What it builds |
|---|---|
| `governance.tf` | Compartment, free-tier quota (caps A1, blocks paid shapes), $1 budget alert |
| `network.tf` | VCN, private subnets (API / nodes / pods), NAT + Service gateways, NSGs — no public ingress |
| `compute.tf` | OKE Basic cluster (private endpoint) + 1× A1 node pool (VCN-native) |
| `variables.tf` / `outputs.tf` | Inputs and outputs (incl. kubeconfig hint) |
| `.github/workflows/terraform.yml` | Plan-on-PR (reported as a PR comment) + on-demand plan; apply gated on merge |

## Auth — nothing secret lives in this repo
OCI auth is read from your local `~/.oci/config` (`oci_profile`). Your API private key never leaves your machine. CI authenticates to OCI via GitHub OIDC (short-lived tokens, no stored keys).

## Run
```bash
oci setup config                 # one-time: creates ~/.oci/config + API key (local)
cp terraform.tfvars.example terraform.tfvars   # fill in OCIDs, region, email, SSH pubkey path
terraform init
terraform plan                   # review
terraform apply                  # create
```
The OKE API endpoint is private, so fetch the kubeconfig (see the `kubeconfig_hint` output) from somewhere with network reach — OCI Bastion or Cloudflare Access.

## State
First apply uses local state; then create the Object Storage bucket and migrate to the remote backend in `versions.tf` (`terraform init -migrate-state`).
