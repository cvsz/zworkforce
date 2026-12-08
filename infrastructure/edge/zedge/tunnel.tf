# =============================================================================
# Cloudflare Tunnel Ingress Configuration — Company Domain (opt-in)
#
# WARNING: This resource replaces the remote tunnel ingress config.
# Set manage_tunnel_config = true ONLY after importing and reviewing the
# current remote ingress. Applying prematurely may drop unrelated routes.
# =============================================================================

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "company_tunnel" {
  count      = var.manage_tunnel_config ? 1 : 0
  account_id = var.cloudflare_account_id
  tunnel_id  = local.tunnel_uuid
  source     = "cloudflare"

  config = {
    ingress = concat(
      [
        # Hostname-based ingress rules for proxied subdomains
        for hostname, route in var.company_services : {
          hostname = hostname
          service  = route.service
        }
      ],
      [
        # Path-based ingress rules for www.zeaz.dev/<app> services
        for hostname, route in var.company_services : {
          hostname = hostname
          path     = route.path
          service  = route.service
        } if route.path != null
      ],
      [{ service = "http_status:404" }],
    )
  }
}
