# ⚠️ DEPRECATED — `terraform-azurerm-log-analytics-datasource-windows-event`

This module manages the **Log Analytics Windows Event data source** (`azurerm_log_analytics_datasource_windows_event`). Microsoft has announced its retirement.

| Milestone | Date |
|---|---|
| Log Analytics agent (MMA/OMS) **retired** — unsupported, no new OS support, no portal installation | **31 August 2024** |
| After this date, agent data upload **can stop at any time without further notice** | **2 March 2026** |

## What this means in practice

- 🔴 **This resource can still be created, and will simply collect nothing.** It writes a workspace-level
  collection setting that **only the retired agent reads**. The Azure Monitor Agent ignores these settings
  entirely — it is configured by Data Collection Rules. So on a workspace whose machines have moved to AMA,
  a successful apply produces a resource that is real, healthy in state, and inert. **Nothing reports this.**
- **After 2 March 2026 the collection can stop with no notice and no error**, because the ingestion path
  itself is being shut down rather than the resource being removed.
- **The agent cannot be installed from the portal**, is unsupported, and receives no new OS support.
- ℹ️ **One exception, and it is real.** The retirement does not apply to a Log Analytics agent connected
  *exclusively* to an on-premises System Center Operations Manager installation. If that is your topology,
  these settings are still the mechanism.

## Use instead

Data Collection Rules replace workspace-level collection settings, and one rule carries what previously took
many of these resources:

```hcl
module "dcr" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-monitor-data-collection-rule.git?ref=v1.0.0"

  name                = "dcr-windows-baseline"
  resource_group_name = module.rg.name
  location            = module.rg.location
  kind                = "Windows"

  destinations = {
    # A KEYED MAP - the key IS the destination name referenced from data_flow.
    # Note this is not uniform across the block: event_hub is a singular object
    # carrying its own `name` field, while log_analytics and storage_blob are maps.
    log_analytics = {
      law-dest = {
        workspace_resource_id = module.law.id
      }
    }
  }

  data_sources = {
    windows_event_log = {
      security = {
        streams        = ["Microsoft-Event"]
        x_path_queries = ["Security!*[System[(Level=1 or Level=2 or Level=3)]]"]
      }
    }
  }

  data_flow = [{
    streams      = ["Microsoft-Event", "Microsoft-Perf"]
    destinations = ["law-dest"]
  }]
}
```

## Why this module still exists

An estate that has not finished migrating still needs its existing collection settings describable in code —
including to read them into a migration inventory, which is the input to writing the replacement rules. A
module that vanished would make the settings invisible exactly when someone needs to enumerate them. It also
remains the correct mechanism for the SCOM-only topology noted above.

## Migrating

Microsoft documents the end-to-end path at
<https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-migration>, and publishes an AMA
Migration Helper workbook plus a DCR Config Generator that reads existing workspace settings and emits
equivalent rules.

Sequence that keeps you safe:

1. Inventory the existing settings — every one of these resources in your configuration is one line of it.
2. Author the replacement Data Collection Rules and associate them with the machines.
3. Deploy AMA alongside the existing agent and **verify the new data arrives**.
4. Remove the legacy agent from the machines.
5. Only then remove this module's block.

⚠️ Do not reverse steps 3 and 5, and watch for **duplicate ingestion** while both agents run: the two paths
collect independently and you pay for both.

## Removal from this library

This module is retained while migration is in progress. It is not accepting new features; fixes are limited to
what is needed to keep an existing estate manageable and inventoried.
