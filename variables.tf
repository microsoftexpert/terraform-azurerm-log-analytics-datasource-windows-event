# ---------------------------------------------------------------------------------------------------------------------
# Primary identity
#
# Tells a Log Analytics workspace which Windows Event Log channel to collect, and which severities from it.
#
# READ FIRST — THIS IS THE LEGACY AGENT COLLECTION PATH. `azurerm_log_analytics_datasource_windows_event` configures
# collection for the Log Analytics agent (MMA/OMS). The current mechanism is a **Data Collection Rule** —
# `terraform-azurerm-monitor-data-collection-rule` — used with the Azure Monitor Agent. Reach for this module when an
# estate still runs the legacy agent; reach for a DCR for anything new.
# ---------------------------------------------------------------------------------------------------------------------

variable "name" {
  description = <<-EOT
    The name of the data source record.

    Immutable: changing it forces a new resource. It is an internal identifier rather than anything the collected
    data carries, so name it after the channel it collects.
  EOT
  type        = string
}

variable "resource_group_name" {
  description = <<-EOT
    The resource group containing the workspace. Wire this from `terraform-azurerm-resource-group`'s `name` output.

    Immutable: changing it forces a new resource.
  EOT
  type        = string
}

variable "workspace_name" {
  description = <<-EOT
    The **name** of the Log Analytics workspace. Wire this from `terraform-azurerm-log-analytics-workspace`'s `name`
    output.

    By name, not by ID — this resource takes no workspace Resource ID, so nothing verifies the workspace exists until
    apply. Note the sibling modules in this family are inconsistent about it: `saved-search` takes
    `log_analytics_workspace_id`, `storage-insights` and `workspace-table` take `workspace_id`, and this module and the
    performance-counter one take `workspace_name` plus `resource_group_name`. The inconsistency is the provider's.

    The provider enforces `^[A-Za-z0-9][A-Za-z0-9-]+[A-Za-z0-9]$` plus a length of 4 to 63: letters,
    digits and hyphens only, and a hyphen may be neither the first nor the last character. Note the
    pattern's middle group is `+` rather than `*`, so the true MINIMUM from the regex alone is three
    characters — the 4-character floor comes from the separate length check, and the two are reported as
    SEPARATE errors, so one bad name can produce two messages.

    Case is diff-suppressed on this field, so a workspace named `MyWorkspace` and a configuration saying
    `myworkspace` do not produce a perpetual diff.

    Immutable: changing it forces a new resource.
  EOT
  type        = string

  validation {
    condition     = can(regex("^[A-Za-z0-9][A-Za-z0-9-]+[A-Za-z0-9]$", var.workspace_name))
    error_message = "workspace_name may contain only letters, digits and hyphens, and may not begin or end with a hyphen. This mirrors the provider's own pattern."
  }

  validation {
    condition     = length(var.workspace_name) >= 4 && length(var.workspace_name) <= 63
    error_message = "workspace_name must be 4 to 63 characters. The provider applies this as a check SEPARATE from the character pattern, so a name that is both too short and badly formed produces two errors rather than one."
  }

  validation {
    condition     = !startswith(lower(trimspace(var.workspace_name)), "/subscriptions/")
    error_message = "workspace_name is the workspace's NAME, not its Resource ID - this resource is one of the few in the family that takes a name rather than an ID. Pass the workspace module's `name` output, not its `id`."
  }
}

variable "event_log_name" {
  description = <<-EOT
    The Windows Event Log channel to collect — for example "System", "Application", or
    "Microsoft-Windows-Sysmon/Operational".

    Channel names are case-sensitive and must match exactly what Windows exposes. A typo produces a data source that
    exists and collects nothing, with no error anywhere — so verify the channel name on a real host first.
  EOT
  type        = string
}

variable "event_types" {
  description = <<-EOT
    The severities to collect from the channel. At least one is required.

    Legal values are "Error", "Warning" and "Information".

    **"Information" is the expensive one.** On a busy channel it can dominate a workspace's ingestion bill and its
    daily quota, and most operational alerting needs Error and Warning only. Add Information deliberately, for a
    channel where you know you need it — not as a default.
  EOT
  type        = set(string)

  validation {
    condition     = length(var.event_types) > 0
    error_message = "event_types must contain at least one severity — a data source collecting no severities collects nothing. The provider enforces MinItems: 1 here, and MinItems is INVISIBLE in the binary schema, so an empty set fails at plan with \"requires 1 item minimum\" and nothing offline predicts it."
  }

  validation {
    condition     = alltrue([for e in var.event_types : contains(["Error", "Warning", "Information"], e)])
    error_message = "event_types entries must each be exactly \"Error\", \"Warning\" or \"Information\". The provider's element validator is CASE-SENSITIVE, so \"error\" is refused - even though its own source comment notes the API backend accepts these case-insensitively, and even though the set's hash function folds case. Configuration is the strict half."
  }

  validation {
    condition = length(var.event_types) == length(distinct([
      for e in var.event_types : lower(e)
    ]))
    error_message = "event_types must not contain two spellings of the same severity. The provider hashes this set case-INSENSITIVELY (set.HashStringIgnoreCase) while validating its elements case-SENSITIVELY, so entries differing only in case collapse into one after the element check has already passed - leaving a set smaller than the one written."
  }
}

# ---------------------------------------------------------------------------------------------------------------------
# Universal tail — this resource type supports no tags
# ---------------------------------------------------------------------------------------------------------------------

variable "timeouts" {
  description = <<-EOT
    Optional operation timeouts (Go duration strings, e.g. "30m").
      create = defaults to 30m
      read   = defaults to 5m
      update = defaults to 30m
      delete = defaults to 30m

    Deleting this stops collection of the channel. Data already ingested is unaffected and remains for the
    workspace's retention period.
  EOT
  type = object({
    create = optional(string)
    read   = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
