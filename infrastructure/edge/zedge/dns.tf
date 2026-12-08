# =============================================================================
# Cloudflare DNS Records — Company Services
#
# Two categories:
#   1. Proxied CNAME records -> Cloudflare Tunnel (company_services)
#   2. Non-proxied A records  -> private company IPs (company_private_records)
# =============================================================================

resource "cloudflare_dns_record" "company_service" {
  for_each = var.company_services
  zone_id  = var.cloudflare_zone_id
  name     = each.key
  type     = "CNAME"
  content  = local.tunnel_cname
  ttl      = 1
  proxied  = true
  comment  = "${var.company_name} ${each.value.department} service: ${each.key} -> ${each.value.service}"
}

resource "cloudflare_dns_record" "company_private" {
  for_each = var.company_private_records
  zone_id  = var.cloudflare_zone_id
  name     = each.key
  type     = "A"
  content  = each.value.ip
  ttl      = each.value.ttl
  proxied  = false
  comment  = "${var.company_name} ${each.value.department} private record: ${each.key} (${each.value.ip})"
}
