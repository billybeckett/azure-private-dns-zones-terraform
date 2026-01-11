# Azure Private DNS Zones - Terraform Module

This Terraform repository creates and manages Azure Private DNS Zones with optional Virtual Network Links and DNS Records. It is designed to be portable and reusable across different Azure subscriptions, resource groups, and environments.

## Table of Contents

- [Overview](#overview)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuration Guide](#configuration-guide)
  - [Changing Subscription](#changing-subscription)
  - [Changing Azure Environment](#changing-azure-environment)
  - [Changing Resource Group](#changing-resource-group)
  - [Changing DNS Zone Names](#changing-dns-zone-names)
  - [Adding Virtual Network Links](#adding-virtual-network-links)
  - [Adding DNS Records](#adding-dns-records)
  - [Using Existing DNS Zones](#using-existing-dns-zones)
- [Azure Government Cloud](#azure-government-cloud)
- [File Structure](#file-structure)
- [Variables Reference](#variables-reference)
- [Outputs Reference](#outputs-reference)
- [Common Private DNS Zones](#common-private-dns-zones)
- [Examples](#examples)
- [Cleanup](#cleanup)
- [Troubleshooting](#troubleshooting)

## Overview

Azure Private DNS Zones provide name resolution for virtual machines within a virtual network and between virtual networks. This module allows you to:

- Create one or more Private DNS Zones
- Optionally link zones to Virtual Networks
- Enable auto-registration of VM DNS records
- **Add DNS records** (A, AAAA, CNAME, TXT, MX, PTR, SRV) to zones
- **Use existing zones** - add records to zones that already exist without recreating them
- Apply consistent tagging across all resources

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Azure Subscription                        │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                   Resource Group                       │  │
│  │  ┌─────────────────────┐  ┌─────────────────────────┐ │  │
│  │  │  Private DNS Zone   │  │    Private DNS Zone     │ │  │
│  │  │  (e.g., blob.core)  │  │  (e.g., database.net)   │ │  │
│  │  └──────────┬──────────┘  └────────────┬────────────┘ │  │
│  │             │                          │              │  │
│  │             ▼                          ▼              │  │
│  │  ┌─────────────────────────────────────────────────┐  │  │
│  │  │         Virtual Network Links (Optional)        │  │  │
│  │  │         - Links DNS zones to VNets              │  │  │
│  │  │         - Enables DNS resolution                │  │  │
│  │  │         - Optional auto-registration            │  │  │
│  │  └─────────────────────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

## Prerequisites

1. **Azure CLI** (v2.0+) - [Installation Guide](https://docs.microsoft.com/en-us/cli/azure/install-azure-cli)
2. **Terraform** (v1.0+) - [Installation Guide](https://developer.hashicorp.com/terraform/downloads)
3. **Azure Subscription** with appropriate permissions
4. **Resource Group** - Must exist before running Terraform (or create one)

## Quick Start

```bash
# 1. Clone or navigate to this repository
cd azure_private_hosted_zones

# 2. Login to Azure
az login

# 3. Get your subscription ID
az account show --query id --output tsv

# 4. Create a resource group (if it doesn't exist)
az group create --name rg-private-dns --location eastus

# 5. Copy and configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values (see Configuration Guide below)

# 6. Initialize Terraform
terraform init

# 7. Review the plan
terraform plan

# 8. Apply the configuration
terraform apply
```

## Configuration Guide

All customization is done in the `terraform.tfvars` file. Copy `terraform.tfvars.example` to get started.

### Changing Subscription

**File to edit:** `terraform.tfvars`

```hcl
# Find your subscription ID:
#   az account show --query id --output tsv
#
# Or list all subscriptions:
#   az account list --output table

subscription_id = "YOUR-SUBSCRIPTION-ID-HERE"
#                  ^^^^^^^^^^^^^^^^^^^^^^^^
#                  Replace with your actual subscription ID
#                  Format: xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx
```

### Changing Azure Environment

**File to edit:** `terraform.tfvars`

This module supports multiple Azure cloud environments:

| Environment | Value | Description |
|-------------|-------|-------------|
| Azure Commercial | `public` | Default Azure cloud |
| Azure Government | `usgovernment` | US Government cloud |
| Azure China | `china` | China cloud (21Vianet) |

```hcl
# For Azure Commercial (default)
azure_environment = "public"

# For Azure Government
azure_environment = "usgovernment"

# For Azure China
azure_environment = "china"
```

**Important:** When changing environments, you must also update your zone names! See [Azure Government Cloud](#azure-government-cloud) for details.

### Changing Resource Group

**File to edit:** `terraform.tfvars`

```hcl
# The resource group MUST exist before running Terraform.
# Create it with:
#   az group create --name YOUR-RG-NAME --location YOUR-LOCATION

resource_group_name = "rg-private-dns"
#                      ^^^^^^^^^^^^^^^
#                      Replace with your resource group name
```

**Important:** The resource group must exist before running `terraform apply`. Create it using:

```bash
az group create --name YOUR-RESOURCE-GROUP-NAME --location eastus
```

### Changing DNS Zone Names

**File to edit:** `terraform.tfvars`

```hcl
# List all Private DNS Zone names you want to create.
# Common zones for Azure Private Endpoints are listed below.
# Add or remove zones as needed for your environment.

private_dns_zones = [
  "privatelink.blob.core.windows.net",      # Azure Blob Storage
  "privatelink.database.windows.net",        # Azure SQL Database
  "privatelink.vaultcore.azure.net",         # Azure Key Vault
  # Add more zones here...
]
```

See [Common Private DNS Zones](#common-private-dns-zones) for a complete list.

### Adding Virtual Network Links

**File to edit:** `terraform.tfvars`

Virtual Network Links allow VMs in a VNet to resolve DNS names in your Private DNS Zones.

```hcl
# To find your Virtual Network ID:
#   az network vnet show --resource-group RG-NAME --name VNET-NAME --query id --output tsv

virtual_network_links = {
  # Link name (must be unique)
  "link-to-hub-vnet" = {
    # Must match a zone name from private_dns_zones list
    dns_zone_name = "privatelink.blob.core.windows.net"

    # Full resource ID of the Virtual Network
    virtual_network_id = "/subscriptions/SUBSCRIPTION-ID/resourceGroups/RG-NAME/providers/Microsoft.Network/virtualNetworks/VNET-NAME"

    # Set to true to auto-register VM DNS records (only one link per zone can have this enabled)
    registration_enabled = false
  }

  # Add more links as needed...
  "link-to-spoke-vnet" = {
    dns_zone_name        = "privatelink.database.windows.net"
    virtual_network_id   = "/subscriptions/SUBSCRIPTION-ID/resourceGroups/RG-NAME/providers/Microsoft.Network/virtualNetworks/VNET-NAME-2"
    registration_enabled = false
  }
}
```

### Adding DNS Records

**File to edit:** `terraform.tfvars`

DNS records can be added to zones created by this config OR existing zones. Supported record types:

| Type | Description | Example Use |
|------|-------------|-------------|
| `A` | IPv4 address | Map hostname to IP |
| `AAAA` | IPv6 address | Map hostname to IPv6 |
| `CNAME` | Alias/canonical name | Create DNS alias |
| `TXT` | Text record | SPF, DKIM, verification |
| `MX` | Mail exchange | Mail routing |
| `PTR` | Pointer (reverse DNS) | IP to hostname |
| `SRV` | Service location | Service discovery |

```hcl
dns_records = {
  # A record - Map hostname to IPv4
  "myserver-a" = {
    zone_name = "privatelink.blob.core.windows.net"  # Zone from private_dns_zones
    name      = "myserver"                           # Record name (@ for root, * for wildcard)
    type      = "A"
    ttl       = 300
    records   = ["10.0.1.10"]                        # Can have multiple IPs
  }

  # CNAME record - Create an alias
  "www-cname" = {
    zone_name = "internal.contoso.com"
    name      = "www"
    type      = "CNAME"
    ttl       = 300
    records   = ["webserver.internal.contoso.com"]   # Only one target allowed
  }

  # TXT record - Text data
  "spf-txt" = {
    zone_name = "internal.contoso.com"
    name      = "@"
    type      = "TXT"
    ttl       = 3600
    records   = ["v=spf1 include:_spf.google.com ~all"]
  }

  # MX record - Mail routing
  "mail-mx" = {
    zone_name     = "internal.contoso.com"
    name          = "@"
    type          = "MX"
    ttl           = 3600
    records       = ["mail.internal.contoso.com"]
    mx_preference = 10                               # Lower = higher priority
  }

  # SRV record - Service discovery
  "ldap-srv" = {
    zone_name    = "internal.contoso.com"
    name         = "_ldap._tcp"                      # Service and protocol
    type         = "SRV"
    ttl          = 300
    records      = ["ldap.internal.contoso.com"]
    srv_priority = 1
    srv_weight   = 100
    srv_port     = 389
  }
}
```

**Special Record Names:**
- `@` - Zone apex (root of the domain)
- `*` - Wildcard (matches any subdomain)

### Using Existing DNS Zones

**File to edit:** `terraform.tfvars`

If you need to add records to DNS zones that **already exist** in Azure (created by another team, process, or Terraform config), use `existing_dns_zones`:

```hcl
# These zones already exist - Terraform will NOT create them
# Only look them up so we can add records
existing_dns_zones = [
  "legacy.internal.contoso.com",
  "existing.privatelink.blob.core.windows.net",
]

# Now add records to the existing zone
dns_records = {
  "new-server-a" = {
    zone_name = "legacy.internal.contoso.com"  # References existing zone
    name      = "newserver"
    type      = "A"
    ttl       = 300
    records   = ["10.0.2.50"]
  }
}
```

**Important:**
- Zones in `existing_dns_zones` must exist in the same resource group
- Terraform will NOT manage (create/update/delete) these zones
- Only the DNS records you define will be managed
- Don't list the same zone in both `private_dns_zones` and `existing_dns_zones`

## Azure Government Cloud

This module fully supports Azure Government Cloud. Follow these steps to deploy to Azure Gov:

### Step 1: Login to Azure Government

```bash
# Set Azure CLI to use Azure Government cloud
az cloud set --name AzureUSGovernment

# Login
az login

# Verify you're in the correct cloud
az cloud show --query name
# Should output: "AzureUSGovernment"
```

### Step 2: Configure terraform.tfvars

```hcl
# Set the environment to Azure Government
azure_environment = "usgovernment"

# Your Azure Gov subscription ID
subscription_id = "your-gov-subscription-id"

# Resource group (must exist in Azure Gov)
resource_group_name = "rg-private-dns"

# Use Azure Government zone names (different from commercial!)
private_dns_zones = [
  "privatelink.blob.core.usgovcloudapi.net",      # Blob Storage
  "privatelink.database.usgovcloudapi.net",       # SQL Database
  "privatelink.vaultcore.usgovcloudapi.net",      # Key Vault
  "privatelink.azurecr.us",                       # Container Registry
]
```

### Zone Name Reference

| Service | Commercial Cloud | Azure Government |
|---------|-----------------|------------------|
| Blob Storage | `privatelink.blob.core.windows.net` | `privatelink.blob.core.usgovcloudapi.net` |
| File Storage | `privatelink.file.core.windows.net` | `privatelink.file.core.usgovcloudapi.net` |
| SQL Database | `privatelink.database.windows.net` | `privatelink.database.usgovcloudapi.net` |
| Key Vault | `privatelink.vaultcore.azure.net` | `privatelink.vaultcore.usgovcloudapi.net` |
| Container Registry | `privatelink.azurecr.io` | `privatelink.azurecr.us` |
| Service Bus | `privatelink.servicebus.windows.net` | `privatelink.servicebus.usgovcloudapi.net` |
| Cosmos DB | `privatelink.documents.azure.com` | `privatelink.documents.azure.us` |
| Web Apps | `privatelink.azurewebsites.net` | `privatelink.azurewebsites.us` |

**Tip:** Run `terraform output privatelink_zone_names` after `terraform init` to see all correct zone names for your configured environment.

### Switching Back to Commercial Cloud

```bash
az cloud set --name AzureCloud
az login
```

## File Structure

```
azure_private_hosted_zones/
├── README.md                  # This documentation file
├── providers.tf               # Terraform and Azure provider configuration
├── variables.tf               # Input variable definitions
├── main.tf                    # Main resource definitions (DNS zones, VNet links)
├── outputs.tf                 # Output value definitions
├── terraform.tfvars.example   # Example variable values (copy to terraform.tfvars)
├── terraform.tfvars           # Your actual configuration (git-ignored)
├── .gitignore                 # Git ignore rules
├── .terraform/                # Terraform plugins (git-ignored)
├── .terraform.lock.hcl        # Provider version lock file
└── terraform.tfstate          # State file (git-ignored, consider remote backend)
```

## Variables Reference

| Variable | Type | Required | Default | Description |
|----------|------|----------|---------|-------------|
| `subscription_id` | `string` | **Yes** | - | Azure subscription ID where resources will be created |
| `azure_environment` | `string` | No | `"public"` | Azure cloud: `public`, `usgovernment`, `china` |
| `resource_group_name` | `string` | **Yes** | - | Name of an existing resource group |
| `private_dns_zones` | `list(string)` | No | `[]` | List of Private DNS Zone names to create |
| `existing_dns_zones` | `list(string)` | No | `[]` | List of existing zone names to look up (for adding records) |
| `virtual_network_links` | `map(object)` | No | `{}` | Map of VNet links to create (see structure below) |
| `dns_records` | `map(object)` | No | `{}` | Map of DNS records to create (see structure below) |
| `tags` | `map(string)` | No | `{}` | Tags to apply to all resources |

### Virtual Network Links Object Structure

```hcl
virtual_network_links = {
  "link-name" = {
    dns_zone_name        = string  # Must match a zone in private_dns_zones
    virtual_network_id   = string  # Full Azure resource ID of the VNet
    registration_enabled = bool    # Optional, defaults to false
  }
}
```

### DNS Records Object Structure

```hcl
dns_records = {
  "unique-key" = {
    zone_name     = string  # Zone from private_dns_zones OR existing_dns_zones
    name          = string  # Record name (@ for root, * for wildcard)
    type          = string  # A, AAAA, CNAME, TXT, MX, PTR, SRV
    ttl           = number  # Time to live in seconds
    records       = list    # Record values (IPs, hostnames, text)
    mx_preference = number  # Optional, MX priority (default: 10)
    srv_priority  = number  # Optional, SRV priority (default: 1)
    srv_weight    = number  # Optional, SRV weight (default: 1)
    srv_port      = number  # Optional, SRV port (default: 443)
  }
}
```

## Outputs Reference

| Output | Description |
|--------|-------------|
| `private_dns_zone_ids` | Map of created zone names to their Azure resource IDs |
| `private_dns_zone_names` | List of all created zone names |
| `existing_dns_zone_ids` | Map of existing (looked up) zone names to their IDs |
| `all_dns_zone_ids` | Combined map of all zones (created + existing) |
| `virtual_network_link_ids` | Map of link names to their Azure resource IDs |
| `a_record_fqdns` | Map of A record keys to their FQDNs |
| `aaaa_record_fqdns` | Map of AAAA record keys to their FQDNs |
| `cname_record_fqdns` | Map of CNAME record keys to their FQDNs |
| `txt_record_fqdns` | Map of TXT record keys to their FQDNs |
| `mx_record_fqdns` | Map of MX record keys to their FQDNs |
| `ptr_record_fqdns` | Map of PTR record keys to their FQDNs |
| `srv_record_fqdns` | Map of SRV record keys to their FQDNs |
| `dns_records_summary` | Summary of all DNS records grouped by type |

Access outputs after apply:

```bash
terraform output private_dns_zone_ids
terraform output private_dns_zone_names
```

## Common Private DNS Zones

Reference list of Azure Private Endpoint DNS zones:

| Azure Service | Private DNS Zone Name |
|--------------|----------------------|
| **Storage - Blob** | `privatelink.blob.core.windows.net` |
| **Storage - File** | `privatelink.file.core.windows.net` |
| **Storage - Queue** | `privatelink.queue.core.windows.net` |
| **Storage - Table** | `privatelink.table.core.windows.net` |
| **Storage - Web** | `privatelink.web.core.windows.net` |
| **Storage - Data Lake Gen2** | `privatelink.dfs.core.windows.net` |
| **SQL Database** | `privatelink.database.windows.net` |
| **Cosmos DB - SQL** | `privatelink.documents.azure.com` |
| **Cosmos DB - MongoDB** | `privatelink.mongo.cosmos.azure.com` |
| **Key Vault** | `privatelink.vaultcore.azure.net` |
| **Azure Container Registry** | `privatelink.azurecr.io` |
| **Azure Kubernetes Service** | `privatelink.{region}.azmk8s.io` |
| **Event Hubs** | `privatelink.servicebus.windows.net` |
| **Service Bus** | `privatelink.servicebus.windows.net` |
| **Azure App Configuration** | `privatelink.azconfig.io` |
| **Azure Monitor** | `privatelink.monitor.azure.com` |
| **Azure Automation** | `privatelink.azure-automation.net` |
| **Azure Backup** | `privatelink.{region}.backup.windowsazure.com` |
| **Azure Site Recovery** | `privatelink.siterecovery.windowsazure.com` |
| **Azure Web Apps** | `privatelink.azurewebsites.net` |
| **Azure Functions** | `privatelink.azurewebsites.net` |
| **Azure Cognitive Services** | `privatelink.cognitiveservices.azure.com` |
| **Azure Machine Learning** | `privatelink.api.azureml.ms` |
| **Azure SignalR** | `privatelink.service.signalr.net` |
| **Azure Redis Cache** | `privatelink.redis.cache.windows.net` |
| **Azure Search** | `privatelink.search.windows.net` |
| **Azure Data Factory** | `privatelink.datafactory.azure.net` |
| **Azure Synapse Analytics** | `privatelink.sql.azuresynapse.net` |

## Examples

### Example 1: Basic - Single DNS Zone

```hcl
# terraform.tfvars
subscription_id     = "12345678-1234-1234-1234-123456789abc"
resource_group_name = "rg-dns"

private_dns_zones = [
  "privatelink.blob.core.windows.net",
]

tags = {
  Environment = "Production"
}
```

### Example 2: Multiple DNS Zones with Tags

```hcl
# terraform.tfvars
subscription_id     = "12345678-1234-1234-1234-123456789abc"
resource_group_name = "rg-private-dns-prod"

private_dns_zones = [
  "privatelink.blob.core.windows.net",
  "privatelink.database.windows.net",
  "privatelink.vaultcore.azure.net",
  "privatelink.azurecr.io",
]

tags = {
  Environment = "Production"
  CostCenter  = "IT-Infrastructure"
  ManagedBy   = "Terraform"
  Owner       = "Platform Team"
}
```

### Example 3: DNS Zones with Virtual Network Links

```hcl
# terraform.tfvars
subscription_id     = "12345678-1234-1234-1234-123456789abc"
resource_group_name = "rg-private-dns"

private_dns_zones = [
  "privatelink.blob.core.windows.net",
  "privatelink.database.windows.net",
]

virtual_network_links = {
  "link-hub-blob" = {
    dns_zone_name        = "privatelink.blob.core.windows.net"
    virtual_network_id   = "/subscriptions/12345678-1234-1234-1234-123456789abc/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    registration_enabled = false
  }
  "link-hub-sql" = {
    dns_zone_name        = "privatelink.database.windows.net"
    virtual_network_id   = "/subscriptions/12345678-1234-1234-1234-123456789abc/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-hub"
    registration_enabled = false
  }
  "link-spoke1-blob" = {
    dns_zone_name        = "privatelink.blob.core.windows.net"
    virtual_network_id   = "/subscriptions/12345678-1234-1234-1234-123456789abc/resourceGroups/rg-network/providers/Microsoft.Network/virtualNetworks/vnet-spoke-1"
    registration_enabled = false
  }
}

tags = {
  Environment = "Production"
  ManagedBy   = "Terraform"
}
```

### Example 4: Adding DNS Records to Zones

```hcl
# terraform.tfvars
subscription_id     = "12345678-1234-1234-1234-123456789abc"
resource_group_name = "rg-private-dns"

# Create zones
private_dns_zones = [
  "internal.contoso.com",
  "privatelink.blob.core.windows.net",
]

# Add DNS records
dns_records = {
  # A record for web server
  "webserver-a" = {
    zone_name = "internal.contoso.com"
    name      = "web"
    type      = "A"
    ttl       = 300
    records   = ["10.0.1.10"]
  }

  # CNAME for www alias
  "www-cname" = {
    zone_name = "internal.contoso.com"
    name      = "www"
    type      = "CNAME"
    ttl       = 300
    records   = ["web.internal.contoso.com"]
  }

  # A record in privatelink zone for storage
  "storage-a" = {
    zone_name = "privatelink.blob.core.windows.net"
    name      = "mystorageaccount"
    type      = "A"
    ttl       = 300
    records   = ["10.0.2.5"]
  }
}

tags = {
  Environment = "Production"
}
```

### Example 5: Records in Existing Zones (Zone Already Exists)

```hcl
# terraform.tfvars
subscription_id     = "12345678-1234-1234-1234-123456789abc"
resource_group_name = "rg-private-dns"

# Don't create any new zones
private_dns_zones = []

# Reference zones that already exist in Azure
existing_dns_zones = [
  "legacy.internal.contoso.com",
]

# Add records to the existing zone
dns_records = {
  "newapp-a" = {
    zone_name = "legacy.internal.contoso.com"
    name      = "newapp"
    type      = "A"
    ttl       = 300
    records   = ["10.0.3.100"]
  }

  "newapp-cname" = {
    zone_name = "legacy.internal.contoso.com"
    name      = "api"
    type      = "CNAME"
    ttl       = 300
    records   = ["newapp.legacy.internal.contoso.com"]
  }
}

tags = {
  ManagedBy = "Terraform"
}
```

## Cleanup

To destroy all resources created by this Terraform configuration:

```bash
# Review what will be destroyed
terraform plan -destroy

# Destroy the resources
terraform destroy

# Optionally, delete the resource group (if no longer needed)
az group delete --name rg-private-dns --yes --no-wait
```

## Troubleshooting

### Error: "subscription ID could not be determined"

**Cause:** The `subscription_id` variable is not set.

**Solution:** Ensure `subscription_id` is set in your `terraform.tfvars`:
```bash
# Get your subscription ID
az account show --query id --output tsv
```

### Error: "Resource group not found"

**Cause:** The resource group specified doesn't exist.

**Solution:** Create the resource group first:
```bash
az group create --name YOUR-RG-NAME --location eastus
```

### Error: "AuthorizationFailed"

**Cause:** Your Azure account lacks permissions.

**Solution:** Ensure you have at least `Contributor` role on the subscription or resource group:
```bash
# Check current account
az account show

# Re-login if needed
az login
```

### Error: "DNS zone already exists"

**Cause:** A Private DNS Zone with the same name already exists in the resource group.

**Solution:** Either:
1. Import the existing zone: `terraform import 'azurerm_private_dns_zone.this["zone.name"]' /subscriptions/.../privateDnsZones/zone.name`
2. Remove it from `private_dns_zones` list
3. Delete the existing zone in Azure Portal

### State File Management

For team environments, consider using a remote backend for state storage:

```hcl
# Add to providers.tf
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-terraform-state"
    storage_account_name = "stterraformstate"
    container_name       = "tfstate"
    key                  = "private-dns.tfstate"
  }
}
```

---

## License

This project is provided as-is for educational and operational use.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request
