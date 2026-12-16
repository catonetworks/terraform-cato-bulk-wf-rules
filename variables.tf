## Config Data Directory and File Names
variable "wf_rules_json_file_path" {
  type        = string
  description = "Path to the json file containing the ifw rule data."
}

variable "section_id_to_start_after" {
  type        = string
  description = "The ID of the section after which to start adding rules."
  default     = null
}


variable "allow_empty_policy" {
  type        = bool
  default     = false
  description = "Safety guard: fail planning when the policy JSON contains 0 rules unless explicitly allowed. Protects against a truncated or wrong-tenant export destroying the live policy. Set true only for intentional greenfield/teardown."
}

variable "import_from_ids" {
  type        = bool
  default     = false
  description = <<-EOT
    Brownfield adoption toggle. When true, this module's sections, rules,
    sub-policies, and sub-rules are IMPORTED from their existing Cato ids (read
    from the same rules JSON export this module already parses) instead of being
    created -- adopting a tenant that already contains these objects. When false
    (default) the module creates them normally. Requires Terraform >= 1.16.0
    (import blocks inside modules).
  EOT
}
