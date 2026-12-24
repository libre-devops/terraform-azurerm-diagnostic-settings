# Diagnostic settings that ship logs, as this module's do by default. In an HCP Terraform or Terraform Enterprise
# policy set, this checks every azurerm_monitor_diagnostic_setting in a plan, whichever module or resource block it
# comes from. It does not find resources that have no diagnostic setting.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_monitor_diagnostic_setting" "logs_are_shipped" {
  enforcement_level = "advisory"

  enforce {
    condition     = core::length(attrs.enabled_log) > 0
    error_message = "Add an enabled_log block, with category_group set to allLogs where the resource has it, so that there is a record of what the resource did. Ignore this if the resource has only metrics, or if another setting ships its logs."
  }
}
