# =============================================================================
# Cloudflare Logpush — zeaz.dev (Company Domain Edge Observability)
#
# ส่ง log การเข้าถึงและเหตุการณ์ด้านความปลอดภัยจาก edge
# ไปยังปลายทางสำหรับการวิเคราะห์และการแจ้งเตือน
# =============================================================================

# Logpush สำหรับ HTTP requests (ต้องมี destination ที่ตั้งค่าไว้แล้วใน Cloudflare)
resource "cloudflare_logpush_job" "company_http_requests" {
  zone_id        = var.cloudflare_zone_id
  name           = "ZEAZ Company HTTP Requests"
  dataset        = "http_requests"
  logpull_options = "fields=RayID,ClientIP,EdgeStartTimestamp,EdgeEndTimestamp,ClientRequestMethod,ClientRequestURI,EdgeResponseStatus,EdgeResponseBytes,ClientRequestHost,ClientRequestUserAgent,EdgeColoCode,EdgePathingOp,EdgePathingSrc,EdgePathingStatus,WAFMatchedRule,WAFRuleMessage,WAFRuleId,WAFProfile,WAFAction,BotScore,VerifiedBot,CacheCacheStatus,CacheResponseBytes,CacheTieredFill,CacheTieredFillReason,CacheCacheStatus,OriginResponseStatus,OriginResponseBytes,OriginSSLProtocol,OriginTCPHandshakeDuration,OriginResponseDuration,EdgeRequestDuration,EdgeResponseCompressionRatio,EdgeResponseContentType"
  destination_conf = "s3://ZEAZ-LOGS-BUCKET/zeaz-dev/http-requests/"
  frequency      = "high"
  enabled        = false  # เปิดเมื่อ destination พร้อมแล้ว
}

# Logpush สำหรับ WAF events
resource "cloudflare_logpush_job" "company_waf_events" {
  zone_id        = var.cloudflare_zone_id
  name           = "ZEAZ Company WAF Events"
  dataset        = "firewall_events"
  logpull_options = "fields=RayID,ClientIP,EdgeStartTimestamp,ClientRequestMethod,ClientRequestURI,EdgeResponseStatus,ClientRequestHost,ClientRequestUserAgent,EdgeColoCode,WAFMatchedRule,WAFRuleMessage,WAFRuleId,WAFProfile,WAFAction,WAFSource,WAFVerifiedPriority,WAFThreatScore,WAFAlertMessage"
  destination_conf = "s3://ZEAZ-LOGS-BUCKET/zeaz-dev/waf-events/"
  frequency      = "high"
  enabled        = false  # เปิดเมื่อ destination พร้อมแล้ว
}
