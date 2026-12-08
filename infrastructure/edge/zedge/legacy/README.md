# Cloudflare Infrastructure — `zeaz.dev` (Company Domain)

Clean, modular Terraform for managing Cloudflare DNS, Tunnel, and Zero Trust
Access on the **ZEAZ company domain** (`zeaz.dev`).

Create **only the important subdomains**. All other app service packages live
under `www.zeaz.dev/` using path-based routing — no subdomain sprawl.

## Directory layout

| File | Purpose |
|------|---------|
| `versions.tf` | Terraform + provider version constraints |
| `providers.tf` | Cloudflare provider block |
| `variables.tf` | Input variables (tokens, IDs, company services, access) |
| `main.tf` | Company Tunnel UUID parsing + CNAME target |
| `dns.tf` | `cloudflare_dns_record` resources (CNAME + A) |
| `tunnel.tf` | Company Tunnel ingress config (opt-in, fail-closed) |
| `access.tf` | Company Zero Trust Access applications |
| `outputs.tf` | Computed outputs |
| `terraform.tfvars.example` | Example variable values (copy to `terraform.tfvars`) |

## Domain structure

| Hostname | Purpose | Routing |
|----------|---------|---------|
| `zcoder.zeaz.dev` | ZCoder WebApp | Proxied CNAME → Tunnel |
| `api.zcoder.zeaz.dev` | ZCoder FastAPI Backend | Proxied CNAME → Tunnel (path `^/api(/.*)?$`) |
| `auth.zeaz.dev` | ZEAZ Auth Portal | Proxied CNAME → Tunnel |
| `piewdash.zeaz.dev` | MooPiew Dashboard | Proxied CNAME → Tunnel (Zero Trust Access) |
| `www.zeaz.dev` | Company portal | Proxied CNAME → Tunnel |
| `www.zeaz.dev/<app>` | Other app service packages | Path-based routing (tunnel ingress / reverse proxy) |
| `ha-a.zeaz.dev`, `ha-b.zeaz.dev` | Private infra | Non-proxied A records |

## Quick start

```sh
# 1. Copy example vars and fill in real values
cp terraform.tfvars.example terraform.tfvars
chmod 600 terraform.tfvars   # never commit real secrets

# 2. Initialize
terraform init

# 3. Plan (review before applying)
terraform plan

# 4. Apply (only after review)
terraform apply
```

## Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `cloudflare_api_token` | string (sensitive) | — | Scoped API token (DNS:Edit + Zero Trust:Edit) |
| `cloudflare_account_id` | string | — | 32-hex Cloudflare Account ID |
| `cloudflare_zone_id` | string | — | 32-hex Zone ID for `zeaz.dev` |
| `cloudflare_tunnel_id` | string | — | Company Tunnel ID (UUID or 32-hex) |
| `company_domain` | string | `"zeaz.dev"` | Corporate domain name |
| `company_name` | string | `"ZEAZ"` | Company short name for DNS comments |
| `company_services` | map(object) | `{}` | Important subdomains + `www.zeaz.dev` only |
| `company_private_records` | map(object) | `{}` | Critical private IPs only |
| `company_access_apps` | map(object) | `{}` | Zero Trust Access allowlists |
| `manage_tunnel_config` | bool | `false` | Enable tunnel ingress config (fail-closed) |

## Example `terraform.tfvars` — important subdomains only

```hcl
company_services = {
  "zcoder.zeaz.dev" = {
    service     = "http://127.0.0.1:8420"
    department  = "engineering"
  }
  "api.zcoder.zeaz.dev" = {
    service     = "http://127.0.0.1:8088"
    path        = "^/api(/.*)?$"
    department  = "engineering"
  }
  "auth.zeaz.dev" = {
    service     = "http://127.0.0.1:8080"
    department  = "security"
  }
  "www.zeaz.dev" = {
    service     = "http://127.0.0.1:8420"
    department  = "engineering"
    description = "Company portal — app packages under /app-name/"
  }
}
```

## Path-based apps under www.zeaz.dev/

App service packages that do not need their own subdomain should be exposed as
paths under `www.zeaz.dev/`, for example:

- `www.zeaz.dev/app1`
- `www.zeaz.dev/app2`
- `www.zeaz.dev/tools`

Path-based routing is handled by the **Cloudflare Tunnel ingress config** or an
**internal reverse proxy** — not by creating separate DNS records. When
`manage_tunnel_config = true`, add path-based ingress rules in `tunnel.tf`
matching `www.zeaz.dev/<app>` to the appropriate origin service.

## Security notes

- **Never commit `terraform.tfvars`** containing real tokens or emails.
- `manage_tunnel_config` defaults to `false`. Flip to `true` only after
  importing the existing remote tunnel ingress, otherwise you may overwrite
  unrelated routes.
- All Access applications use exact email allowlists — no domain-wide
  selectors, per company security policy.
