policytest {
  targets = ["diagnostic_settings.policy.hcl"]
}

# What the module builds when only the required inputs are given.
resource "azurerm_monitor_diagnostic_setting" "module_defaults" {
  attrs = {
    enabled_log    = [{ category_group = "allLogs" }]
    enabled_metric = [{ category = "AllMetrics" }]
  }
}

# Chosen categories are enough.
resource "azurerm_monitor_diagnostic_setting" "one_category" {
  attrs = {
    enabled_log    = [{ category = "AuditEvent" }]
    enabled_metric = []
  }
}

resource "azurerm_monitor_diagnostic_setting" "metrics_only" {
  expect_failure = true
  attrs = {
    enabled_log    = []
    enabled_metric = [{ category = "AllMetrics" }]
  }
}
