# Configures Windows Event Log collection for a Log Analytics workspace via the LEGACY Log Analytics agent (MMA/OMS).
#
# For anything new, prefer a Data Collection Rule with the Azure Monitor Agent —
# terraform-azurerm-monitor-data-collection-rule. This module serves estates still running the legacy agent.
resource "azurerm_log_analytics_datasource_windows_event" "this" {
  # All force-new. The workspace is referenced by NAME, so nothing verifies it exists until apply.
  name                = var.name
  resource_group_name = var.resource_group_name
  workspace_name      = var.workspace_name

  # Case-sensitive channel name; a typo collects nothing and reports no error.
  event_log_name = var.event_log_name

  # Validated non-empty and against the legal severities. "Information" is the expensive one.
  event_types = var.event_types

  dynamic "timeouts" {
    for_each = var.timeouts != null ? [var.timeouts] : []
    content {
      create = try(timeouts.value.create, null)
      read   = try(timeouts.value.read, null)
      update = try(timeouts.value.update, null)
      delete = try(timeouts.value.delete, null)
    }
  }
}
