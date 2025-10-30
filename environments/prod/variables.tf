# ============================================================
# PRODUCTION Environment - Variables
# ============================================================

variable "cloudflare_zone_id" {
  description = "Cloudflare Zone ID for starbucks.com"
  type        = string
}

variable "cloudflare_api_token" {
  description = "Cloudflare API Token"
  type        = string
  sensitive   = true
}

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
  description = "Splunk HEC endpoint"
  type        = string
  default     = ""
}
