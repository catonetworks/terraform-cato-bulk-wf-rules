# Terraform Cato Bulk WAN Firewall Rules Module

> [!IMPORTANT]
> This module targets the Cato Terraform provider `2.0.1` (general
> availability). Ensure your configuration resolves provider `2.0.1` or newer.


This module allows you to bulk import WAN Firewall (WF) rules and sections from a JSON configuration file, and define the order of those rules and sections within the Cato policy.

## Usage

The module reads a JSON configuration file that defines:
- **Rules**: Individual firewall rules with their configurations
- **Sections**: Logical groupings for organizing rules
- **Rule ordering**: Defines which rules belong to which sections and their order within sections

### Basic Example

```hcl
module "bulk_wf_rules" {
  source = "catonetworks/bulk-wf-rules/cato"
  
  wf_rules_json_file_path = "./config_data/all_wf_rules_and_sections_simple_working.json"
  section_id_to_start_after = "existing-section-id" # Optional
}
```

### JSON Configuration Structure

The JSON file should contain a nested structure with the following key components:

- `data.policy.wanFirewall.policy.rules[]` - Array of firewall rules
- `data.policy.wanFirewall.policy.sections[]` - Array of sections with index and name
- `data.policy.wanFirewall.policy.rules_in_sections[]` - Mapping of rules to sections with ordering

#### Key Fields:

**Rules Array**: Each rule contains standard WF rule properties like name, description, enabled status, source, destination, application, action, and tracking settings.

**Sections Array**: Defines sections with:
- `section_index`: The order of the section in the policy
- `section_name`: The display name of the section

**Rules in Sections Array**: Maps rules to sections with:
- `index_in_section`: The order of the rule within its section
- `section_name`: The section this rule belongs to
- `rule_name`: The name of the rule to place in the section

<details>
<summary>Click to expand full JSON configuration example</summary>

```json
{
  "data": {
    "policy": {
      "wanFirewall": {
        "policy": {
          "enabled": true,
          "rules": [
            {
              "rule": {
                "name": "My WF Rule 11",
                "description": "My WF Rule 1",
                "enabled": true,
                "direction": "TO",
                "source": {},
                "connectionOrigin": "REMOTE",
                "destination": {},
                "application": {},
                "action": "ALLOW",
                "tracking": {
                  "alert": {
                    "enabled": false,
                    "frequency": "DAILY"
                  },
                  "event": {
                    "enabled": true
                  }
                }
              }
            },
            {
              "rule": {
                "name": "My WF Rule 22",
                "description": "My WF Rule 2",
                "enabled": true,
                "direction": "BOTH",
                "source": {},
                "connectionOrigin": "REMOTE",
                "destination": {},
                "application": {},
                "action": "ALLOW",
                "tracking": {
                  "alert": {
                    "enabled": false,
                    "frequency": "DAILY"
                  },
                  "event": {
                    "enabled": true
                  }
                }
              }
            },
            {
              "rule": {
                "name": "My WF Rule 33",
                "description": "My WF Rule 3",
                "enabled": true,
                "direction": "TO",
                "source": {},
                "connectionOrigin": "REMOTE",
                "destination": {},
                "application": {},
                "action": "ALLOW",
                "tracking": {
                  "alert": {
                    "enabled": false,
                    "frequency": "DAILY"
                  },
                  "event": {
                    "enabled": true
                  }
                }
              }
            }
          ],
          "sections": [
            {
              "section_index": 1,
              "section_name": "My WF Section 11"
            },
            {
              "section_index": 2,
              "section_name": "My WF Section 22"
            }
          ],
          "rules_in_sections": [
            {
              "index_in_section": 1,
              "section_name": "My WF Section 11",
              "rule_name": "My WF Rule 11"
            },
            {
              "index_in_section": 2,
              "section_name": "My WF Section 22",
              "rule_name": "My WF Rule 22"
            },
            {
              "index_in_section": 1,
              "section_name": "My WF Section 22",
              "rule_name": "My WF Rule 33"
            }
          ]
        }
      }
    }
  }
}
```
</details>

### How Rule Ordering Works

Based on the example:
1. **Section 11** ("My WF Section 11") is created first
2. **Section 22** ("My WF Section 22") is created second
3. **Rule 11** is placed in Section 11 at position 1
4. **Rule 33** is placed in Section 22 at position 1
5. **Rule 22** is placed in Section 22 at position 2

The final policy structure will be:
```
├── My WF Section 11
│   └── My WF Rule 11
└── My WF Section 22
    ├── My WF Rule 33
    └── My WF Rule 22
```

### Parameters

- `wf_rules_json_file_path`: Path to your JSON configuration file
- `section_id_to_start_after`: (Optional) ID of an existing section after which to insert the new sections

## Working with Existing Rules (Brownfield Deployments)

For brownfield deployments where you have existing WAN Firewall rules in your Cato Management Application, you can use the Cato CLI to export and import these rules into Terraform state.

### Installing and Configuring Cato CLI

1. **Install the Cato CLI:**
   ```bash
   pip3 install catocli
   ```

2. **Configure the CLI with your Cato credentials:**
   ```bash
   catocli configure set
   ```
   This will prompt you for your Cato Management Application credentials and account information.

### Exporting Existing Rules

To export your existing WAN Firewall rules and sections into the JSON format required by this module:

```bash
catocli export wf_rules
```

This command will generate a JSON file containing all your existing WF rules and sections in the correct format for this Terraform module.

### Importing Existing Rules into Terraform State (native import blocks)

Once you have the JSON configuration file, you can adopt the existing rules, sections, and sub-policies into Terraform state. This is useful for:

- **Brownfield deployments**: Managing existing rules with Terraform
- **Backup and restore**: Restoring rules to a known good state after unintended changes
- **State management**: Bringing existing infrastructure under Terraform control

There are two ways to do this. All of this module's `for_each` state addresses are keyed by name (rule name, section name, sub-policy name), which is exactly what lets both options below line up directly against the exported JSON.

<details>
<summary>Option A (recommended) — native Terraform import blocks (migration.tf)</summary>

Requires Terraform >= 1.7. Create a one-shot `migration.tf` file beside your module call with one `import` block per resource type:

<details>
<summary>migration.tf — import blocks for WAN Firewall</summary>

```hcl
locals {
  wf_policy = jsondecode(file("./config_data/all_wf_rules_and_sections_simple_working.json")).data.policy.wanFirewall.policy

  wf_main_sections = {
    for s in local.wf_policy.sections : s.section_name => s
    if try(s.sub_policy_name, null) == null
  }
  wf_main_rules = {
    for r in local.wf_policy.rules : r.rule.name => r.rule
    if try(r.sub_policy_name, null) == null
  }
  wf_sub_policies = {
    for sp in try(local.wf_policy.sub_policies, []) : sp.sub_policy_name => sp
  }
  wf_sub_rules = {
    for r in local.wf_policy.rules : "${r.sub_policy_name}::${r.rule.name}" => r.rule
    if try(r.sub_policy_name, null) != null
  }
}

import {
  for_each = local.wf_main_sections
  to       = module.wf_rules.cato_wf_section.sections[each.key]
  id       = each.value.section_id
}

import {
  for_each = local.wf_main_rules
  to       = module.wf_rules.cato_wf_rule.rules[each.key]
  id       = each.value.id
}

import {
  for_each = local.wf_sub_policies
  to       = module.wf_rules.cato_wf_sub_policy.sub_policies[each.key]
  id       = each.value.sub_policy_id
}

import {
  for_each = local.wf_sub_rules
  to       = module.wf_rules.cato_wf_rule.sub_rules[each.key]
  id       = each.value.id
}

# cato_bulk_wf_move_rule.all_wf_rules is plan-time ordering orchestration —
# it has no live object of its own, so it is never imported; it's created on
# the first apply after the resources above are adopted.
#
# Sub-sections (sections[] entries with sub_policy_name set) have no
# resource to import into: cato_wf_section has no sub-policy parenting yet
# (see "Known provider gaps" below). They stay export/import-only, surfaced
# via the unmanaged_sub_sections output.
```

</details>

Preview the adoption before anything touches state:

```bash
terraform plan
```

Expect `N to import, 0 to add, 0 to change, 0 to destroy`. Any non-zero "to change" means the JSON export is stale relative to the live policy — **re-export** (`catocli export wf_rules`) and regenerate the locals above, rather than letting `terraform apply` overwrite the live policy with stale config.

Once the plan is clean, adopt the resources into state:

```bash
terraform apply
```

Then delete `migration.tf` — its job is done, and leaving it in place just re-runs the same (no-op) import blocks on every future plan.

</details>

<details>
<summary>Option B — catocli import wf_rules_to_tf (imperative alternative)</summary>

An imperative alternative to Option A, for when native import blocks aren't practical (e.g. scripting a fully automated onboarding pipeline). Unlike Option A, this mutates Terraform state immediately — there is no plan preview before the import happens.

```bash
catocli import wf_rules_to_tf config_data/all_wf_rules_and_sections_simple_working.json --module-name=module.wf_rules
```

**Parameters:**
- `config_data/all_wf_rules_and_sections_simple_working.json`: Path to your exported JSON file
- `--module-name=module.wf_rules`: The name of your Terraform module instance

</details>

### Typical Brownfield Workflow

1. **Export existing rules:**
   ```bash
   catocli export wf_rules
   ```

2. **Create your Terraform configuration:**
   ```hcl
   module "wf_rules" {
     source = "./terraform-cato-bulk-wf-rules"
     
     wf_rules_json_file_path = "./config_data/all_wf_rules_and_sections_simple_working.json"
   }
   ```

3. **Adopt existing state (Option A — recommended):** create `migration.tf` with the import blocks shown above, then:
   ```bash
   terraform plan    # preview: expect only "to import"
   terraform apply   # adopt into state
   ```
   Delete `migration.tf` afterwards. (Option B: `catocli import wf_rules_to_tf config_data/all_wf_rules_and_sections_simple_working.json --module-name=module.wf_rules` — imperative, no plan preview.)

4. **Run Terraform plan to verify:**
   ```bash
   terraform plan
   ```
   This should show no changes if the import was successful.

### Backup and Restore Workflow

If unintended changes are made directly to rules and sections in the Cato Management Application, you can restore to the last known good state:

1. **Apply your last known good configuration:**
    ```bash
    terraform apply
    ```
    This will restore rules and sections to match your Terraform configuration.

2. **Alternatively, re-export and compare:**
   ```bash
   catocli export wf_rules
   # Compare with your existing JSON file to identify changes
   ```

## Sub-policies

The WAN Firewall supports **sub-policies**: a nested policy, scoped by a
`SUB_POLICY_SCOPE` rule, with its own rules and (optionally) its own
sub-sections. This module supports creating and ordering sub-policies and
their rules — the design is a 1:1 port of the Internet Firewall sub-policy
support (full JSON contract: `ifw-sub-policy-json-design.md`, companion
design doc in the `reference-architecture-cma-configs` repo). One difference
from IFW: WAN Firewall has no API-default section, so the export performs no
section exclusion or rule re-homing.

### New JSON keys

- `data.policy.wanFirewall.policy.sub_policies[]` - one entry per
  sub-policy: `sub_policy_name`, `description`, `enabled` (informational —
  the policy object's own flag, not settable via the public API),
  `scope_enabled` (the scope rule's flag — the one terraform manages),
  `scope` (the `SUB_POLICY_SCOPE` rule's matching criteria incl. `direction`),
  `cleanup_rule` (the API auto-created cleanup rule, nested here instead of
  in `rules[]` — `cato_wf_sub_policy` embeds and manages it), plus
  `sub_policy_id`/`scope_rule_id` (brownfield import keys only).
- `sections[]` entries may carry `sub_policy_name` to mark a sub-section owned
  by that sub-policy (`section_index` restarts per parent).
- `rules[]` entries may carry `sub_policy_name` to mark a rule owned by that
  sub-policy. The rule's `section.name` is either the sub-section's name or
  `""` when the sub-policy has no explicit sub-section.
- `rules_in_sections[]` rows gain two optional fields: `entry_type`
  (`"rule"` default, or `"sub_policy"` for the scope row positioned among its
  sibling rules) and `sub_policy_name` (on a rule row, orders that rule
  *inside* the named sub-policy).

A legacy file (no `sub_policies` key, no `entry_type`/`sub_policy_name`
anywhere) is a valid instance of this schema and produces **byte-identical**
resource sets at today's addresses - no state migration for existing
deployments.

### Resources created

- `cato_wf_sub_policy.sub_policies` - keyed by `sub_policy_name`. Positioned
  `LAST_IN_SECTION` under the parent section derived from its
  `entry_type: "sub_policy"` row; falls back to `LAST_IN_POLICY` when that
  parent section isn't managed by this module. Embeds the cleanup rule
  (customizable name/body; identified as the sub-policy's LAST rule).
- `cato_wf_rule.sub_rules` - keyed `"<sub_policy_name>::<rule_name>"`, with
  `sub_policy_id` set to the owning `cato_wf_sub_policy`.

### Known provider gaps

- **No sub-section resource.** `cato_wf_section` has no sub-policy parenting
  yet, so sub-sections are **export/import-only** — surfaced via the
  `unmanaged_sub_sections` output.
- **No ordering inside a sub-policy.** `cato_bulk_wf_move_rule` cannot yet
  reorder rules *inside* a sub-policy; such rows are excluded from the move
  resource and surfaced via `unordered_sub_policy_rules` — order inside a
  sub-policy is **creation-order best-effort only**. Sub-policies themselves
  (as scope rows among sibling rules) ARE ordered correctly.

## Using Module Outputs

The module provides comprehensive outputs that can be used for monitoring, auditing, integration with other systems, and operational insights. Below are practical examples of how to use these outputs in your Terraform configuration.

<details>
<summary>Click to expand example client-side outputs</summary>

```hcl
# Basic deployment information
output "deployment_info" {
  description = "Basic information about the WAN Firewall deployment"
  value = {
    total_sections = module.wf_rules.deployment_summary.total_sections_created
    total_rules    = module.wf_rules.deployment_summary.total_rules_created
    enabled_rules  = module.wf_rules.deployment_summary.enabled_rules_count
    disabled_rules = module.wf_rules.deployment_summary.disabled_rules_count
    source_file    = module.wf_rules.parsed_configuration.source_file_path
  }
}

# Quick reference for rule and section IDs
output "quick_reference" {
  description = "Quick reference maps for rules and sections"
  value = {
    section_ids = module.wf_rules.section_ids
    rule_ids    = module.wf_rules.rule_ids
  }
}

# Security policy overview
output "security_policy_overview" {
  description = "Overview of the security policy configuration"
  value = {
    allow_rules_count = module.wf_rules.deployment_summary.allow_rules_count
    block_rules_count = module.wf_rules.deployment_summary.block_rules_count
    allow_rules       = module.wf_rules.allow_rules
    block_rules       = module.wf_rules.block_rules
    disabled_rules    = module.wf_rules.disabled_rules
  }
}

# Traffic direction analysis
output "traffic_direction_analysis" {
  description = "Analysis of rules by traffic direction (TO, FROM, BOTH)"
  value = {
    rules_by_direction = module.wf_rules.rules_by_direction
    direction_counts = {
      to_direction   = length(module.wf_rules.rules_by_direction.TO)
      from_direction = length(module.wf_rules.rules_by_direction.FROM)
      both_direction = length(module.wf_rules.rules_by_direction.BOTH)
    }
  }
}

# Detailed section structure
output "section_structure" {
  description = "Detailed view of how rules are organized in sections"
  value       = module.wf_rules.sections_to_rules_mapping
}

# Bulk move operation details
output "bulk_move_details" {
  description = "Details about the bulk move operation that organized the rules"
  value       = module.wf_rules.bulk_move_operation
}

# Configuration validation
output "configuration_validation" {
  description = "Validation information about the parsed configuration"
  value = {
    source_file           = module.wf_rules.parsed_configuration.source_file_path
    rules_in_json         = module.wf_rules.parsed_configuration.rules_data_count
    sections_in_json      = module.wf_rules.parsed_configuration.sections_data_count
    rule_mappings_in_json = module.wf_rules.parsed_configuration.rules_mapping_count
    section_order         = module.wf_rules.parsed_configuration.section_names_ordered
    rules_created         = module.wf_rules.deployment_summary.total_rules_created
    sections_created      = module.wf_rules.deployment_summary.total_sections_created
  }
}

# Example: Filtered outputs for specific use cases
output "critical_rules" {
  description = "Example of filtering rules for critical security rules (BLOCK actions)"
  value = {
    block_rule_names = module.wf_rules.block_rules
    block_rule_count = length(module.wf_rules.block_rules)
    block_rule_ids   = [for rule_name in module.wf_rules.block_rules : module.wf_rules.rule_ids[rule_name]]
  }
}

# Example: Rules that might need attention
output "rules_needing_attention" {
  description = "Example of identifying rules that might need attention"
  value = {
    disabled_rules       = module.wf_rules.disabled_rules
    disabled_rules_count = length(module.wf_rules.disabled_rules)
    disabled_rule_ids    = [for rule_name in module.wf_rules.disabled_rules : module.wf_rules.rule_ids[rule_name]]
  }
}

# Example: Direction-specific analysis
output "bidirectional_rules_analysis" {
  description = "Analysis of bidirectional rules that might impact performance"
  value = {
    both_direction_rules = module.wf_rules.rules_by_direction.BOTH
    both_direction_count = length(module.wf_rules.rules_by_direction.BOTH)
    both_direction_rule_ids = {
      for rule_name in module.wf_rules.rules_by_direction.BOTH :
      rule_name => module.wf_rules.rule_ids[rule_name]
    }
  }
}

# Example: Section-specific information
output "section_details" {
  description = "Example of extracting detailed information about sections"
  value = {
    section_names = module.wf_rules.section_names
    sections_with_rule_counts = {
      for section_name, section_data in module.wf_rules.sections_to_rules_mapping :
      section_name => {
        section_id = section_data.section_id
        rule_count = length(section_data.rules)
        rule_names = [for rule in section_data.rules : rule.rule_name]
        rule_directions = {
          for rule in section_data.rules :
          rule.rule_name => try(module.wf_rules.rules[rule.rule_name].rule.direction, "UNKNOWN")
        }
      }
    }
  }
}

# Example: For integration with monitoring systems
output "monitoring_metrics" {
  description = "Example metrics that could be sent to monitoring systems"
  value = {
    deployment_timestamp     = timestamp()
    total_firewall_rules     = module.wf_rules.deployment_summary.total_rules_created
    total_firewall_sections  = module.wf_rules.deployment_summary.total_sections_created
    active_security_rules    = module.wf_rules.deployment_summary.enabled_rules_count
    inactive_security_rules  = module.wf_rules.deployment_summary.disabled_rules_count
    permissive_rules_count   = module.wf_rules.deployment_summary.allow_rules_count
    restrictive_rules_count  = module.wf_rules.deployment_summary.block_rules_count
    bidirectional_rules_count = length(module.wf_rules.rules_by_direction.BOTH)
    inbound_rules_count      = length(module.wf_rules.rules_by_direction.FROM)
    outbound_rules_count     = length(module.wf_rules.rules_by_direction.TO)
    configuration_source     = basename(module.wf_rules.parsed_configuration.source_file_path)
    bulk_move_operation_data = module.wf_rules.bulk_move_operation
  }
}

# Example: For audit and compliance reporting
output "audit_report" {
  description = "Example audit report using module outputs"
  value = {
    deployment_summary = {
      date                = timestamp()
      source_config_file  = module.wf_rules.parsed_configuration.source_file_path
      sections_deployed   = module.wf_rules.deployment_summary.total_sections_created
      rules_deployed      = module.wf_rules.deployment_summary.total_rules_created
      rules_by_status = {
        enabled  = module.wf_rules.deployment_summary.enabled_rules_count
        disabled = module.wf_rules.deployment_summary.disabled_rules_count
      }
      rules_by_action = {
        allow = module.wf_rules.deployment_summary.allow_rules_count
        block = module.wf_rules.deployment_summary.block_rules_count
      }
      rules_by_direction = {
        to_wan   = length(module.wf_rules.rules_by_direction.TO)
        from_wan = length(module.wf_rules.rules_by_direction.FROM)
        both_way = length(module.wf_rules.rules_by_direction.BOTH)
      }
    }
    rule_organization = module.wf_rules.sections_to_rules_mapping
    disabled_rules_list = module.wf_rules.disabled_rules
    block_rules_list    = module.wf_rules.block_rules
    traffic_direction_breakdown = module.wf_rules.rules_by_direction
  }
}

# Example: WAN-specific security analysis
output "wan_security_analysis" {
  description = "WAN-specific security analysis for compliance and monitoring"
  value = {
    outbound_security = {
      total_outbound_rules = length(module.wf_rules.rules_by_direction.TO)
      outbound_allow_rules = [
        for rule_name in module.wf_rules.rules_by_direction.TO :
        rule_name if contains(module.wf_rules.allow_rules, rule_name)
      ]
      outbound_block_rules = [
        for rule_name in module.wf_rules.rules_by_direction.TO :
        rule_name if contains(module.wf_rules.block_rules, rule_name)
      ]
    }
    inbound_security = {
      total_inbound_rules = length(module.wf_rules.rules_by_direction.FROM)
      inbound_allow_rules = [
        for rule_name in module.wf_rules.rules_by_direction.FROM :
        rule_name if contains(module.wf_rules.allow_rules, rule_name)
      ]
      inbound_block_rules = [
        for rule_name in module.wf_rules.rules_by_direction.FROM :
        rule_name if contains(module.wf_rules.block_rules, rule_name)
      ]
    }
    bidirectional_security = {
      total_bidirectional_rules = length(module.wf_rules.rules_by_direction.BOTH)
      bidirectional_allow_rules = [
        for rule_name in module.wf_rules.rules_by_direction.BOTH :
        rule_name if contains(module.wf_rules.allow_rules, rule_name)
      ]
      bidirectional_block_rules = [
        for rule_name in module.wf_rules.rules_by_direction.BOTH :
        rule_name if contains(module.wf_rules.block_rules, rule_name)
      ]
    }
  }
}
```
</details>

### Output Use Cases

These example outputs demonstrate various practical applications:

- **`deployment_info`**: Quick deployment overview for dashboards
- **`quick_reference`**: ID mappings for referencing resources in other modules
- **`security_policy_overview`**: Security-focused analysis of rule actions
- **`traffic_direction_analysis`**: Understanding traffic flow patterns and directions
- **`section_structure`**: Understanding rule organization and hierarchy
- **`bulk_move_details`**: Operational details about the deployment process
- **`configuration_validation`**: Comparing JSON input with actual deployment
- **`critical_rules`**: Filtering for security-critical rules (BLOCK actions)
- **`rules_needing_attention`**: Identifying disabled rules for review
- **`bidirectional_rules_analysis`**: Analyzing rules that affect both inbound and outbound traffic
- **`section_details`**: Detailed section analysis with rule counts and directions
- **`monitoring_metrics`**: Metrics formatted for monitoring systems with WAN-specific counters
- **`audit_report`**: Comprehensive audit trail for compliance with traffic direction breakdown
- **`wan_security_analysis`**: WAN-specific security posture analysis by traffic direction

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5 |
| <a name="requirement_cato"></a> [cato](#requirement\_cato) | >= 2.0.1 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_cato"></a> [cato](#provider\_cato) | 2.0.1 |
| <a name="provider_terraform"></a> [terraform](#provider\_terraform) | n/a |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [cato_bulk_wf_move_rule.all_wf_rules](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/resources/bulk_wf_move_rule) | resource |
| [cato_wf_rule.rules](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/resources/wf_rule) | resource |
| [cato_wf_rule.sub_rules](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/resources/wf_rule) | resource |
| [cato_wf_section.sections](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/resources/wf_section) | resource |
| [cato_wf_sub_policy.sub_policies](https://registry.terraform.io/providers/catonetworks/cato/latest/docs/resources/wf_sub_policy) | resource |
| [terraform_data.guard_empty_policy](https://registry.terraform.io/providers/hashicorp/terraform/latest/docs/resources/data) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_allow_empty_policy"></a> [allow\_empty\_policy](#input\_allow\_empty\_policy) | Safety guard: fail planning when the policy JSON contains 0 rules unless explicitly allowed. Protects against a truncated or wrong-tenant export destroying the live policy. Set true only for intentional greenfield/teardown. | `bool` | `false` | no |
| <a name="input_import_from_ids"></a> [import\_from\_ids](#input\_import\_from\_ids) | Brownfield adoption toggle. When true, this module's sections, rules,<br/>sub-policies, and sub-rules are IMPORTED from their existing Cato ids (read<br/>from the same rules JSON export this module already parses) instead of being<br/>created -- adopting a tenant that already contains these objects. When false<br/>(default) the module creates them normally. Requires Terraform >= 1.16.0<br/>(import blocks inside modules). | `bool` | `false` | no |
| <a name="input_section_id_to_start_after"></a> [section\_id\_to\_start\_after](#input\_section\_id\_to\_start\_after) | The ID of the section after which to start adding rules. | `string` | `null` | no |
| <a name="input_wf_rules_json_file_path"></a> [wf\_rules\_json\_file\_path](#input\_wf\_rules\_json\_file\_path) | Path to the json file containing the ifw rule data. | `string` | n/a | yes |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_allow_rules"></a> [allow\_rules](#output\_allow\_rules) | List of rules with ALLOW action |
| <a name="output_block_rules"></a> [block\_rules](#output\_block\_rules) | List of rules with BLOCK action |
| <a name="output_bulk_move_operation"></a> [bulk\_move\_operation](#output\_bulk\_move\_operation) | Details of the bulk move operation |
| <a name="output_cleanup_rule_ids"></a> [cleanup\_rule\_ids](#output\_cleanup\_rule\_ids) | Map of sub-policy name to the id of its cleanup rule (the sub-policy's last rule, API-managed identity). |
| <a name="output_deployment_summary"></a> [deployment\_summary](#output\_deployment\_summary) | Summary statistics of the deployment |
| <a name="output_disabled_rules"></a> [disabled\_rules](#output\_disabled\_rules) | List of disabled rule names |
| <a name="output_enabled_rules"></a> [enabled\_rules](#output\_enabled\_rules) | List of enabled rule names |
| <a name="output_parsed_configuration"></a> [parsed\_configuration](#output\_parsed\_configuration) | Parsed configuration data from the JSON file |
| <a name="output_rule_ids"></a> [rule\_ids](#output\_rule\_ids) | Map of rule names to their IDs |
| <a name="output_rule_names"></a> [rule\_names](#output\_rule\_names) | List of all created rule names |
| <a name="output_rules"></a> [rules](#output\_rules) | Map of all created WAN Firewall rules with their details |
| <a name="output_rules_by_direction"></a> [rules\_by\_direction](#output\_rules\_by\_direction) | Rules organized by direction |
| <a name="output_rules_to_sections_mapping"></a> [rules\_to\_sections\_mapping](#output\_rules\_to\_sections\_mapping) | Mapping of rules to their assigned sections with ordering |
| <a name="output_section_ids"></a> [section\_ids](#output\_section\_ids) | Map of section names to their IDs |
| <a name="output_section_names"></a> [section\_names](#output\_section\_names) | List of all created section names |
| <a name="output_sections"></a> [sections](#output\_sections) | Map of all created WAN Firewall sections with their details |
| <a name="output_sections_to_rules_mapping"></a> [sections\_to\_rules\_mapping](#output\_sections\_to\_rules\_mapping) | Mapping of sections to their assigned rules with ordering |
| <a name="output_sub_policy_ids"></a> [sub\_policy\_ids](#output\_sub\_policy\_ids) | Map of sub-policy names to their IDs |
| <a name="output_sub_policy_scope_rule_ids"></a> [sub\_policy\_scope\_rule\_ids](#output\_sub\_policy\_scope\_rule\_ids) | Map of sub-policy names to the ID of their underlying SUB\_POLICY\_SCOPE rule |
| <a name="output_sub_rule_ids"></a> [sub\_rule\_ids](#output\_sub\_rule\_ids) | Map of sub-rules (keyed "<sub\_policy\_name>::<rule\_name>") to their IDs |
| <a name="output_unmanaged_sub_sections"></a> [unmanaged\_sub\_sections](#output\_unmanaged\_sub\_sections) | Sub-sections present in the JSON that this module cannot yet manage (no cato\_wf\_section sub-policy parenting in the provider). Informational only. |
| <a name="output_unordered_sub_policies"></a> [unordered\_sub\_policies](#output\_unordered\_sub\_policies) | rules\_in\_sections sub-policy rows whose parent section is not in sections[], so cato\_bulk\_wf\_move\_rule does not order them. Informational only. |
| <a name="output_unordered_sub_policy_rules"></a> [unordered\_sub\_policy\_rules](#output\_unordered\_sub\_policy\_rules) | rules\_in\_sections rows that order a rule inside a sub-policy, which cato\_bulk\_wf\_move\_rule does not yet support. Informational only. |
<!-- END_TF_DOCS -->
