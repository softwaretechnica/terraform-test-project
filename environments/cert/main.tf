# ============================================================
# CERT Environment Configuration
# ============================================================
# This file configures the CERT environment for cert.cdn.starbucks.com

terraform {
  required_version = ">= 1.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }

  # Backend configuration - separate state file for cert environment
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"
    storage_account_name = "starbuckstfstate"
    container_name       = "tfstate"
    key                  = "cloudflare-cdn/cert/terraform.tfstate"
    use_azuread_auth     = true
  }
}

provider "cloudflare" {
  # API token from environment variable CLOUDFLARE_API_TOKEN
}

# ------------------------------------------------------------
# Local Variables
# ------------------------------------------------------------
locals {
  environment = "cert"
  domain      = "starbucks.com"
  subdomain   = "cert.cdn.${local.domain}"
  
  common_tags = {
    Environment = "cert"
    ManagedBy   = "Terraform"
    Project     = "Cloudflare-CDN"
  }
}

# ------------------------------------------------------------
# CDN Module
# ------------------------------------------------------------
module "cdn" {
  source = "../../modules/cloudflare-cdn"

  environment = local.environment
  domain      = local.domain
  subdomain   = local.subdomain
  zone_id     = var.cloudflare_zone_id

  # Caching settings - moderate for certification environment
  cache_level       = "aggressive"
  browser_cache_ttl = 7200   # 2 hours
  edge_cache_ttl    = 3600   # 1 hour

  ssl_mode = "full"

  # Logging configuration
  enable_datadog  = var.enable_datadog
  datadog_api_key = var.datadog_api_key
  
  enable_splunk     = var.enable_splunk
  splunk_token      = var.splunk_token
  splunk_endpoint   = var.splunk_endpoint

  tags = local.common_tags
}
