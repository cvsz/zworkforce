# =============================================================================
# Cloudflare Rate Limiting — zeaz.dev (Company Domain Edge Protection)
#
# จำกัดจำนวนคำขอต่อ IP เพื่อป้องกันการโจมตีแบบ brute-force และ DDoS
# ในระดับ edge ก่อนถึง origin
# =============================================================================

# Rate limit สำหรับ API endpoint (api.zcoder.zeaz.dev)
resource "cloudflare_ruleset" "company_api_rate_limit" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company API Rate Limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      action = "challenge"
      expression = "(http.request.host eq \"api.zcoder.zeaz.dev\")"
      description = "Rate limit API requests: 100 requests per minute per IP"
      ratelimit = {
        characteristics = ["ip.src"]
        period         = 60
        requests_per_period = 100
      }
    },
  ]
}

# Rate limit สำหรับ Auth Portal
resource "cloudflare_ruleset" "company_auth_rate_limit" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company Auth Rate Limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      action = "challenge"
      expression = "(http.request.host eq \"auth.zeaz.dev\") and (http.request.method == \"POST\")"
      description = "Rate limit auth login: 10 requests per minute per IP"
      ratelimit = {
        characteristics = ["ip.src"]
        period         = 60
        requests_per_period = 10
      }
    },
  ]
}

# Rate limit สำหรับ Company Portal (www.zeaz.dev)
resource "cloudflare_ruleset" "company_portal_rate_limit" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company Portal Rate Limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      action = "challenge"
      expression = "(http.request.host eq \"www.zeaz.dev\")"
      description = "Rate limit portal requests: 300 requests per minute per IP"
      ratelimit = {
        characteristics = ["ip.src"]
        period         = 60
        requests_per_period = 300
      }
    },
  ]
}

# Rate limit สำหรับทุก hostname บน zeaz.dev (catch-all)
resource "cloudflare_ruleset" "company_catchall_rate_limit" {
  zone_id = var.cloudflare_zone_id
  name    = "ZEAZ Company Catch-all Rate Limit"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      action = "challenge"
      expression = "(http.request.host contains \"zeaz.dev\")"
      description = "Rate limit all requests: 1000 requests per minute per IP (catch-all)"
      ratelimit = {
        characteristics = ["ip.src"]
        period         = 60
        requests_per_period = 1000
      }
    },
  ]
}
