# ============================================================
# PRODUCTION Environment - Outputs
# ============================================================

output "cdn_hostname" {
  description = "The CDN hostname"
  value       = module.cdn.dns_record_hostname
}

output "environment" {
  description = "Environment name"
  value       = module.cdn.environment
}

output "datadog_enabled" {
  description = "Whether Datadog logging is enabled"
  value       = var.enable_datadog
}

output "splunk_enabled" {
  description = "Whether Splunk logging is enabled"
  value       = var.enable_splunk
}
