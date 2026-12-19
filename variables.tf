variable "oci_profile" {
  description = "Profile in your local ~/.oci/config used for auth (your API key stays on disk)."
  type        = string
  default     = "DEFAULT"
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
  description = "Monthly budget in tenancy currency; the alert fires at 100%."
  type        = number
  default     = 1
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

variable "node_ocpus" {
  description = "A1 OCPUs for the single worker (Always Free total is 4)."
  type        = number
  default     = 2
}

variable "node_memory_gbs" {
  description = "A1 memory (GB) for the single worker (Always Free total is 24)."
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
