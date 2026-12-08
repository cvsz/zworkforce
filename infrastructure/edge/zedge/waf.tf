# =============================================================================
# Cloudflare WAF — zeaz.dev (Company Domain Edge Protection)
#
# ตั้งค่ากฎหมายหลักระดับ zone เพื่อป้องกันการโจมตีทั่วไป
# ก่อนส่งทราฟฟิกไปยัง origin ผ่าน Cloudflare Tunnel
# =============================================================================

# WAF ruleset — โหมดโจมตีทั่วไป (OWASP Top 10, SQLi, XSS, ฯลฯ)
resource "cloudflare_ruleset" "company_waf_managed" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company WAF Managed Rules"
  kind    = "zone"
  phase   = "http_request_firewall_managed"

  rules = [
    {
      action      = "challenge"
      expression  = "(cf.waf.score >= 50 and cf.waf.score <= 59) and not (cf.client.bot)"
      description = "Challenge requests with medium WAF score (potential attack)"
    },
    {
      action      = "block"
      expression  = "(cf.waf.score >= 60) and not (cf.client.bot)"
      description = "Block requests with high WAF score (confirmed attack)"
    },
  ]
}

# WAF custom ruleset — ป้องกันเฉพาะสำหรับบริษัท
resource "cloudflare_ruleset" "company_waf_custom" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company WAF Custom Rules"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      action      = "block"
      expression  = "(http.request.uri.path contains \"/.env\") or (http.request.uri.path contains \"/wp-admin\") or (http.request.uri.path contains \"/phpmyadmin\") or (http.request.uri.path contains \"/admin\")"
      description = "Block access to sensitive paths"
    },
    {
      action      = "challenge"
      expression  = "(http.request.method == \"POST\") and (not http.request.uri.path contains \"/api/\")"
      description = "Challenge POST requests outside API paths"
    },
  ]
}

# WAF ruleset สำหรับ API endpoint โดยเฉพาะ
resource "cloudflare_ruleset" "company_waf_api" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company WAF API Rules"
  kind    = "zone"
  phase   = "http_request_firewall_custom"

  rules = [
    {
      action      = "challenge"
      expression  = "(http.request.host eq \"api.zcoder.zeaz.dev\") and (http.request.method == \"POST\") and (not cf.client.bot) and (http.request.headers[\"Content-Type\"] != \"application/json\")"
      description = "Challenge non-JSON POST requests to API"
    },
  ]
}

# Bot management — ยืนยันบอทที่น่าเชื่อถือ
resource "cloudflare_ruleset" "company_bot_management" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company Bot Management"
  kind    = "zone"
  phase   = "http_request_firewall_managed"

  rules = [
    {
      action      = "block"
      expression  = "(cf.client.bot) and (not cf.client.bot.verified)"
      description = "Block unverified bots"
    },
  ]
}
