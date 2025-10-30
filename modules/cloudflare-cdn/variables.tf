# ============================================================
# Cloudflare CDN Module - Variables
# ============================================================
# This file defines all input variables for the CDN module

# ------------------------------------------------------------
# Basic Configuration
# ------------------------------------------------------------

variable "environment" {
  description = "Environment name (test, cert, or prod)"
  type        = string
}

variable "domain" {
  description = "Base domain name (e.g., starbucks.com)"
  type        = string
}

variable "subdomain" {
  description = "Full subdomain including environment (e.g., test.cdn.starbucks.com)"
  type        = string
}

variable "zone_id" {
  description = "Cloudflare Zone ID for your domain"
  type        = string
}

# ------------------------------------------------------------
# Caching Configuration
# ------------------------------------------------------------

variable "cache_level" {
  description = "Cache level for Cloudflare (basic, simplified, aggressive)"
  type        = string
  default     = "aggressive"
}

variable "browser_cache_ttl" {
  description = "Browser cache TTL in seconds"
  type        = number
  default     = 14400  # 4 hours
}

variable "edge_cache_ttl" {
  description = "Edge cache TTL in seconds"
  type        = number
  default     = 7200  # 2 hours
}

# ------------------------------------------------------------
# Logging Configuration
# ------------------------------------------------------------

variable "enable_datadog" {
  description = "Enable Datadog log export"
  type        = bool
  default     = true
}

variable "datadog_api_key" {
  description = "Datadog API key for log export"
  type        = string
  sensitive   = true
  default     = ""
}

variable "enable_splunk" {
  description = "Enable Splunk log export"
  type        = bool
  default     = true
}

variable "splunk_token" {
  description = "Splunk HEC token for log export"
  type        = string
  sensitive   = true
  default     = ""
}

variable "splunk_endpoint" {
  description = "Splunk HEC endpoint URL"
  type        = string
  default     = ""
}

# ------------------------------------------------------------
# Additional Settings
# ------------------------------------------------------------

variable "ssl_mode" {
  description = "SSL mode (off, flexible, full, strict)"
  type        = string
  default     = "full"
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
