variable "oci_profile" {
  description = "Profile in your local ~/.oci/config used for auth (your API key stays on disk)."
  type        = string
  default     = "DEFAULT"
}

variable "oci_auth" {
  description = "OCI provider auth method. 'ApiKey' locally (your ~/.oci key); 'SecurityToken' in CI after the OIDC token exchange writes a UPST profile."
  type        = string
  default     = "ApiKey"
}

variable "region" {
  description = "OCI home region identifier."
  type        = string
  default     = "me-abudhabi-1"
}

variable "tenancy_ocid" {
  description = "Tenancy (root) OCID — used for quota, budget and availability-domain lookup."
  type        = string
}

variable "parent_compartment_ocid" {
  description = "Parent compartment for the project compartment. Use the tenancy OCID for a top-level compartment."
  type        = string
}

variable "compartment_name" {
  description = "Name of the dedicated project compartment."
  type        = string
  default     = "blockchain-infralab"
}

variable "budget_amount" {
  description = "Monthly budget in tenancy currency; the alert fires at 100%. OCI Budgets has no native weekly reset, so $300/month approximates a $70/week cap (70 x ~4.33 weeks)."
  type        = number
  default     = 300
}

variable "budget_alert_email" {
  description = "Comma-separated email(s) notified on the budget alert."
  type        = string
}

variable "kubernetes_version" {
  description = "OKE Kubernetes version. Verify it is offered in your region: oci ce cluster-options get --cluster-option-id all"
  type        = string
  default     = "v1.37.1"
}

variable "node_shape" {
  description = "Worker shape. VM.Standard.A1.Flex = Always Free (ARM, capacity-constrained). VM.Standard.E4.Flex = paid x86 (billed against trial credits / pay-as-you-go)."
  type        = string
  default     = "VM.Standard.A1.Flex"
}

variable "node_ocpus" {
  description = "OCPUs for the single worker."
  type        = number
  default     = 2
}

variable "node_memory_gbs" {
  description = "Memory (GB) for the single worker."
  type        = number
  default     = 12
}

variable "node_image_ocid" {
  description = "Optional override: OKE-compatible aarch64 worker image OCID. Empty = auto-select for the k8s version."
  type        = string
  default     = ""
}

variable "max_pods_per_node" {
  description = "Max pods per node (VCN-native CNI)."
  type        = number
  default     = 31
}

variable "ssh_public_key_path" {
  description = "Path to your SSH PUBLIC key for worker break-glass access (public key only — never the private key)."
  type        = string
  default     = "~/.ssh/id_ed25519.pub"
}

variable "identity_domain_ocid" {
  description = "OCID of the OCI Identity Domain (the 'Default' domain) that holds the GitHub OIDC trust."
  type        = string
}

variable "github_org" {
  description = "GitHub org/user that owns the repo allowed to use the OIDC trust."
  type        = string
  default     = "kazim-glitch"
}

variable "github_repo_name" {
  description = "GitHub repo name allowed to use the OIDC trust (scoped to its main branch)."
  type        = string
  default     = "blockchain-platform"
}

variable "github_oidc_client_id" {
  description = "Client ID of the Confidential Application created manually in the Identity Domain for GitHub OIDC."
  type        = string
}

variable "github_service_user_ocid" {
  description = "OCID of the OCI Service User that GitHub workflows impersonate via the OIDC trust. MUST be a service user (serviceUser=true, non-interactive)."
  type        = string
}
