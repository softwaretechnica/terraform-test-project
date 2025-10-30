# ============================================================
# TEST Environment Configuration
# ============================================================
# This file configures the TEST environment for test.cdn.starbucks.com

# ------------------------------------------------------------
# Terraform Settings
# ------------------------------------------------------------
terraform {
  required_version = ">= 1.0"

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 4.0"
    }
  }

  # Backend configuration for storing Terraform state
  # Option 1: Terraform Cloud (Recommended for beginners)
  # Uncomment this block and comment out the Azure backend below
  # cloud {
  #   organization = "your-organization-name"
  #   workspaces {
  #     name = "starbucks-cdn-test"
  #   }
  # }

  # Option 2: Azure Storage Backend (Currently Active)
  # Stores state file in Azure Blob Storage
  backend "azurerm" {
    resource_group_name  = "terraform-state-rg"           # Azure Resource Group name
    storage_account_name = "starbuckstfstate"             # Storage Account name (must be globally unique)
    container_name       = "tfstate"                      # Blob container name
    key                  = "cloudflare-cdn/test/terraform.tfstate"
    use_azuread_auth     = true                           # Use Azure AD authentication
  }

  # Option 3: AWS S3 Backend
  # Uncomment if using AWS instead of Azure
  # backend "s3" {
  #   bucket         = "starbucks-terraform-state"
  #   key            = "cloudflare-cdn/test/terraform.tfstate"
  #   region         = "us-east-1"
  #   encrypt        = true
  #   dynamodb_table = "terraform-state-lock"
  # }

  # Option 4: Local backend (NOT recommended for production)
  # Only use for testing - state stored locally
  # backend "local" {
  #   path = "terraform.tfstate"
  # }
}

# ------------------------------------------------------------
# Cloudflare Provider Configuration
# ------------------------------------------------------------
provider "cloudflare" {
  # API token is read from environment variable CLOUDFLARE_API_TOKEN
  # You can also use api_key + email instead of api_token
  # api_token = var.cloudflare_api_token  # Set in GitHub Secrets
}

# ------------------------------------------------------------
# Local Variables
# ------------------------------------------------------------
locals {
  environment = "test"
  domain      = "starbucks.com"
  subdomain   = "test.cdn.${local.domain}"
  
  # Common tags for all resources
  common_tags = {
    Environment = "test"
    ManagedBy   = "Terraform"
    Project     = "Cloudflare-CDN"
  }
}

# ------------------------------------------------------------
# CDN Module
# ------------------------------------------------------------
# This calls our reusable CDN module with test-specific configuration
module "cdn" {
  source = "../../modules/cloudflare-cdn"

  # Basic configuration
  environment = local.environment
  domain      = local.domain
  subdomain   = local.subdomain
  zone_id     = var.cloudflare_zone_id

  # Caching settings - less aggressive for test environment
  cache_level       = "aggressive"
  browser_cache_ttl = 3600   # 1 hour
  edge_cache_ttl    = 1800   # 30 minutes

  # Security settings
  ssl_mode = "full"

  # Logging configuration
  enable_datadog  = var.enable_datadog
  datadog_api_key = var.datadog_api_key
  
  enable_splunk     = var.enable_splunk
  splunk_token      = var.splunk_token
  splunk_endpoint   = var.splunk_endpoint

  # Tags
  tags = local.common_tags
}
