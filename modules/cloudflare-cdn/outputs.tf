# ============================================================
# Cloudflare CDN Module - Outputs
# ============================================================
# These values are returned after the module creates resources

output "dns_record_id" {
  description = "The Cloudflare DNS record ID"
  value       = cloudflare_record.cdn_subdomain.id
}

output "dns_record_hostname" {
  description = "The full hostname of the CDN subdomain"
  value       = cloudflare_record.cdn_subdomain.hostname
}

output "page_rule_ids" {
  description = "IDs of the created page rules"
  value = {
    cache_everything = cloudflare_page_rule.cache_everything.id
    static_assets    = cloudflare_page_rule.static_assets.id
  }
}

output "datadog_logpush_job_id" {
  description = "Datadog Logpush job ID (if enabled)"
  value       = var.enable_datadog && var.datadog_api_key != "" ? cloudflare_logpush_job.datadog[0].id : null
}

output "splunk_logpush_job_id" {
  description = "Splunk Logpush job ID (if enabled)"
  value       = var.enable_splunk && var.splunk_token != "" && var.splunk_endpoint != "" ? cloudflare_logpush_job.splunk[0].id : null
}

output "subdomain" {
  description = "The configured subdomain"
  value       = var.subdomain
}

output "environment" {
  description = "The environment name"
  value       = var.environment
}
