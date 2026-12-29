# ─────────────────────────────────────────────────────────────────────────
# Network — private by default. NO 0.0.0.0/0 ingress anywhere. k3s nodes get
# NO public IP; egress is via NAT; OCI-service traffic via the Service Gateway.
# We use OCI's VCN subnets underneath, but pod networking is our own Cilium
# overlay (see compute.tf / gitops) — not OCI's VCN-native CNI.
# ─────────────────────────────────────────────────────────────────────────
locals {
  vcn_cidr    = "10.42.0.0/16"
  public_cidr = "10.42.1.0/24"   # NAT gateway + OCI Bastion
  api_cidr    = "10.42.2.0/28"   # OKE private API endpoint
  nodes_cidr  = "10.42.10.0/24"  # worker nodes (no public IP)
  pods_cidr   = "10.42.128.0/18" # VCN-native pod IPs (Cilium chains on top)
}

resource "oci_core_vcn" "main" {
  compartment_id = oci_identity_compartment.infralab.id
  cidr_blocks    = [local.vcn_cidr]
  display_name   = "infralab-vcn"
  dns_label      = "infralab"
}

resource "oci_core_internet_gateway" "igw" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-igw"
}

resource "oci_core_nat_gateway" "nat" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-nat"
}

# Service Gateway: private egress to OCI services (Object Storage for state/
# backups) without traversing the internet.
data "oci_core_services" "all" {
  filter {
    name   = "name"
    values = ["All .* Services In Oracle Services Network"]
    regex  = true
  }
}

resource "oci_core_service_gateway" "sgw" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-sgw"
  services { service_id = data.oci_core_services.all.services[0]["id"] }
}

resource "oci_core_route_table" "public" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-rt-public"
  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_internet_gateway.igw.id
  }
}

resource "oci_core_route_table" "private" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-rt-private"
  route_rules {
    destination       = "0.0.0.0/0"
    network_entity_id = oci_core_nat_gateway.nat.id
  }
  route_rules {
    destination       = data.oci_core_services.all.services[0]["cidr_block"]
    destination_type  = "SERVICE_CIDR_BLOCK"
    network_entity_id = oci_core_service_gateway.sgw.id
  }
}

resource "oci_core_subnet" "public" {
  compartment_id             = oci_identity_compartment.infralab.id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = local.public_cidr
  display_name               = "infralab-public"
  dns_label                  = "pub"
  route_table_id             = oci_core_route_table.public.id
  prohibit_public_ip_on_vnic = false
}

resource "oci_core_subnet" "k8s_api" {
  compartment_id             = oci_identity_compartment.infralab.id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = local.api_cidr
  display_name               = "infralab-k8s-api"
  dns_label                  = "api"
  route_table_id             = oci_core_route_table.private.id
  prohibit_public_ip_on_vnic = true # private API endpoint — no public IP
}

resource "oci_core_subnet" "nodes" {
  compartment_id             = oci_identity_compartment.infralab.id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = local.nodes_cidr
  display_name               = "infralab-nodes"
  dns_label                  = "nodes"
  route_table_id             = oci_core_route_table.private.id
  prohibit_public_ip_on_vnic = true # workers never get a public IP
}

resource "oci_core_subnet" "pods" {
  compartment_id             = oci_identity_compartment.infralab.id
  vcn_id                     = oci_core_vcn.main.id
  cidr_block                 = local.pods_cidr
  display_name               = "infralab-pods"
  dns_label                  = "pods"
  route_table_id             = oci_core_route_table.private.id
  prohibit_public_ip_on_vnic = true # VCN-native pod IPs (Cilium chains on top)
}

# NSG for the k3s nodes: all traffic WITHIN the VCN (k3s API 6443, Cilium
# overlay VXLAN 8472/UDP + health 4240, kubelet 10250, etc.), egress anywhere,
# and SSH only from the Bastion subnet. No internet ingress at all.
resource "oci_core_network_security_group" "nodes" {
  compartment_id = oci_identity_compartment.infralab.id
  vcn_id         = oci_core_vcn.main.id
  display_name   = "infralab-nsg-nodes"
}

resource "oci_core_network_security_group_security_rule" "nodes_intra" {
  network_security_group_id = oci_core_network_security_group.nodes.id
  direction                 = "INGRESS"
  protocol                  = "all"
  source                    = local.vcn_cidr
  source_type               = "CIDR_BLOCK"
  description               = "All intra-VCN traffic (k3s API, Cilium overlay, kubelet)"
}

resource "oci_core_network_security_group_security_rule" "nodes_ssh_from_bastion" {
  network_security_group_id = oci_core_network_security_group.nodes.id
  direction                 = "INGRESS"
  protocol                  = "6" # TCP
  source                    = local.public_cidr
  source_type               = "CIDR_BLOCK"
  description               = "SSH only from the Bastion subnet (break-glass)"
  tcp_options {
    destination_port_range {
      min = 22
      max = 22
    }
  }
}

resource "oci_core_network_security_group_security_rule" "nodes_egress" {
  network_security_group_id = oci_core_network_security_group.nodes.id
  direction                 = "EGRESS"
  protocol                  = "all"
  destination               = "0.0.0.0/0"
  destination_type          = "CIDR_BLOCK"
  description               = "Egress anywhere (via NAT / Service Gateway)"
}
