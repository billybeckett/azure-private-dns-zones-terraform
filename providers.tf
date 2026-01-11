# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║                              PROVIDERS.TF                                     ║
# ║                                                                               ║
# ║  This file configures Terraform and the Azure Resource Manager (azurerm)     ║
# ║  provider. It defines version constraints and provider-specific settings.    ║
# ║                                                                               ║
# ║  SUPPORTED AZURE CLOUDS:                                                      ║
# ║  - public       : Azure Commercial Cloud (default)                           ║
# ║  - usgovernment : Azure Government Cloud (US Gov)                            ║
# ║  - china        : Azure China Cloud (21Vianet)                               ║
# ║                                                                               ║
# ║  CUSTOMIZATION:                                                               ║
# ║  - Set azure_environment in terraform.tfvars for Gov/China clouds            ║
# ║  - Subscription is configured via variables (terraform.tfvars)               ║
# ║  - Provider version can be pinned for production stability                   ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

# ------------------------------------------------------------------------------
# TERRAFORM CONFIGURATION BLOCK
# ------------------------------------------------------------------------------
# Defines the required Terraform version and provider dependencies.
# This ensures consistent behavior across different environments.
# ------------------------------------------------------------------------------
terraform {
  # Minimum Terraform version required
  # Upgrade Terraform if you see version-related errors
  required_version = ">= 1.0.0"

  # Provider requirements
  # Terraform will download these providers during 'terraform init'
  required_providers {
    # Azure Resource Manager provider
    # Documentation: https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs
    azurerm = {
      source  = "hashicorp/azurerm" # Official HashiCorp Azure provider
      version = ">= 3.0.0"          # Minimum version (adjust for production)
      # For production, consider pinning: version = "~> 3.80.0"
    }
  }

  # ============================================================================
  # OPTIONAL: REMOTE STATE BACKEND
  # ============================================================================
  # Uncomment and configure for team environments to store state remotely.
  # This enables state locking and sharing across team members.
  #
  # backend "azurerm" {
  #   resource_group_name  = "rg-terraform-state"
  #   storage_account_name = "stterraformstate"
  #   container_name       = "tfstate"
  #   key                  = "private-dns.tfstate"
  # }
  # ============================================================================
}

# ------------------------------------------------------------------------------
# AZURE PROVIDER CONFIGURATION
# ------------------------------------------------------------------------------
# Configures the Azure Resource Manager provider with authentication and
# subscription settings.
#
# AUTHENTICATION:
# The provider uses Azure CLI authentication by default. Run 'az login' before
# running Terraform commands. For CI/CD, use Service Principal or Managed Identity.
#
# SUBSCRIPTION:
# The subscription_id is passed via variable for portability. Change it in
# terraform.tfvars to deploy to a different subscription.
# ------------------------------------------------------------------------------
provider "azurerm" {
  # Required features block (can be empty but must be present)
  # Used to configure specific provider features/behaviors
  features {}

  # ============================================================================
  # AZURE CLOUD ENVIRONMENT
  # ============================================================================
  # Determines which Azure cloud to connect to.
  #
  # VALUES:
  #   - "public"       : Azure Commercial Cloud (default)
  #   - "usgovernment" : Azure Government Cloud
  #   - "china"        : Azure China Cloud (21Vianet)
  #   - "german"       : Azure Germany Cloud (deprecated)
  #
  # TO CHANGE ENVIRONMENT:
  #   1. Edit terraform.tfvars
  #   2. Set: azure_environment = "usgovernment"
  #   3. Login to correct cloud: az cloud set --name AzureUSGovernment && az login
  # ============================================================================
  environment = var.azure_environment

  # ============================================================================
  # SUBSCRIPTION CONFIGURATION
  # ============================================================================
  # The Azure subscription where resources will be created.
  #
  # TO CHANGE SUBSCRIPTION:
  #   1. Edit terraform.tfvars
  #   2. Set: subscription_id = "your-subscription-id"
  #   3. Find your ID with: az account show --query id --output tsv
  # ============================================================================
  subscription_id = var.subscription_id

  # ============================================================================
  # OPTIONAL: Additional provider settings
  # ============================================================================
  # Uncomment and configure as needed:
  #
  # tenant_id       = "your-tenant-id"       # Required for Service Principal auth
  # client_id       = "your-client-id"       # Service Principal app ID
  # client_secret   = "your-client-secret"   # Service Principal secret (use env var)
  #
  # For Managed Identity (Azure VMs, Azure DevOps, etc.):
  # use_msi = true
  # ============================================================================
}
