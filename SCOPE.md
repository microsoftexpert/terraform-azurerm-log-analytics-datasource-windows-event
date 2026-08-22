# SCOPE — `terraform-azurerm-log-analytics-datasource-windows-event`

## ⚠️ Deprecated — read DEPRECATED.md first

This module manages the Log Analytics Windows Event data source (`azurerm_log_analytics_datasource_windows_event`). The Log Analytics agent that reads this setting was retired on 31 August 2024, and data upload can stop at any time without notice after 2 March 2026.

For anything new, use `terraform-azurerm-monitor-data-collection-rule`.

## Design intent

Tells a Log Analytics workspace which Windows Event Log channel to collect, and which severities from it. The keystone
`azurerm_log_analytics_datasource_windows_event` is named `this`.

⚠️ **This is the legacy agent collection path.** The resource configures collection for the Log Analytics agent
(MMA/OMS). The current mechanism is a **Data Collection Rule** used with the Azure Monitor Agent —
`terraform-azurerm-monitor-data-collection-rule`. Use this module for an estate still running the legacy agent; use a
DCR for anything new.

The module's substantive contribution is cost visibility. Nothing in Azure objects to a data source that collects a
huge volume of low-value events, so `event_types` is validated against the legal severities and
`collects_information_level` is emitted as a derived flag — Information-level events on a busy channel are usually the
largest single contributor to a workspace's ingestion bill.

## In scope

- `azurerm_log_analytics_datasource_windows_event` — a single keystone resource named `this`.

## Out of scope / consumed by id

- The Log Analytics workspace — owned by `terraform-azurerm-log-analytics-workspace`, consumed by **name**.
- The agent installed on each host — a VM extension concern (`terraform-azurerm-virtual-machine-extension`), not this.
- The modern equivalent — `terraform-azurerm-monitor-data-collection-rule` plus
  `terraform-azurerm-monitor-data-collection-endpoint`.

## Consumes

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` → `name` |
| `workspace_name` | `string` | `terraform-azurerm-log-analytics-workspace` → `name` |
| `event_log_name` | `string` | caller decision — a Windows channel name |
| `event_types` | `set(string)` | caller decision — `Error` / `Warning` / `Information` |

## 🔑 Required Azure RBAC Roles / Permissions

| Scope | Role / permission | Why |
|---|---|---|
| The workspace | **Log Analytics Contributor**, or a custom role with `Microsoft.OperationalInsights/workspaces/datasources/*` | The data source is a child of the workspace. |

## Azure Prerequisites

- The **`Microsoft.OperationalInsights`** resource provider registered on the subscription.
- An existing Log Analytics workspace.
- The **legacy Log Analytics agent** installed on the hosts to be collected from. Without it this record exists and
  collects nothing.
- A verified channel name. Channel names are case-sensitive and a typo collects nothing silently.

## Emits

| Output | Description | Kind |
|---|---|---|
| `id` | The Azure Resource ID of the Windows Event data source | Passthrough |
| `name` | The data source name | Passthrough |
| `workspace_name` | The workspace this data source collects into | Passthrough |
| `event_log_name` | The Windows Event Log channel being collected | Passthrough |
| `event_types` | The severities collected from the channel | Passthrough |
| `collects_information_level` | Derived | Passthrough |
| `retirement_notice` | A fixed reminder that this resource type is retiring, emitted so it appears in plan output and inventory reports rather than only in documentation | Derived |
| `takes_the_workspace_by_name_not_by_id` | Always true, and it is an inconsistency in the provider rather than a choice of this module | Constant |
| `element_validation_and_set_hashing_disagree_on_case` | Always true | Constant |
| `information_severity_dominates_ingestion_cost` | Always true and worth stating because nothing in the plan shows it | Constant |
| `resource_group_name` | The resource group holding the workspace | Passthrough |
| `requires_retired_log_analytics_agent` | Constant true | Constant |
| `misconfiguration_produces_no_error` | Constant true | Constant |
| `applies_to_all_agents_reporting_to_workspace` | Constant true | Constant |

## Provider gotchas

- **Every addressing field is force-new**: `name`, `resource_group_name`, `workspace_name`.
- **The workspace is taken by name**, not by Resource ID, so nothing verifies it exists until apply. Note the family is
  inconsistent about this — `saved-search` takes `log_analytics_workspace_id`, `storage-insights` and `workspace-table`
  take `workspace_id`, and this module takes `workspace_name` plus `resource_group_name`.
- **Channel names are case-sensitive** and must match what Windows exposes exactly. A wrong name is accepted and
  collects nothing, with no error anywhere.
- **The resource type supports no `tags`.**
- Deleting the record stops collection; data already ingested remains for the workspace's retention period.

## Design decisions

- **`event_types` is validated for non-emptiness and against the legal severities**, because an empty set produces a
  data source that collects nothing and a misspelled severity fails only at apply.
- **`collects_information_level` is emitted as a derived boolean** rather than leaving a reviewer to inspect a set. It is
  the single most useful cost signal this resource has, and a policy check can assert on it directly.
- **The legacy-versus-DCR framing leads the documentation.** A module that silently presents a superseded mechanism as
  current wastes the reader's time; naming the modern path first is more useful than describing this one well.
- **No `event_log_name` validation.** Channel names are an open, host-dependent set, so a hard-coded list would reject
  valid values; the description tells the reader to verify against a real host instead.
- Per this module suite's single-primary-resource convention, the keystone resource is named `this`. All argument and
  force-new facts are confirmed against the live provider schema.
