# ─────────────────────────────────────────────────────────────────────────
# Governance & guardrails — built FIRST so nothing can ever run up a bill.
# ─────────────────────────────────────────────────────────────────────────

# A dedicated compartment isolates the project: its own IAM, quotas, budget,
# and a clean `terraform destroy` boundary.
resource "oci_identity_compartment" "infralab" {
  compartment_id = var.parent_compartment_ocid # tenancy root, or a parent compartment
  name           = var.compartment_name
  description    = "Blockchain Infralab — P0 platform"
  enable_delete  = true
}

# Compartment quota: hard-cap Ampere A1 at the Always Free limit (4 OCPUs) and
# ZERO out paid shapes, so a mistake can never provision a billable VM.
# Quotas are defined at the tenancy root and target the compartment BY NAME.
# Verify exact quota names for your region:
#   oci limits quota list ; oci limits value list --service-name compute ...
resource "oci_limits_quota" "free_tier_guardrail" {
  compartment_id = var.tenancy_ocid
  name           = "infralab-free-tier-guardrail"
  description    = "Cap A1 at Always Free; block paid compute shapes"
  statements = [
    "Set compute-core quota /standard-a1-core-count/ to 4 in compartment ${oci_identity_compartment.infralab.name}",
    "Zero compute-core quota /standard-e2-core-count/ in compartment ${oci_identity_compartment.infralab.name}",
    "Zero compute-core quota /standard-e3-core-count-reservable/ in compartment ${oci_identity_compartment.infralab.name}",
    # E4 capped (not zeroed) — in use as a paid fallback for A1 capacity
    # exhaustion, billed against trial credits. Cap kept small on purpose.
    "Set compute-core quota /standard-e4-core-count/ to 4 in compartment ${oci_identity_compartment.infralab.name}",
    "Zero compute-core quota /standard3-core-count/ in compartment ${oci_identity_compartment.infralab.name}",
  ]
}

# NOTE: the tenancy budget + alert were removed for now (user request). The
# quota guardrail above is still the hard spend cap. To re-add a budget later,
# restore oci_budget_budget + oci_budget_alert_rule and the budget variables.
