provider "azurerm" {
  features {}

  # azurerm 5 registers no resource providers by default, so name the ones this example needs:
  # diagnostic settings, the Key Vault and public IP targets, and the workspace destinations.
  resource_providers_to_register = [
    "Microsoft.Insights",
    "Microsoft.KeyVault",
    "Microsoft.Network",
    "Microsoft.OperationalInsights",
  ]

  storage_use_azuread = true
  use_oidc            = true
}
