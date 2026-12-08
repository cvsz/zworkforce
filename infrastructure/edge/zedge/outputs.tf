# =============================================================================
# Outputs — zeaz.dev Company Domain
# =============================================================================

output "company_domain" {
  value       = var.company_domain
  description = "The corporate domain managed by this configuration."
}

output "company_name" {
  value       = var.company_name
  description = "The company short name used in DNS comments."
}

output "tunnel_cname" {
  value       = local.tunnel_cname
  description = "Company Cloudflare Tunnel CNAME target (cfargotunnel.com) for DNS records."
}

output "company_service_dns_records" {
  value = {
    for k, r in cloudflare_dns_record.company_service : k => r.fqdn
  }
  description = "FQDNs of proxied company service CNAME records."
}

output "company_private_records" {
  value = {
    for k, r in cloudflare_dns_record.company_private : k => r.fqdn
  }
  description = "FQDNs of private (non-proxied) company A records."
}
