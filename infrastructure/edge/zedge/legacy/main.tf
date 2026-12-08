# =============================================================================
# Cloudflare — zeaz.dev (Company Domain)
#
# Parses the company Tunnel ID into canonical UUID form and computes the
# cfargotunnel.com CNAME target used by all proxied company service records.
# =============================================================================

locals {
  # Normalize the tunnel ID into canonical UUID form (8-4-4-4-12 hex groups).
  tunnel_id_compact = lower(replace(var.cloudflare_tunnel_id, "-", ""))
  tunnel_uuid = format(
    "%s-%s-%s-%s-%s",
    substr(local.tunnel_id_compact, 0, 8),
    substr(local.tunnel_id_compact, 8, 4),
    substr(local.tunnel_id_compact, 12, 4),
    substr(local.tunnel_id_compact, 16, 4),
    substr(local.tunnel_id_compact, 20, 12),
  )
  tunnel_cname = "${local.tunnel_uuid}.cfargotunnel.com"
}
