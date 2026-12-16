# Changelog

## 0.2.0 (2026-12-16)

### Features
- Added brownfield adoption: new `import_from_ids` input (bool, default `false`). When `true`, this module's sections and rules, sub-policies, and sub-rules are IMPORTED from their existing Cato ids (read from the export) instead of created, so a tenant that already holds these objects can be adopted. Requires Terraform >= 1.16.0.

### Fixes
- Preserve the export's real "Default Section" `section_id` so it is adopted on import instead of recreated — the synthesized default-section placeholder no longer clobbers it (fixes `sectionNameAlreadyExists` on apply against a tenant that already has the default section).

## 0.1.1 (2026-12-15)

### Fixes
- Fixed move-rule section resolution: main-policy/sectionless rules (`section_name ""`)
  now resolve to a synthesized default section instead of erroring "section not found".

## 0.1.0 (2026-12-15)

### Breaking Changes
- BREAKING: renamed input `section_to_start_after_id` → `section_id_to_start_after` (provider argument unchanged).

## 0.0.16 (2026-12-13)

### Fixes
- Stop populating the deprecated `enabled` field in the `rule_data` passed to
  `cato_bulk_wf_move_rule`. Rule enablement is managed by `cato_wf_rule.rule.enabled`; the
  move-rule `enabled` is `Optional+Computed` and the provider writes the live value post-apply,
  so omitting it removes the "Attribute Deprecated: use cato_wf_rule.rule.enabled" warning
  without changing enablement or rule ordering. `description` is still supplied.

## 0.0.14 (2026-12-07)

### Fixes
- Supply `enabled`/`description` in `rule_data` from the created `cato_wf_rule`. Both are
  Optional+Computed in the move-rule schema and the provider writes the live API value
  post-apply, which otherwise produced a "was null, but now ..." inconsistent-result on apply.

## 0.0.13 (2026-12-03)

### Changes
- Lower the required Terraform core version to `>= 1.5` (was `>= 1.13`) for broader compatibility.
- README updates (ENG-172967).

## 0.0.12 (2026-12-01)

### Changes
- Require the Cato provider `>= 2.0.1` (was `>= 2.0.0`).

## 0.0.11 (2026-11-24)

### Changes
- Require the Cato provider `>= 2.0.0` (now GA on the Terraform Registry).
- README: replaced the early-access/beta provider notice with a GA notice.

## 0.0.10 (2026-11-04)

### Features
- Sub-policy support (parity with bulk-if-rules): `cato_wf_sub_policy` with embedded
  API-created cleanup rule, `cato_wf_rule.sub_rules` (keyed `<sub_policy_name>::<rule_name>`),
  scope rows ordered via `cato_bulk_wf_move_rule`, shared `rule_bodies` local across
  main/sub/cleanup rules. New outputs: `sub_policy_ids`, `sub_policy_scope_rule_ids`,
  `sub_rule_ids`, `cleanup_rule_ids`, `unmanaged_sub_sections`, `unordered_sub_policies`,
  `unordered_sub_policy_rules`. Legacy (flat) JSON exports are unaffected.
- Requires provider >= 1.3.1 (cato_wf_sub_policy cleanup_rule embed + input-only `at`)
  and `catocli export wf_rules` with sub-policy support.
- Added `allow_empty_policy` safety guard — planning fails when the policy
  JSON contains 0 rules unless explicitly allowed, protecting against
  truncated or wrong-tenant exports mass-destroying a live policy.
- README: brownfield import documentation now covers two options — native
  Terraform `import` blocks (recommended, declarative/previewable) and the
  `catocli import wf_rules_to_tf` imperative alternative.

## 0.0.1 (2025-07-05)

### Features
- Initial bulk wf rule module release

## 0.0.2 (2025-07-12)

### Features
- Fixing versions syntax to point to published provider

## 0.0.4 (2025-07-15)

### Features
- Refactor section data to sort and index by name to support reordering of source json without error
- Updated versions file to reference published provider

## 0.0.5 (2025-07-23)

### Features
- Fixed state management issues with name to id mapping

## 0.0.6 (2025-10-28)

### Features
- Fixed tracking.alert parsing and device_attributes

## 0.0.8 (2025-11-01)

### Features
- Updated required cato provider to 49 and TF version to >= 1.13

## 0.0.9 (2025-11-03)

### Features
- Updated import logic around customService with portrange, and subnet inpur params
