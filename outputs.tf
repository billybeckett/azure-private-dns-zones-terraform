# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║                               OUTPUTS.TF                                      ║
# ║                                                                               ║
# ║  This file defines the output values that are displayed after Terraform      ║
# ║  apply and can be queried with 'terraform output'.                           ║
# ║                                                                               ║
# ║  OUTPUTS ARE USEFUL FOR:                                                      ║
# ║  - Viewing created resource IDs after deployment                             ║
# ║  - Passing values to other Terraform configurations (modules)                ║
# ║  - Integration with CI/CD pipelines and automation scripts                   ║
# ║                                                                               ║
# ║  USAGE:                                                                       ║
# ║    terraform output                        # Show all outputs                 ║
# ║    terraform output private_dns_zone_ids   # Show specific output            ║
# ║    terraform output -json                  # JSON format for automation      ║
# ╚══════════════════════════════════════════════════════════════════════════════╝


# ------------------------------------------------------------------------------
# AZURE ENVIRONMENT
# ------------------------------------------------------------------------------
# Returns the Azure cloud environment being used.
# ------------------------------------------------------------------------------
output "azure_environment" {
  description = "Azure cloud environment (public, usgovernment, china, german)"
  value       = var.azure_environment
}

# ------------------------------------------------------------------------------
# PRIVATELINK ZONE NAMES REFERENCE
# ------------------------------------------------------------------------------
# Returns the correct privatelink zone names for the current Azure environment.
# Use this output to see the correct zone names for your cloud.
#
# EXAMPLE (public cloud):
#   privatelink_zone_names.blob = "privatelink.blob.core.windows.net"
#
# EXAMPLE (usgovernment):
#   privatelink_zone_names.blob = "privatelink.blob.core.usgovcloudapi.net"
# ------------------------------------------------------------------------------
output "privatelink_zone_names" {
  description = "Reference map of correct privatelink zone names for the current Azure environment"
  value       = local.privatelink_zones
}

# ------------------------------------------------------------------------------
# PRIVATE DNS ZONE IDS
# ------------------------------------------------------------------------------
# Returns a map of DNS zone names to their Azure resource IDs.
# Resource IDs are needed for:
#   - Creating Private Endpoints that use these zones
#   - Setting up zone peering or forwarding
#   - Azure Policy assignments
#   - Role-based access control (RBAC)
#
# EXAMPLE OUTPUT:
#   {
#     "privatelink.blob.core.windows.net" = "/subscriptions/xxx/resourceGroups/rg-private-dns/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"
#     "privatelink.database.windows.net"  = "/subscriptions/xxx/resourceGroups/rg-private-dns/providers/Microsoft.Network/privateDnsZones/privatelink.database.windows.net"
#   }
#
# USAGE IN OTHER TERRAFORM CONFIGS:
#   data "terraform_remote_state" "dns" {
#     backend = "azurerm"
#     config = { ... }
#   }
#   private_dns_zone_id = data.terraform_remote_state.dns.outputs.private_dns_zone_ids["privatelink.blob.core.windows.net"]
# ------------------------------------------------------------------------------
output "private_dns_zone_ids" {
  description = "Map of Private DNS Zone names to their Azure resource IDs"
  value = {
    # Iterate over all created DNS zones and create a name => id map
    for zone_name, zone in azurerm_private_dns_zone.this : zone_name => zone.id
  }
}

# ------------------------------------------------------------------------------
# PRIVATE DNS ZONE NAMES
# ------------------------------------------------------------------------------
# Returns a list of all created DNS zone names.
# Useful for:
#   - Verification after deployment
#   - Iterating over zones in scripts
#   - Documentation and inventory
#
# EXAMPLE OUTPUT:
#   [
#     "privatelink.blob.core.windows.net",
#     "privatelink.database.windows.net"
#   ]
# ------------------------------------------------------------------------------
output "private_dns_zone_names" {
  description = "List of all created Private DNS Zone names"
  value       = [for zone in azurerm_private_dns_zone.this : zone.name]
}

# ------------------------------------------------------------------------------
# VIRTUAL NETWORK LINK IDS
# ------------------------------------------------------------------------------
# Returns a map of VNet link names to their Azure resource IDs.
# Resource IDs are needed for:
#   - Troubleshooting DNS resolution issues
#   - Azure Policy compliance checks
#   - Automation and inventory
#
# EXAMPLE OUTPUT:
#   {
#     "link-hub-vnet" = "/subscriptions/xxx/resourceGroups/rg-private-dns/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net/virtualNetworkLinks/link-hub-vnet"
#   }
#
# NOTE: This will be empty {} if no virtual_network_links are configured
# ------------------------------------------------------------------------------
output "virtual_network_link_ids" {
  description = "Map of Virtual Network Link names to their Azure resource IDs"
  value = {
    # Iterate over all created VNet links and create a name => id map
    for link_name, link in azurerm_private_dns_zone_virtual_network_link.this : link_name => link.id
  }
}

# ------------------------------------------------------------------------------
# RESOURCE GROUP NAME (Pass-through)
# ------------------------------------------------------------------------------
# Returns the resource group name where resources were created.
# Useful for reference in other configurations or scripts.
# ------------------------------------------------------------------------------
output "resource_group_name" {
  description = "Name of the resource group containing the Private DNS Zones"
  value       = data.azurerm_resource_group.this.name
}

# ------------------------------------------------------------------------------
# RESOURCE GROUP ID
# ------------------------------------------------------------------------------
# Returns the Azure resource ID of the resource group.
# Useful for RBAC assignments or policy scoping.
# ------------------------------------------------------------------------------
output "resource_group_id" {
  description = "Azure resource ID of the resource group"
  value       = data.azurerm_resource_group.this.id
}

# ------------------------------------------------------------------------------
# EXISTING DNS ZONE IDS
# ------------------------------------------------------------------------------
# Returns a map of existing (pre-existing) DNS zone names to their Azure IDs.
# These zones were NOT created by this config, only looked up.
# ------------------------------------------------------------------------------
output "existing_dns_zone_ids" {
  description = "Map of existing (looked up) DNS Zone names to their Azure resource IDs"
  value = {
    for zone_name, zone in data.azurerm_private_dns_zone.existing : zone_name => zone.id
  }
}

# ------------------------------------------------------------------------------
# ALL DNS ZONE IDS (Created + Existing)
# ------------------------------------------------------------------------------
# Returns a combined map of ALL zone names to their Azure IDs.
# Includes both zones created by this config AND existing zones.
# Useful when you need to reference any zone regardless of how it was provisioned.
# ------------------------------------------------------------------------------
output "all_dns_zone_ids" {
  description = "Map of ALL DNS Zone names (created + existing) to their Azure resource IDs"
  value = merge(
    { for zone_name, zone in azurerm_private_dns_zone.this : zone_name => zone.id },
    { for zone_name, zone in data.azurerm_private_dns_zone.existing : zone_name => zone.id }
  )
}


# ╔══════════════════════════════════════════════════════════════════════════════╗
# ║                           DNS RECORD OUTPUTS                                  ║
# ╚══════════════════════════════════════════════════════════════════════════════╝

# ------------------------------------------------------------------------------
# A RECORD FQDNs
# ------------------------------------------------------------------------------
# Returns a map of A record keys to their fully qualified domain names.
# ------------------------------------------------------------------------------
output "a_record_fqdns" {
  description = "Map of A record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_a_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# AAAA RECORD FQDNs
# ------------------------------------------------------------------------------
output "aaaa_record_fqdns" {
  description = "Map of AAAA record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_aaaa_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# CNAME RECORD FQDNs
# ------------------------------------------------------------------------------
output "cname_record_fqdns" {
  description = "Map of CNAME record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_cname_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# TXT RECORD FQDNs
# ------------------------------------------------------------------------------
output "txt_record_fqdns" {
  description = "Map of TXT record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_txt_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# MX RECORD FQDNs
# ------------------------------------------------------------------------------
output "mx_record_fqdns" {
  description = "Map of MX record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_mx_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# PTR RECORD FQDNs
# ------------------------------------------------------------------------------
output "ptr_record_fqdns" {
  description = "Map of PTR record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_ptr_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# SRV RECORD FQDNs
# ------------------------------------------------------------------------------
output "srv_record_fqdns" {
  description = "Map of SRV record keys to their FQDNs"
  value = {
    for key, record in azurerm_private_dns_srv_record.this : key => record.fqdn
  }
}

# ------------------------------------------------------------------------------
# ALL DNS RECORDS SUMMARY
# ------------------------------------------------------------------------------
# Returns a summary of all created DNS records grouped by type.
# Useful for verification and documentation.
#
# EXAMPLE OUTPUT:
#   {
#     "A"     = { "myserver-a" = "myserver.internal.contoso.com" }
#     "CNAME" = { "www-cname" = "www.internal.contoso.com" }
#   }
# ------------------------------------------------------------------------------
output "dns_records_summary" {
  description = "Summary of all created DNS records grouped by type"
  value = {
    A     = { for k, r in azurerm_private_dns_a_record.this : k => r.fqdn }
    AAAA  = { for k, r in azurerm_private_dns_aaaa_record.this : k => r.fqdn }
    CNAME = { for k, r in azurerm_private_dns_cname_record.this : k => r.fqdn }
    TXT   = { for k, r in azurerm_private_dns_txt_record.this : k => r.fqdn }
    MX    = { for k, r in azurerm_private_dns_mx_record.this : k => r.fqdn }
    PTR   = { for k, r in azurerm_private_dns_ptr_record.this : k => r.fqdn }
    SRV   = { for k, r in azurerm_private_dns_srv_record.this : k => r.fqdn }
  }
}
