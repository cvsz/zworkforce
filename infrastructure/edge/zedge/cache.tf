# =============================================================================
# Cloudflare Cache Rules — zeaz.dev (Company Domain Edge Caching)
#
# กำหนดนโยบายแคชระดับ edge เพื่อลดภาระ origin และเร่งความเร็ว
# การตอบสนองสำหรับเนื้อหาที่เปลี่ยนแปลงน้อย
# =============================================================================

# Cache ruleset — แคชเนื้อหาสาธารณะบน company portal
resource "cloudflare_ruleset" "company_cache_rules" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company Cache Rules"
  kind    = "zone"
  phase   = "http_request_cache_settings"

  rules = [
    {
      action      = "set_cache_settings"
      expression  = "(http.request.host eq \"www.zeaz.dev\") and (http.request.uri.path contains \"/static/\" or http.request.uri.path contains \"/assets/\" or http.request.uri.path contains \"/images/\" or http.request.uri.path contains \"/css/\" or http.request.uri.path contains \"/js/\" or http.request.uri.path contains \"/favicon.ico\")"
      description = "Cache static assets on company portal"
      cache_settings = {
        cache_level       = "cache_everything"
        edge_cache_ttl    = 86400
        browser_cache_ttl = 604800
      }
    },
    {
      action      = "set_cache_settings"
      expression  = "(http.request.host eq \"api.zcoder.zeaz.dev\") and (http.request.method == \"GET\")"
      description = "Cache GET responses on API endpoint"
      cache_settings = {
        cache_level       = "cache_everything"
        edge_cache_ttl    = 60
        browser_cache_ttl = 300
      }
    },
    {
      action      = "skip"
      expression  = "(http.request.uri.path contains \"/api/\") and (http.request.method != \"GET\")"
      description = "Bypass cache for non-GET API requests"
    },
    {
      action      = "skip"
      expression  = "(http.request.host eq \"auth.zeaz.dev\")"
      description = "Bypass cache for auth portal"
    },
  ]
}
