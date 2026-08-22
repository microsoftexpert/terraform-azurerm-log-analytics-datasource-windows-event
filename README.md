# ☁️ Azure **Log Analytics Windows Event Data Source** Terraform Module — ⚠️ DEPRECATED

> Collects one Windows Event Log channel into a Log Analytics workspace (`azurerm_log_analytics_datasource_windows_event`). **The agent that reads this setting was retired on 31 August 2024, and upload can stop without notice after 2 March 2026** — use `terraform-azurerm-monitor-data-collection-rule` instead. Targets `hashicorp/azurerm ~> 4.0`.

[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![Provider](https://img.shields.io/badge/azurerm-~%3E%204.0-0078D4?logo=microsoftazure)](https://registry.terraform.io/providers/hashicorp/azurerm/latest)
[![Module](https://img.shields.io/badge/module-v1.0.0-1F6FEB)](https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event)
[![Type](https://img.shields.io/badge/type-standalone-8957E5)](https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event)
[![Resources](https://img.shields.io/badge/1%20resource%20%2F%201%20block-2E7D32)](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_datasource_windows_event)
[![Status](https://img.shields.io/badge/status-deprecated-8A1C1C)](./DEPRECATED.md)

## 🧩 Overview

> ### ⚠️ Read this before anything else
>
> | Milestone | Date |
> |---|---|
> | Log Analytics agent (MMA/OMS) **retired** — unsupported, no new OS support, no portal installation | **31 August 2024** |
> | After this date, agent data upload **can stop at any time without further notice** | **2 March 2026** |
>
> **This resource still applies cleanly and then collects nothing** unless the target machines still run the retired agent — the Azure Monitor Agent ignores workspace-level settings entirely and is configured by Data Collection Rules. For anything new use `terraform-azurerm-monitor-data-collection-rule`.
> See [`DEPRECATED.md`](./DEPRECATED.md) for the migration sequence.


- 🪟 Declares collection of **one Windows Event Log channel** and the severities to take from it, as a keystone resource named `this`.
- ⚠️ **This is the legacy agent path.** The resource configures the Log Analytics agent (MMA/OMS). The current mechanism is a **Data Collection Rule** with the Azure Monitor Agent — `terraform-azurerm-monitor-data-collection-rule`. Use this module for an estate still running the legacy agent.
- 💸 **`Information` is the expensive severity.** On a busy channel it can dominate a workspace's ingestion bill and its daily quota, so `collects_information_level` is emitted as a derived flag.
- 🕳️ **A wrong channel name collects nothing, silently.** Names are case-sensitive and must match what Windows exposes exactly — and nothing errors.
- 🧾 Validates `event_types` as non-empty and against the three legal severities, but deliberately **does not** validate the channel name.
- 📛 Takes the workspace **by name** plus `resource_group_name` — unlike several siblings in this family.

> 💡 **Why it matters:** Everything that goes wrong with this resource is quiet. A misspelled channel produces a data source that exists and collects nothing. Adding `Information` to a chatty channel produces an ingestion bill nobody attributes to a two-line Terraform change. Neither shows up as an error, so the module validates what it can and emits a cost flag for what it can't.

## ❤️ Support this project

If this module saves you time, please consider supporting its continued development:

- ⭐ **Star** the repository on GitHub.
- 🤝 Connect on **LinkedIn**: [linkedin.com/in/microsoftexpert](https://linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee**: [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

---

## 🗺️ Where this fits in the family

```mermaid
flowchart LR
  rg["terraform-azurerm-resource-group"]
  ws["terraform-azurerm-log-analytics-workspace: the family keystone, also owns data-export rules and solutions"]
  cluster["terraform-azurerm-log-analytics-cluster: dedicated cluster for CMK and commitment-tier pricing"]
  cmk["terraform-azurerm-log-analytics-cluster-customer-managed-key: bind the key AFTER the identity is granted on the vault"]
  qp["terraform-azurerm-log-analytics-query-pack"]
  qpq["terraform-azurerm-log-analytics-query-pack-query: name is a GUID, display_name is the label"]
  ls["terraform-azurerm-log-analytics-linked-service: Automation Account OR Cluster, two unrelated links in one resource"]
  lsa["terraform-azurerm-log-analytics-linked-storage-account: redirect ONE data class, by Resource ID, NO keys"]
  si["terraform-azurerm-log-analytics-storage-insights: READ storage. REQUIRES a full-control account KEY."]
  ss["terraform-azurerm-log-analytics-saved-search: query or reusable FUNCTION. Every field force-new."]
  wt["terraform-azurerm-log-analytics-workspace-table: per-table retention and PLAN. The only one of the three with plan."]
  wtcl["terraform-azurerm-log-analytics-workspace-table-custom-log: CREATES a _CL table and owns its columns"]
  wtms["terraform-azurerm-log-analytics-workspace-table-microsoft: six Microsoft tables only. NO plan argument."]
  dwe["terraform-azurerm-log-analytics-datasource-windows-event: LEGACY agent path"]
  dwp["terraform-azurerm-log-analytics-datasource-windows-performance-counter: LEGACY agent path"]
  aa["terraform-azurerm-automation-account"]
  sa["terraform-azurerm-storage-account"]
  kv["terraform-azurerm-key-vault: soft delete AND purge protection REQUIRED"]
  dcr["terraform-azurerm-monitor-data-collection-rule: the MODERN replacement for both datasource modules, and how data reaches a _CL table"]
  ds["terraform-azurerm-monitor-diagnostic-setting: the KEYLESS alternative to storage-insights"]

  rg -->|"resource_group_name, location"| ws
  ws -->|"id, BY ID"| lsa
  ws -->|"id, BY ID"| si
  ws -->|"id as log_analytics_workspace_id"| ss
  ws -->|"id, BY ID"| wt
  ws -->|"id, BY ID"| wtcl
  ws -->|"id, BY ID"| wtms
  ws -->|"id, BY ID"| ls
  ws -->|"name plus resource_group_name, BY NAME"| dwe
  ws -->|"name plus resource_group_name, BY NAME"| dwp
  qp -->|"id, BY ID"| qpq
  aa -->|"id as read_access_id"| ls
  cluster -->|"id as write_access_id, workspace sku must be LACluster"| ls
  cluster -->|"id, plus identity_principal_id feeds the vault grant"| cmk
  kv -->|"key versionless_id, prefer unpinned"| cmk
  sa -->|"ids, no keys"| lsa
  sa -->|"id PLUS a full-control account key"| si
  dcr -->|"prefer this for anything new"| dwe
  dcr -->|"prefer this for anything new"| dwp
  dcr -->|"custom stream writes into the table"| wtcl
  ds -->|"prefer this to avoid the key"| si
  wt -->|"OVERLAP: both own retention on the same table. Pick ONE owner."| wtms

  classDef me fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class ws keystone;
  class cluster,qp,ls,lsa,si,ss,wt,wtcl,wtms,cmk,qpq,dwe,dwp me;
  class rg,aa,sa,kv,dcr,ds sib;
```

## 🧬 What this module builds

```mermaid
flowchart TB
  legacy["READ FIRST: this configures collection for the LEGACY Log Analytics agent, MMA or OMS"]
  modern["the CURRENT mechanism is a Data Collection Rule with the Azure Monitor Agent: terraform-azurerm-monitor-data-collection-rule"]
  when["so use this module for an estate still running the legacy agent, and a DCR for anything new"]
  what["it names ONE Windows Event Log channel and the severities to collect from it"]
  agent["the AGENT ITSELF is out of scope: without it installed on the hosts, this record exists and collects NOTHING"]
  case["event_log_name is CASE-SENSITIVE and must match what Windows exposes exactly. A typo collects nothing, with NO error anywhere."]
  noenum["so it is deliberately NOT validated against a list: channel names are an open host-dependent set, and the description points at verifying on a real host instead"]
  sev["event_types IS validated: non-empty, and each entry one of Error, Warning, Information"]
  info["INFORMATION IS THE EXPENSIVE ONE: on a busy channel it can dominate a workspace's ingestion bill and its daily quota"]
  derived["so collects_information_level is emitted as a derived boolean, the single most useful cost signal this resource has"]
  byname["the workspace is taken BY NAME plus resource_group_name, so nothing verifies it exists until apply"]
  incons["and the family is INCONSISTENT about this: saved-search takes log_analytics_workspace_id, storage-insights and workspace-table take workspace_id. A copied line will not work."]
  notags["every addressing field is force-new, and the resource type supports no tags"]
  this["terraform-azurerm-log-analytics-datasource-windows-event"]
  keystone["azurerm_log_analytics_datasource_windows_event.this"]

  legacy -->|"read this first"| modern
  modern -->|"choose"| when
  when -->|"if legacy"| this
  what -->|"the job"| this
  agent -->|"prerequisite"| what
  case -->|"silent failure"| noenum
  noenum -->|"why no enum"| this
  sev -->|"what IS validated"| info
  info -->|"cost"| derived
  derived -->|"made assertable"| this
  byname -->|"addressing"| incons
  incons -->|"family quirk"| this
  notags -->|"lifecycle"| this
  this -->|"creates"| keystone

  classDef me fill:#0078D4,stroke:#004578,color:#fff;
  classDef keystone fill:#004578,stroke:#001f3f,color:#fff;
  classDef sib fill:#eef2f7,stroke:#b8c4d0,color:#1b1b1b;
  class this me;
  class keystone keystone;
  class legacy,modern,when,what,agent,case,noenum,sev,info,derived,byname,incons,notags sib;
```

**Resource inventory**

| Resource | Count | Notes |
|---|---|---|
| `azurerm_log_analytics_datasource_windows_event.this` | 1 | The keystone. Every addressing field force-new. No tags on this type. |

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/azurerm` | `~> 4.0` |
| Provider block | **None in this module.** The caller configures `provider "azurerm"`, including the mandatory `features {}` block, and supplies authentication. |

**Schema notes that bite** — confirmed against the live provider schema:

- **`name`, `resource_group_name` and `workspace_name` are force-new.**
- **The workspace is taken by name**, not by Resource ID, so nothing verifies it exists until apply.
- **`event_log_name` is case-sensitive** and must match a channel Windows actually exposes. A wrong value is accepted and collects nothing.
- **`event_types` legal values are `Error`, `Warning` and `Information`**, case-sensitive.
- **The resource type supports no `tags`.**
- Deleting the record stops collection; data already ingested remains for the workspace's retention period.

## 🔑 Required Azure RBAC Roles / Permissions

| Scope | Role / permission | Why |
|---|---|---|
| The workspace | **Log Analytics Contributor**, or a custom role with `Microsoft.OperationalInsights/workspaces/datasources/*` | The data source is a child of the workspace. |

> ⚠️ Note the cost consequence rather than a security one: whoever can apply this configuration can add `Information` collection to a high-volume channel across every agent-connected host, which is a bill change rather than an access change. Worth the same review attention.

## Azure Prerequisites

- The **`Microsoft.OperationalInsights`** resource provider registered on the subscription.
- An existing Log Analytics workspace.
- **The legacy Log Analytics agent installed on the hosts to be collected from.** Without it this record exists and collects nothing — the module cannot install or verify it.
- A **verified** channel name. Confirm it against a real host before committing (example 4).

## 📁 Module Structure

```
terraform-azurerm-log-analytics-datasource-windows-event/
├── providers.tf   # required_version + the pinned azurerm provider. No provider block.
├── variables.tf   # name, resource_group_name, workspace_name, event_log_name, event_types, timeouts
├── main.tf        # the keystone azurerm_log_analytics_datasource_windows_event.this
├── outputs.tf     # id, name, workspace_name, channel, severities, collects_information_level
├── README.md      # this document
├── SCOPE.md       # the cross-module contract
├── LICENSE        # MIT
└── .gitignore
```

## ⚙️ Quick Start

```hcl
provider "azurerm" {
  features {}
}

module "system_errors" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event.git?ref=v1.0.0"

  name                = "system-errors"
  resource_group_name = module.rg.name
  workspace_name      = module.law.name

  event_log_name = "System"
  event_types    = ["Error", "Warning"]
}
```

> ℹ️ The caller configures the provider, its authentication, and the mandatory `features {}` block. This module declares none of them.

> 💡 `Error` and `Warning` without `Information` is the sensible default shape — see example 3.

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| `resource_group_name` | `string` | `terraform-azurerm-resource-group` → `name` |
| `workspace_name` | `string` | `terraform-azurerm-log-analytics-workspace` → `name` |
| `event_log_name` | `string` | caller decision — a Windows channel name |
| `event_types` | `set(string)` | caller decision — `Error` / `Warning` / `Information` |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | The data source's Resource ID. | imports, policy checks |
| `name` | The record name. Force-new. | review |
| `workspace_name` | The workspace collected into. | review |
| `event_log_name` | The channel being collected. | review, troubleshooting |
| `event_types` | The severities collected. | review |
| `collects_information_level` | Derived — the main ingestion-cost signal. | cost review, policy checks |

## 📚 Example Library

Values these examples reference but do not create are declared inputs:

```hcl
variable "event_hub_id" {
  description = "event hub id of an existing resource these examples reference."
  type        = string
}

variable "storage_account_id" {
  description = "storage account id of an existing resource these examples reference."
  type        = string
}
```

Values these examples reference but do not create are declared inputs:

```hcl
variable "virtual_machine_id" {
  description = "virtual machine id of an existing resource these examples reference."
  type        = string
}
```

<details><summary><strong>1 · Prefer a Data Collection Rule for anything new</strong></summary>

```hcl
# NOT this module. The modern collection mechanism.
module "windows_events_dcr" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-monitor-data-collection-rule.git?ref=v1.0.0"

  # name, resource_group_name and location are REQUIRED by that module.
  name                = "dcr-windows-events"
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "Windows" # a Windows rule cannot carry syslog data sources
  # The data_sources block is what actually replaces THIS module. Without it the
  # rule applies cleanly and collects nothing.
  data_sources = {
    windows_event_log = {
      security = {
        streams        = ["Microsoft-Event"]
        x_path_queries = ["Security!*[System[(Level=1 or Level=2 or Level=3)]]"]
      }
    }
  }

  destinations = {
    event_hub = { event_hub_id = var.event_hub_id, name = "stream-out" }
    storage_blob = {
      archive = {
        container_name     = "raw-logs"
        storage_account_id = var.storage_account_id
      }
    }
  }

  data_flow = [
    {
      streams      = ["Microsoft-Event"]
      destinations = ["stream-out", "archive"]
    }
  ]
  # ...targets the Azure Monitor Agent, supports transformations, and is where Azure is investing
}
```

> 💡 A Data Collection Rule with the Azure Monitor Agent supersedes this resource: it supports filtering and transformation at collection time, applies to a defined set of resources rather than "whatever has the agent", and is the path Microsoft is developing.

> ℹ️ This example is first because a reader arriving at this module for a greenfield deployment should be redirected before learning its details. The module exists for estates still running the legacy agent.
</details>

<details><summary><strong>2 · The minimal useful call</strong></summary>

```hcl
module "system_errors" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event.git?ref=v1.0.0"

  name                = "system-errors"
  resource_group_name = module.rg.name
  workspace_name      = module.law.name

  event_log_name = "System"
  event_types    = ["Error", "Warning"]
}
```

> ℹ️ Five inputs, no optional configuration. The record applies to every host reporting to the workspace via the legacy agent — there is no per-host scoping here, which is one of the things a DCR adds.
</details>

<details><summary><strong>3 · `Information` is the expensive severity</strong></summary>

```hcl
# ✅ Operational alerting rarely needs more than this.
event_types = ["Error", "Warning"]
```

```hcl
# ⚠️ On a busy channel this can dominate the workspace bill and its daily quota.
event_types = ["Error", "Warning", "Information"]
```

> ⚠️ Information-level events are by far the highest-volume category on most channels, and the volume multiplies by host count. A two-line change here can move a workspace's monthly cost materially.

> 💡 Add it deliberately, for a channel where you know you need it — for instance a specific application channel during an investigation — rather than as a default. `collects_information_level` is emitted so a cost review can find every instance.
</details>

<details><summary><strong>4 · A wrong channel name collects nothing, silently</strong></summary>

```hcl
# ⚠️ Accepted. Applies cleanly. Collects nothing, forever.
event_log_name = "system"          # wrong case
event_log_name = "Sytem"           # typo
event_log_name = "Microsoft-Windows-Sysmon/Operation"  # not the real channel name
```

> ⚠️ Channel names are **case-sensitive** and must match exactly what Windows exposes. Nothing in Azure or Terraform validates them, so a wrong value produces a data source that looks correct in every plan and every state file and never collects a single event.

> 💡 Verify on a real host first — `Get-WinEvent -ListLog *` in PowerShell lists the exact names. That is the only gate available.

> ℹ️ This is why `event_log_name` is deliberately **not** validated against a list: channel names are an open, host-dependent set, especially for application and `Microsoft-Windows-*/Operational` channels, so any hard-coded list would reject valid values.
</details>

<details><summary><strong>5 · What `event_types` validation does catch</strong></summary>

```hcl
# ❌ Rejected at plan — empty.
event_types = []
```

```text
Error: Invalid value for variable

  event_types must contain at least one severity — a data source collecting no
  severities collects nothing.
```

```hcl
# ❌ Rejected at plan — wrong case.
event_types = ["error"]
```

```text
Error: Invalid value for variable

  event_types entries must each be one of: Error, Warning, Information
  (case-sensitive).
```

> 💡 Unlike channel names, the severity set genuinely is closed and small, so validating it is safe and catches the two realistic mistakes: an empty set, and lower-case values copied from a log line.
</details>

<details><summary><strong>6 · The agent is the real prerequisite</strong></summary>

```hcl
# This module configures WHAT to collect. Something else has to be collecting.
module "mma_extension" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-virtual-machine-extension.git?ref=v1.0.0"
  name                         = "mma-extension-example"
  publisher                    = "publisher"
  type                         = "type"
  type_handler_version         = "type-handler-version"
  virtual_machine_id           = var.virtual_machine_id
}
```

> ⚠️ Without the agent on a host, this record has no effect on that host — and there is no error, no warning, and nothing in the data source's state to indicate it. The symptom is simply less data than expected.

> 💡 If some hosts report and others do not, the difference is almost always agent installation rather than this configuration.
</details>

<details><summary><strong>7 · The workspace is referenced by name</strong></summary>

```hcl
resource_group_name = module.rg.name
workspace_name      = module.law.name   # ⚠️ by NAME, not by ID
```

> ⚠️ Nothing verifies the workspace exists until apply. Wiring both values from their modules' outputs at least makes the dependency real, so ordering is implicit — hard-coding either is where this goes wrong.

> ℹ️ The family is inconsistent here: `saved-search` takes `log_analytics_workspace_id`, while `storage-insights`, `linked-storage-account` and `workspace-table` take `workspace_id`. A line copied from any of those will not work in this module.
</details>

<details><summary><strong>8 · Several channels, keyed</strong></summary>

```hcl
locals {
  channels = {
    system      = { channel = "System", types = ["Error", "Warning"] }
    application = { channel = "Application", types = ["Error", "Warning"] }
    sysmon      = { channel = "Microsoft-Windows-Sysmon/Operational", types = ["Error", "Warning", "Information"] }
  }
}

module "windows_events" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event.git?ref=v1.0.0"
  for_each = local.channels

  name                = each.key
  resource_group_name = module.rg.name
  workspace_name      = module.law.name

  event_log_name = each.value.channel
  event_types    = each.value.types
}
```

> 💡 Keyed by a stable string, so adding a fourth channel never re-indexes the others — which matters here because every addressing field is force-new.

> ⚠️ Note `sysmon` is the one entry collecting `Information`, and that is deliberate: Sysmon's useful signal is largely at Information level. It is also the entry a cost review should look at first.
</details>

<details><summary><strong>9 · Every addressing field is force-new</strong></summary>

```text
  ~ resource "azurerm_log_analytics_datasource_windows_event" "this" {
      ~ workspace_name = "law-old" -> "law-new" # forces replacement
    }
```

> ℹ️ `name`, `resource_group_name` and `workspace_name` all force replacement. That is cheap — the record is configuration, not data — and collection resumes once it is recreated.

> 💡 `event_log_name` and `event_types` update in place, which is what makes adding or removing a severity a routine change.
</details>

<details><summary><strong>10 · Deleting stops collection, not data</strong></summary>

```text
# module.system_errors.azurerm_log_analytics_datasource_windows_event.this will be destroyed
```

> ℹ️ Collection of that channel stops. Events already ingested remain in the workspace for its retention period and are still queryable.

> ⚠️ So a destroy is a way to stop paying for a channel, not a way to remove what it already collected. For that, retention is the lever — `terraform-azurerm-log-analytics-workspace-table`.
</details>

<details><summary><strong>11 · What a cost review should assert</strong></summary>

```hcl
output "windows_event_cost_shape" {
  value = {
    for k, m in module.windows_events : k => {
      channel     = m.event_log_name
      severities  = m.event_types
      information = m.collects_information_level # justify every true
    }
  }
}
```

> 💡 `collects_information_level` is a derived boolean rather than something a reviewer has to spot inside a set. It is the single most useful cost signal this resource type has.

> 🔒 A useful policy rule: `information == true` requires a named justification, because the volume scales with host count and nothing about the diff hints at the magnitude.
</details>

<details><summary><strong>12 · 🏗️ End-to-end composition</strong></summary>

```hcl
provider "azurerm" {
  features {}
}

module "rg" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-resource-group.git?ref=v1.0.0"

  name     = "rg-observability-prod"
  location = "eastus"
}

module "law" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-workspace.git?ref=v1.0.0"

  name                = "law-observability-prod"
  resource_group_name = module.rg.name
  location            = module.rg.location

  daily_quota_gb = 50 # a real guard against a runaway Information-level collector
}

# 1 · Legacy-agent event collection — Error and Warning only, except where justified.
locals {
  channels = {
    system      = { channel = "System", types = ["Error", "Warning"] }
    application = { channel = "Application", types = ["Error", "Warning"] }
  }
}

module "windows_events" {
  source   = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-datasource-windows-event.git?ref=v1.0.0"
  for_each = local.channels

  name                = each.key
  resource_group_name = module.rg.name
  workspace_name      = module.law.name

  event_log_name = each.value.channel
  event_types    = each.value.types
}

# 2 · Per-table retention keeps the collected data affordable long-term.
module "event_retention" {
  source = "git::https://github.com/microsoftexpert/terraform-azurerm-log-analytics-workspace-table.git?ref=v1.0.0"

  workspace_id = module.law.id
  name         = "Event"

  retention_in_days       = 30
  total_retention_in_days = 365
}

output "windows_event_collection" {
  value = {
    channels    = { for k, m in module.windows_events : k => m.event_log_name }
    information = [for k, m in module.windows_events : k if m.collects_information_level] # expect []
  }
}
```

> 🔒 What the composition gets right: no channel collects `Information` without a reason, the workspace carries a `daily_quota_gb` as a hard backstop, and the collected data ages into cheap retention rather than sitting interactive for a year.

> ⚠️ What no plan will tell you: whether the agent is installed on the hosts you care about, and whether each channel name is spelled the way Windows spells it. Both produce silence rather than errors — see examples 4 and 6.

> 💡 For a greenfield estate, replace step 1 with a Data Collection Rule (example 1). This shape is for what already exists.
</details>

## 📥 Inputs

| Input | Type | Default | Notes |
|---|---|---|---|
| `name` | `string` | — | **Required.** Force-new. |
| `resource_group_name` | `string` | — | **Required.** Force-new. The workspace's group. |
| `workspace_name` | `string` | — | **Required.** Force-new. By **name**, not ID. |
| `event_log_name` | `string` | — | **Required.** Case-sensitive. ⚠️ Not validated — a typo collects nothing. |
| `event_types` | `set(string)` | — | **Required.** Non-empty; `Error` / `Warning` / `Information`, validated. |
| `timeouts` | `object(...)` | `null` | `create` / `read` / `update` / `delete`. |

<details><summary><strong>Full schemas</strong></summary>

```hcl
variable "event_log_name" {
  type = string
  # 💡 Case-sensitive, and must match exactly what Windows exposes. A typo produces a data source that
  #    exists and collects NOTHING, with no error anywhere — verify with Get-WinEvent -ListLog * first.
  # Deliberately NOT validated against a list: channel names are an open, host-dependent set.
}

variable "event_types" {
  type = set(string)
  # Validated non-empty, and each entry against Error | Warning | Information (case-sensitive).
  # ⚠️ "Information" is the expensive one: on a busy channel it can dominate a workspace's ingestion
  #    bill and its daily quota, multiplied by host count. Add it deliberately, per channel.
}
```
</details>

## 🧾 Outputs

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

> 🔒 Nothing sensitive is accepted or emitted. This module carries collection configuration only.

## 🧠 Architecture Notes

- **The legacy-versus-DCR framing leads the documentation deliberately.** A module that presents a superseded mechanism as current wastes the reader's time; redirecting a greenfield caller to `terraform-azurerm-monitor-data-collection-rule` before describing this resource's details is more useful than describing them well.

- **Every failure mode here is silence.** A misspelled channel, a missing agent, or a workspace name that does not resolve until apply — none of these produce a signal a plan can show. The module's response is to validate the one closed set it can (`event_types`) and to state plainly where validation is impossible.

- **The channel name is unvalidated on purpose.** Application and `Microsoft-Windows-*/Operational` channels are host-dependent and open-ended, so any hard-coded list would reject valid values. Pointing the reader at `Get-WinEvent -ListLog *` is more honest than a partial enum.

- **`Information` is the cost story, and it scales with hosts rather than with the diff.** A one-line addition applies to every agent-connected machine, which is why it is surfaced as a derived boolean rather than left inside a set for a reviewer to notice.

- **There is no per-host scoping.** The record applies to whatever reports to the workspace via the legacy agent. Scoping collection to a defined set of resources is one of the concrete things a Data Collection Rule adds.

- **The workspace reference differs from its siblings** — `workspace_name` plus `resource_group_name` here, versus `workspace_id` or `log_analytics_workspace_id` elsewhere in this family. Documented because a copied line fails rather than misbehaves.

- **Force-new is cheap.** The record is configuration, so replacement pauses collection briefly and loses nothing already ingested.

- **No `tags`.** Tag the workspace instead.

## 🧱 Design Principles

| Concern | Secure default (empty call) | Opt-out (caller must type it) |
|---|---|---|
| Collection mechanism | the modern DCR path named first, before this module's details | use the legacy agent path, knowingly |
| Ingestion cost | no default severities — the caller chooses, and `Information` is called out | collect `Information`, justified |
| Cost visibility | `collects_information_level` emitted for policy assertion | — |
| Empty configuration | an empty `event_types` rejected at plan | — |
| Unvalidatable input | the channel name's silent-failure mode stated, with a verification command | — |
| Prerequisites | the agent named as a real prerequisite, not assumed | — |
| Secrets | none accepted, none emitted | — |

- Before applying: verify the channel name on a real host. Nothing else will.
- Before applying: confirm the legacy agent is installed where you expect data from.
- Before adding `Information`: check the channel's volume, and consider the workspace's `daily_quota_gb`.
- For a new estate: use a Data Collection Rule instead.

## 🚀 Runbook

```bash
terraform init -backend=false
terraform validate
terraform fmt -check
```

- Pin the source to a tag — `?ref=v1.0.0` — never a branch.
- Plan-only from here. A human applies from CI.
- ⚠️ **After apply, confirm events are arriving.** A wrong channel name or a missing agent both produce a clean apply and no data.
- ⚠️ Treat adding `Information` as a cost change requiring the same review as a capacity change.
- ℹ️ Adding or removing a severity is an in-place update; only the addressing fields force replacement.

## 🧪 Testing

`terraform validate` and `terraform fmt -check` are the offline gate. They confirm:

- the five required inputs are present and typed correctly;
- `event_types` is non-empty and every entry is `Error`, `Warning` or `Information`;
- the `timeouts` value is an object of Go duration strings - but note that a key the type does not declare is SILENTLY DISCARDED rather than refused, so a misspelling here produces no error anywhere and the provider default quietly applies;
- the module declares no `provider` block.

What only `plan` and `apply` exercise:

- whether the workspace exists — it is referenced by name.

What **no** Terraform command checks at any stage, and which is where this resource actually goes wrong:

- **whether `event_log_name` names a real channel.** A typo applies cleanly and collects nothing;
- **whether the legacy agent is installed** on the hosts you expect data from;
- whether the resulting ingestion volume is affordable. `collects_information_level` flags the risk; only the bill confirms it.

## 💬 Example Output

```text
Outputs:

collects_information_level = false
event_log_name             = "System"
event_types                = ["Error", "Warning"]
id                         = "/subscriptions/00000000-.../workspaces/law-observability-prod/dataSources/system-errors"
name                       = "system-errors"
workspace_name             = "law-observability-prod"
```

> 💡 `collects_information_level = false` is the shape to expect for an operational channel. `true` should have a reason recorded somewhere.

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| No events arrive at all | The channel name is wrong — case or spelling. | Verify with `Get-WinEvent -ListLog *` (example 4). |
| Events arrive from some hosts only | The legacy agent is not installed everywhere. | Install it; this module cannot (example 6). |
| Ingestion cost rose sharply | `Information` was added to a busy channel. | Remove it, or accept and record why (example 3). |
| The workspace hit its daily quota | Same cause, usually. | Check `collects_information_level` across all records (example 11). |
| Plan rejects `event_types` as empty | A data source collecting nothing. | Name at least one severity (example 5). |
| Plan rejects a severity value | Wrong case — the values are case-sensitive. | Use `Error` / `Warning` / `Information`. |
| Apply fails saying the workspace was not found | It is referenced by name, and the name is wrong or it does not exist yet. | Wire `workspace_name` from the workspace module (example 7). |
| Copied a workspace line from a sibling and it failed | This module uses `workspace_name` + `resource_group_name`. | See example 7. |
| A small edit replaced the record | An addressing field is force-new. | Expected and cheap (example 9). |
| Old events vanished after a destroy | They did not — a destroy stops collection only. | Retention governs existing data (example 10). |
| Wanted to collect from specific hosts only | This resource has no per-host scoping. | Use a Data Collection Rule (example 1). |

## 🔗 Related Docs

- [`azurerm_log_analytics_datasource_windows_event`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/log_analytics_datasource_windows_event) — provider documentation for this resource.
- [`azurerm_monitor_data_collection_rule`](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/monitor_data_collection_rule) — the modern replacement, and where new work belongs.
- [Azure Monitor Agent migration](https://learn.microsoft.com/azure/azure-monitor/agents/azure-monitor-agent-migration) — moving off the legacy agent.
- [Windows event log data sources in Log Analytics](https://learn.microsoft.com/azure/azure-monitor/agents/data-sources-windows-events) — what the agent collects and how.
- Sibling modules in this family: `terraform-azurerm-log-analytics-workspace`, `terraform-azurerm-log-analytics-datasource-windows-performance-counter`, `terraform-azurerm-log-analytics-workspace-table`.
- This module's [`SCOPE.md`](./SCOPE.md).

> 💙 *"Infrastructure as Code should be standardized, consistent, and secure."*
