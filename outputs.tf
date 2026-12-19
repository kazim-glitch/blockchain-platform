output "compartment_id" {
  description = "The dedicated project compartment OCID."
  value       = oci_identity_compartment.infralab.id
}

output "vcn_id" {
  value = oci_core_vcn.main.id
}

output "cluster_id" {
  value = oci_containerengine_cluster.oke.id
}

output "cluster_name" {
  value = oci_containerengine_cluster.oke.name
}

# The API endpoint is PRIVATE, so fetching the kubeconfig and using it both
# require network reach (via OCI Bastion or Cloudflare Access).
output "kubeconfig_hint" {
  description = "Run this (with reachability to the private endpoint) to write your kubeconfig."
  value       = "oci ce cluster create-kubeconfig --cluster-id ${oci_containerengine_cluster.oke.id} --file $HOME/.kube/config --region ${var.region} --token-version 2.0.0 --kube-endpoint PRIVATE_ENDPOINT"
}
