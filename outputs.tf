output "id" {
  description = "The Azure Resource ID of the Windows Event data source."
  value       = azurerm_log_analytics_datasource_windows_event.this.id
}

output "name" {
  description = "The data source name. Force-new."
  value       = azurerm_log_analytics_datasource_windows_event.this.name
}

output "workspace_name" {
  description = "The workspace this data source collects into. Referenced by name, not by ID."
  value       = azurerm_log_analytics_datasource_windows_event.this.workspace_name
}

output "event_log_name" {
  description = "The Windows Event Log channel being collected."
  value       = azurerm_log_analytics_datasource_windows_event.this.event_log_name
}

output "event_types" {
  description = "The severities collected from the channel."
  value       = azurerm_log_analytics_datasource_windows_event.this.event_types
}

# Emitted so a cost review can find the expensive collectors without reading every configuration. Information-level
# events on a busy channel can dominate a workspace's ingestion bill and its daily quota.
output "collects_information_level" {
  description = "Derived. True means Information-level events are collected, which is usually the largest contributor to ingestion volume for a channel — worth justifying per data source."
  value       = contains(var.event_types, "Information")
}

output "retirement_notice" {
  description = "A fixed reminder that this resource type is retiring, emitted so it appears in plan output and inventory reports rather than only in documentation."
  value       = "The Log Analytics agent that reads this setting was retired 2024-08-31; upload can stop without notice after 2026-03-02. The Azure Monitor Agent ignores workspace-level settings. Migrate to terraform-azurerm-monitor-data-collection-rule."
}

# --- Facts verified in the provider source, consequential and inferable from nothing else -----------

output "takes_the_workspace_by_name_not_by_id" {
  value       = true
  description = "Always true, and it is an inconsistency in the provider rather than a choice of this module. This resource identifies its workspace with `workspace_name` plus `resource_group_name`, while siblings in the same family take a Resource ID - `saved-search` uses `log_analytics_workspace_id`, `storage-insights` and `workspace-table` use `workspace_id`. Two consequences: nothing creates a Terraform dependency on the workspace, so ordering must be arranged by the caller; and nothing verifies the workspace exists until apply."
}

output "element_validation_and_set_hashing_disagree_on_case" {
  value       = true
  description = "Always true. `event_types` validates its elements CASE-SENSITIVELY (\"error\" is refused) while hashing the set CASE-INSENSITIVELY, and the provider's own source comment notes the API accepts these values case-insensitively. So configuration is the strict half: two entries differing only in case pass the element check and then collapse into one, leaving a set smaller than the one written. This module refuses that combination rather than letting it silently shrink."
}

output "information_severity_dominates_ingestion_cost" {
  value       = true
  description = "Always true and worth stating because nothing in the plan shows it. Of the three legal severities, Information is by far the highest-volume on a busy Windows channel and can dominate a workspace's ingestion bill and daily cap on its own. Error and Warning cover most operational alerting. There is no sampling or filtering on this resource - selecting a severity collects all of it."
}

output "resource_group_name" {
  description = "The resource group holding the workspace. Emitted because this resource identifies its parent by NAME plus resource group rather than by Resource ID, so a consumer that needs to locate the workspace has to reassemble both halves."
  value       = azurerm_log_analytics_datasource_windows_event.this.resource_group_name
}

output "requires_retired_log_analytics_agent" {
  description = "Constant true. This resource writes workspace-level collection settings for the Log Analytics agent (MMA/OMS), which Microsoft retired on 31 August 2024, and Microsoft has further stated that cloud ingestion from that agent can stop at any time without further notice after 2 March 2026. A record created here is configuration for a collection path that may already have been switched off at the service end, and nothing in the resource, the plan or the state will say so - the symptom is missing events. The supported replacement is a Data Collection Rule with the Azure Monitor Agent, which ignores workspace-level settings entirely. This module deliberately does not REJECT the resource: an existing owner must still be able to read, tune and destroy a record, and a validation failure would block terraform destroy as well as apply."
  value       = true
}

output "misconfiguration_produces_no_error" {
  description = "Constant true. Azure accepts whatever `event_log_name` it is given; nothing checks it against the channels that actually exist on the target hosts, because that set depends on each host's roles, features and installed applications. A typo, a wrong case, or a channel present on some hosts and not others all produce a record that applies cleanly and collects nothing, indefinitely. There is no error, no warning, and nothing in state to indicate it. Verification is a post-apply step: query the Event table for the channel and check `wevtutil el` on a representative host."
  value       = true
}

output "applies_to_all_agents_reporting_to_workspace" {
  description = "Constant true. The resource schema carries no per-host, per-scope or per-resource selector of any kind: the record configures collection for every machine reporting to the workspace through the legacy agent. Ingestion cost therefore scales with agent count rather than with anything visible in this configuration, and there is no way to pilot a channel on a subset of hosts - which matters most for the Security channel and for Information-level events. Scoping collection to a defined set of resources is one of the concrete things a Data Collection Rule adds."
  value       = true
}
