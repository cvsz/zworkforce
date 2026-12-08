# =============================================================================
# Cloudflare Infrastructure — zeaz.dev (Company Domain)
# =============================================================================
# zeaz.dev is the corporate domain for ZEAZ company infrastructure.
# All subdomains map to company services/departments.
#
# All secrets must be supplied via environment variables (TF_VAR_*) or a
# private terraform.tfvars — never committed to version control.
# =============================================================================

variable "cloudflare_api_token" {
  type        = string
  sensitive   = true
  description = "Scoped Cloudflare API token (DNS:Edit + Zero Trust:Edit) for the ZEAZ company zone."
  validation {
    condition     = length(trimspace(var.cloudflare_api_token)) >= 20
    error_message = "cloudflare_api_token must be a real scoped token (>= 20 chars)."
  }
}

variable "cloudflare_account_id" {
  type        = string
  description = "Cloudflare Account ID that owns the company Tunnel and zone."
  validation {
    condition     = can(regex("^[0-9a-f]{32}$", lower(var.cloudflare_account_id)))
    error_message = "cloudflare_account_id must be 32 hexadecimal characters."
  }
}

variable "cloudflare_zone_id" {
  type        = string
  description = "Cloudflare Zone ID for the zeaz.dev company zone."
  validation {
    condition     = can(regex("^[0-9a-f]{32}$", lower(var.cloudflare_zone_id)))
    error_message = "cloudflare_zone_id must be 32 hexadecimal characters."
  }
}

variable "cloudflare_tunnel_id" {
  type        = string
  description = "Company Cloudflare Tunnel ID (UUID or 32-hex) used for shared ingress."
  validation {
    condition     = can(regex("^[0-9a-fA-F]{32}$", var.cloudflare_tunnel_id)) || can(regex("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$", var.cloudflare_tunnel_id))
    error_message = "cloudflare_tunnel_id must be a UUID or 32 hexadecimal characters."
  }
}

variable "company_domain" {
  type        = string
  default     = "zeaz.dev"
  description = "The corporate domain name managed by this configuration."
}

variable "company_name" {
  type        = string
  default     = "ZEAZ"
  description = "Company short name used in DNS record comments and resource descriptions."
}

# -----------------------------------------------------------------------------
# Company service routes: subdomain -> { service, path?, department? }
#
# Example:
#   company_services = {
#     "zcoder.zeaz.dev" = {
#       service     = "http://127.0.0.1:8420"
#       department  = "engineering"
#     }
#     "api.zcoder.zeaz.dev" = {
#       service     = "http://127.0.0.1:8088"
#       path        = "^/api(/.*)?$"
#       department  = "engineering"
#     }
#   }
# -----------------------------------------------------------------------------
variable "company_services" {
  type = map(object({
    service     = string
    path        = optional(string, null)
    department  = optional(string, "general")
    description = optional(string, "")
  }))
  description = "Company subdomain -> origin service mapping via Cloudflare Tunnel."
  default     = {}
}

# -----------------------------------------------------------------------------
# Private/internal A records (non-proxied) for company infrastructure
# -----------------------------------------------------------------------------
variable "company_private_records" {
  type = map(object({
    ip        = string
    ttl       = optional(number, 1)
    department = optional(string, "infrastructure")
    comment   = optional(string, "")
  }))
  description = "Non-proxied A records for private company hostnames."
  default     = {}
}

# -----------------------------------------------------------------------------
# Company Zero Trust Access applications
# -----------------------------------------------------------------------------
variable "company_access_apps" {
  type = map(object({
    domain               = string
    name                 = string
    department           = optional(string, "general")
    session_duration     = optional(string, "8h")
    allowed_emails       = list(string)
    app_launcher_visible = optional(bool, false)
  }))
  description = "Company Zero Trust Access applications protected by email allowlist."
  default     = {}
}

# -----------------------------------------------------------------------------
# Tunnel config management (fail-closed)
# -----------------------------------------------------------------------------
variable "manage_tunnel_config" {
  type        = bool
  default     = false
  description = "Set true only after importing/reviewing the current remote tunnel ingress. Applying without review may replace unrelated routes."
}
