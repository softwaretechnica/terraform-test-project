# ============================================================
# TEST Environment - Variables
# ============================================================

# ------------------------------------------------------------
# Cloudflare Configuration
# ------------------------------------------------------------

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID for starbucks.com"
  type        = string
  # Get this from Cloudflare Dashboard -> Overview -> Zone ID
}

variable "cloudflare_api_token" {
  description = "Cloudflare API Token with appropriate permissions"
  type        = string
  sensitive   = true
  # Create at: https://dash.cloudflare.com/profile/api-tokens
  # Needed permissions: Zone.DNS, Zone.Cache Purge, Logs
}

# ------------------------------------------------------------
# Datadog Configuration
# ------------------------------------------------------------

variable "enable_datadog" {
  description = "Enable Datadog log export"
  type        = bool
  default     = true
}

variable "datadog_api_key" {
  description = "Datadog API key"
  type        = string
  sensitive   = true
  default     = ""
}

# ------------------------------------------------------------
# Splunk Configuration
# ------------------------------------------------------------

variable "enable_splunk" {
  description = "Enable Splunk log export"
  type        = bool
  default     = true
}

variable "splunk_token" {
  description = "Splunk HEC token"
  type        = string
  sensitive   = true
  default     = ""
}

variable "splunk_endpoint" {
  description = "Splunk HEC endpoint (e.g., https://your-splunk.com:8088/services/collector/raw)"
  type        = string
  default     = ""
}
