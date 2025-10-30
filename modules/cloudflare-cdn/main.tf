# ============================================================
# Cloudflare CDN Module - Main Configuration
# ============================================================
# This module creates all Cloudflare resources for a CDN environment

# ------------------------------------------------------------
# DNS Record
# ------------------------------------------------------------
# Creates the DNS record for the subdomain (e.g., test.cdn.starbucks.com)
# This points to your origin server

resource "cloudflare_record" "cdn_subdomain" {
  zone_id = var.zone_id
  name    = var.subdomain
  type    = "CNAME"
  value   = var.domain  # Point to your origin or use a specific origin IP/hostname
  proxied = true        # Enable Cloudflare proxy (orange cloud) for CDN features
  ttl     = 1           # TTL is automatic when proxied

  comment = "CDN subdomain for ${var.environment} environment"
}

# ------------------------------------------------------------
# Page Rules - Caching Configuration
# ------------------------------------------------------------
# Simple caching rules for the CDN subdomain
# These rules tell Cloudflare how to cache your content

resource "cloudflare_page_rule" "cache_everything" {
  zone_id  = var.zone_id
  target   = "${var.subdomain}/*"
  priority = 1
  status   = "active"

  actions = {
    # Cache all content including HTML pages
    cache_level = "cache_everything"
    
    # Edge cache TTL - how long Cloudflare keeps content cached
    edge_cache_ttl = var.edge_cache_ttl
    
    # Browser cache TTL - how long browsers keep content cached
    browser_cache_ttl = var.browser_cache_ttl
    
    # Always use HTTPS
    ssl = var.ssl_mode
    
    # Enable security features
    security_level = "medium"
  }
}

# Additional rule for API endpoints (if you have them)
# This rule caches static assets more aggressively
resource "cloudflare_page_rule" "static_assets" {
  zone_id  = var.zone_id
  target   = "${var.subdomain}/*.{jpg,jpeg,png,gif,css,js,svg,ico,woff,woff2}"
  priority = 2
  status   = "active"

  actions = {
    cache_level       = "cache_everything"
    edge_cache_ttl    = 86400  # 24 hours for static assets
    browser_cache_ttl = 86400
  }
}

# ------------------------------------------------------------
# Cloudflare Logpush - Datadog Integration
# ------------------------------------------------------------
# Sends Cloudflare logs to Datadog for monitoring and analytics

resource "cloudflare_logpush_job" "datadog" {
  count = var.enable_datadog && var.datadog_api_key != "" ? 1 : 0

  zone_id             = var.zone_id
  name                = "${var.environment}-cdn-datadog-logs"
  enabled             = true
  dataset             = "http_requests"  # Log HTTP requests
  
  # Datadog destination URL
  destination_conf = "datadog://?header_DD-API-KEY=${var.datadog_api_key}&ddsource=cloudflare&service=cdn-${var.environment}"

  # Output options - defines log format and fields
  output_options = jsonencode({
    field_names = [
      "BotScore",
      "BotScoreSrc",
      "CacheCacheStatus",
      "CacheResponseBytes",
      "CacheResponseStatus",
      "CacheTieredFill",
      "ClientASN",
      "ClientCountry",
      "ClientDeviceType",
      "ClientIP",
      "ClientRequestBytes",
      "ClientRequestHost",
      "ClientRequestMethod",
      "ClientRequestPath",
      "ClientRequestProtocol",
      "ClientRequestURI",
      "ClientSSLProtocol",
      "ClientSrcPort",
      "EdgeResponseBytes",
      "EdgeResponseStatus",
      "EdgeStartTimestamp",
      "RayID",
      "SecurityLevel",
      "WAFAction",
      "WAFProfile",
      "ZoneID"
    ]
  })

  # Upload frequency settings (replaces deprecated 'frequency' field)
  max_upload_records = 1000     # Max records per batch
  max_upload_bytes   = 5000000  # Max bytes per batch (5MB)

  # Filter to only logs for this subdomain
  filter = "ClientRequestHost eq \"${var.subdomain}\""
}

# ------------------------------------------------------------
# Cloudflare Logpush - Splunk Integration
# ------------------------------------------------------------
# Sends Cloudflare logs to Splunk for monitoring and analytics

resource "cloudflare_logpush_job" "splunk" {
  count = var.enable_splunk && var.splunk_token != "" && var.splunk_endpoint != "" ? 1 : 0

  zone_id             = var.zone_id
  name                = "${var.environment}-cdn-splunk-logs"
  enabled             = true
  dataset             = "http_requests"
  
  # Splunk HEC destination URL
  destination_conf = "${var.splunk_endpoint}?header_Authorization=Splunk%20${var.splunk_token}&sourcetype=cloudflare:json"

  # Output options - same fields as Datadog for consistency
  output_options = jsonencode({
    field_names = [
      "BotScore",
      "BotScoreSrc",
      "CacheCacheStatus",
      "CacheResponseBytes",
      "CacheResponseStatus",
      "CacheTieredFill",
      "ClientASN",
      "ClientCountry",
      "ClientDeviceType",
      "ClientIP",
      "ClientRequestBytes",
      "ClientRequestHost",
      "ClientRequestMethod",
      "ClientRequestPath",
      "ClientRequestProtocol",
      "ClientRequestURI",
      "ClientSSLProtocol",
      "ClientSrcPort",
      "EdgeResponseBytes",
      "EdgeResponseStatus",
      "EdgeStartTimestamp",
      "RayID",
      "SecurityLevel",
      "WAFAction",
      "WAFProfile",
      "ZoneID"
    ]
  })

  # Upload frequency settings (replaces deprecated 'frequency' field)
  max_upload_records = 1000     # Max records per batch
  max_upload_bytes   = 5000000  # Max bytes per batch (5MB)

  # Filter to only logs for this subdomain
  filter = "ClientRequestHost eq \"${var.subdomain}\""
}

# ------------------------------------------------------------
# Cache Reserve (Optional)
# ------------------------------------------------------------
# Cloudflare's persistent cache layer - keeps content cached longer
# Uncomment if you want to use this premium feature

# resource "cloudflare_zone_cache_reserve" "cdn" {
#   zone_id = var.zone_id
#   enabled = true
# }
