# Plan-time tests for the module. The azurerm provider is mocked, so no credentials, no
# features block, and no cloud calls are needed:
#   terraform init -backend=false && terraform test

mock_provider "azurerm" {}

variables {
  # Module-level default destination: every setting ships here unless it overrides.
  log_analytics_workspace_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.OperationalInsights/workspaces/log-ldo-uks-tst-001"

  diagnostic_settings = {
    "vnet" = { target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-001" }
  }
}

run "ships_all_logs_and_metrics_by_default" {
  command = plan

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["vnet"].enabled_log) == 1 && one(azurerm_monitor_diagnostic_setting.this["vnet"].enabled_log).category_group == "allLogs"
    error_message = "By default a setting should enable all logs via the allLogs category group."
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.this["vnet"].enabled_metric).category == "AllMetrics"
    error_message = "By default a setting should enable all metrics via AllMetrics."
  }
}

run "name_defaults_to_diag_prefix_and_destination_inherited" {
  command = plan

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["vnet"].name == "diag-vnet-ldo-uks-tst-001"
    error_message = "name should default to diag-<target resource name>."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["vnet"].log_analytics_workspace_id == var.log_analytics_workspace_id
    error_message = "The setting should inherit the module-level Log Analytics workspace default."
  }
}

run "explicit_categories_when_all_disabled" {
  command = plan

  variables {
    diagnostic_settings = {
      "kv" = {
        target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-ldo-uks-tst-001"
        name               = "diag-kv-audit"
        enable_all_logs    = false
        enable_all_metrics = false
        enabled_logs       = [{ category = "AuditEvent" }]
        enabled_metrics    = [{ category = "AllMetrics" }]
      }
    }
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.this["kv"].enabled_log).category == "AuditEvent" && azurerm_monitor_diagnostic_setting.this["kv"].name == "diag-kv-audit"
    error_message = "With enable_all_logs = false the explicit enabled_logs categories should be used, and an explicit name honoured."
  }
}

run "rejects_log_entry_with_both_category_and_group" {
  command = plan

  variables {
    diagnostic_settings = {
      "bad" = {
        target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet"
        enable_all_logs    = false
        enabled_logs       = [{ category = "AuditEvent", category_group = "allLogs" }]
      }
    }
  }

  expect_failures = [var.diagnostic_settings]
}

run "rejects_invalid_destination_type" {
  command = plan

  variables {
    log_analytics_destination_type = "SomethingElse"
  }

  expect_failures = [var.log_analytics_destination_type]
}

# azurerm 5 removed the deprecated metric block (and the retention_policy blocks) in favour of
# enabled_metric, so explicit metric categories must reach the resource as enabled_metric blocks.
run "explicit_metrics_reach_enabled_metric" {
  command = plan

  variables {
    diagnostic_settings = {
      "kv" = {
        target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-ldo-uks-tst-001"
        enable_all_logs    = false
        enabled_logs       = [{ category_group = "audit" }]
        enable_all_metrics = false
        enabled_metrics    = [{ category = "AllMetrics" }]
      }
    }
  }

  assert {
    condition     = length(azurerm_monitor_diagnostic_setting.this["kv"].enabled_metric) == 1 && one(azurerm_monitor_diagnostic_setting.this["kv"].enabled_metric).category == "AllMetrics"
    error_message = "Each enabled_metrics entry should become an enabled_metric block, the only metric block in azurerm 5."
  }

  assert {
    condition     = one(azurerm_monitor_diagnostic_setting.this["kv"].enabled_log).category_group == "audit" && one(azurerm_monitor_diagnostic_setting.this["kv"].enabled_log).category == null
    error_message = "An enabled_logs entry with only category_group should reach enabled_log with category unset."
  }
}

run "timeouts_reach_the_setting" {
  command = plan

  variables {
    diagnostic_settings = {
      "vnet" = {
        target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.Network/virtualNetworks/vnet-ldo-uks-tst-001"
        timeouts           = { create = "45m", delete = "40m" }
      }
      "kv" = {
        target_resource_id = "/subscriptions/0000/resourceGroups/rg/providers/Microsoft.KeyVault/vaults/kv-ldo-uks-tst-001"
        timeouts           = { read = "10m", update = "20m" }
      }
    }
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.create == "45m" && azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.delete == "40m"
    error_message = "A setting's create and delete timeouts should reach the resource."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.read == null && azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.update == null
    error_message = "Timeouts the caller leaves out should stay unset, so the provider's defaults apply."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["kv"].timeouts.read == "10m" && azurerm_monitor_diagnostic_setting.this["kv"].timeouts.update == "20m"
    error_message = "A setting's read and update timeouts should reach the resource."
  }

  assert {
    condition     = azurerm_monitor_diagnostic_setting.this["kv"].timeouts.create == null
    error_message = "One setting's timeouts should not leak into another's."
  }
}

run "timeouts_unset_by_default" {
  command = plan

  assert {
    condition = (
      azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.create == null &&
      azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.read == null &&
      azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.update == null &&
      azurerm_monitor_diagnostic_setting.this["vnet"].timeouts.delete == null
    )
    error_message = "No timeout should be set unless the caller sets one."
  }
}
