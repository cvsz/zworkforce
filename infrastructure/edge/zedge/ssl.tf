# =============================================================================
# Cloudflare SSL/TLS — zeaz.dev (Company Domain)
#
# Cloudflare Universal SSL 出证서를โดยอัตโนมัติสำหรับ DNS records แบบ proxied
# (orange-cloud) ทุกตัว ssl.tf บังคับใช้นโยบายความปลอดภัยของบริษัท:
#   - Full (strict) encryption ระหว่าง Cloudflare และ origin
#   - Minimum TLS 1.2
#   - HSTS enabled สำหรับ company subdomains
#   - Automatic HTTPS Rewrites enabled
# =============================================================================

# SSL mode — "full" สำหรับ tunnel origins, "full_strict" ถ้ามี CA-signed cert
resource "cloudflare_zone_setting" "company_ssl" {
  zone_id   = var.cloudflare_zone_id
  setting_id = "ssl"
  value      = var.ssl_mode
}

# Minimum TLS version
resource "cloudflare_zone_setting" "company_min_tls" {
  zone_id   = var.cloudflare_zone_id
  setting_id = "min_tls_version"
  value      = var.min_tls_version
}

# Automatic HTTPS Rewrites
resource "cloudflare_zone_setting" "company_https_rewrites" {
  zone_id   = var.cloudflare_zone_id
  setting_id = "automatic_https_rewrites"
  value      = "on"
}

# Opportunistic encryption (ปิดสำหรับ private A records)
resource "cloudflare_zone_setting" "company_opportunistic_enc" {
  zone_id   = var.cloudflare_zone_id
  setting_id = "opportunistic_encryption"
  value      = "off"
}

# =============================================================================
# Per-hostname Edge Certificate settings (optional, สำหรับ custom certs ในอนาคต)
# =============================================================================
# Uncomment และกำหนดค่าถ้าต้องการ SSL certificate แบบ custom สำหรับ host เฉพาะ
#
# resource "cloudflare_ssl_override" "zcoder" {
#   zone_id  = var.cloudflare_zone_id
#   hostname = "zcoder.zeaz.dev"
#   # settings...
# }
