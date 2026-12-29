# ─────────────────────────────────────────────────────────────────────────
# Cluster — OKE Basic (free control plane), PRIVATE API endpoint, VCN-native
# pod networking. Cilium chains on top (installed via Helm/ArgoCD in gitops/).
# ─────────────────────────────────────────────────────────────────────────
data "oci_identity_availability_domains" "ads" {
  compartment_id = var.tenancy_ocid
}

# OKE-provided worker images; auto-pick an aarch64 image for the chosen k8s version.
data "oci_containerengine_node_pool_option" "oke" {
  node_pool_option_id = "all"
  compartment_id      = oci_identity_compartment.infralab.id
}

locals {
  is_arm_shape = can(regex("A1", var.node_shape))

  # OKE image names have NO architecture marker for x86 (just
  # "Oracle-Linux-9.8-..."); aarch64 and GPU variants are explicitly tagged.
  # So x86 = NOT aarch64 AND NOT GPU, rather than matching a positive string.
  oke_auto_image = try([
    for s in data.oci_containerengine_node_pool_option.oke.sources :
    s.image_id
    if can(regex(replace(var.kubernetes_version, "v", ""), s.source_name))
    && (local.is_arm_shape ? can(regex("aarch64", s.source_name)) : (!can(regex("aarch64", s.source_name)) && !can(regex("GPU", s.source_name))))
  ][0], null)

  worker_image = var.node_image_ocid != "" ? var.node_image_ocid : local.oke_auto_image
}

resource "oci_containerengine_cluster" "oke" {
  compartment_id     = oci_identity_compartment.infralab.id
  name               = "infralab-oke"
  vcn_id             = oci_core_vcn.main.id
  kubernetes_version = var.kubernetes_version
  type               = "BASIC_CLUSTER" # free control plane

  cluster_pod_network_options {
    cni_type = "OCI_VCN_IP_NATIVE" # Cilium chains on top of this
  }

  endpoint_config {
    subnet_id            = oci_core_subnet.k8s_api.id
    is_public_ip_enabled = false # private API endpoint
    nsg_ids              = [oci_core_network_security_group.nodes.id]
  }

  options {
    kubernetes_network_config {
      services_cidr = "10.96.0.0/16"
    }
    add_ons {
      is_kubernetes_dashboard_enabled = false
      is_tiller_enabled               = false
    }
  }
}

resource "oci_containerengine_node_pool" "workers" {
  cluster_id         = oci_containerengine_cluster.oke.id
  compartment_id     = oci_identity_compartment.infralab.id
  name               = "infralab-np"
  kubernetes_version = var.kubernetes_version
  node_shape         = var.node_shape

  node_shape_config {
    ocpus         = var.node_ocpus
    memory_in_gbs = var.node_memory_gbs
  }

  node_source_details {
    source_type = "IMAGE"
    image_id    = local.worker_image
  }

  node_config_details {
    size    = 1 # single worker (free tier)
    nsg_ids = [oci_core_network_security_group.nodes.id]

    placement_configs {
      availability_domain = data.oci_identity_availability_domains.ads.availability_domains[0].name
      subnet_id           = oci_core_subnet.nodes.id
    }

    node_pool_pod_network_option_details {
      cni_type          = "OCI_VCN_IP_NATIVE"
      pod_subnet_ids    = [oci_core_subnet.pods.id]
      max_pods_per_node = var.max_pods_per_node
      pod_nsg_ids       = [oci_core_network_security_group.nodes.id]
    }
  }

  ssh_public_key = file(pathexpand(var.ssh_public_key_path))

  # The pool is scaled to 0 in the console when idle (saves trial credit), so
  # don't let Terraform fight that — size below is only the creation-time value.
  lifecycle {
    ignore_changes = [node_config_details[0].size]
  }
}
