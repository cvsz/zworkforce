# =============================================================================
# Cloudflare WAF — zeaz.dev (Company Domain Edge Protection — Free Plan Only)
#
# ตั้งค่ากฎระดับ zone เพื่อป้องกันการโจมตีทั่วไป (Free-compatible custom rules)
# ก่อนส่งทราฟฟิกไปยัง origin ผ่าน Cloudflare Tunnel
# Note: Managed WAF rulesets (http_request_firewall_managed / cf.waf.score)
# require a paid Cloudflare plan and are disabled under the Free-only policy.
# =============================================================================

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
