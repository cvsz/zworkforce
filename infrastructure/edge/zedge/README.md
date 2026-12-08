# Cloudflare Infrastructure — `zeaz.dev` (Company Domain)

Clean, modular Terraform for managing Cloudflare DNS, Tunnel, SSL/TLS, and
Zero Trust Access on the **ZEAZ company domain** (`zeaz.dev`).

Create **only the important subdomains**. All other app service packages live
under `www.zeaz.dev/` using path-based routing — no subdomain sprawl.

## HTTPS / SSL

All proxied (orange-cloud) records use **Cloudflare Universal SSL** automatically.
SSL/TLS settings are enforced via `cloudflare_zone_settings_override`:

| Setting | Default | Description |
|---------|---------|-------------|
| SSL mode | `full` | Encrypted connection between Cloudflare and origin |
| Min TLS version | `1.2` | Minimum TLS version accepted by Cloudflare edge |
| Auto HTTPS Rewrites | `on` | Rewrites http:// → https:// on responses |

Use `ssl_mode = "full_strict"` only if your origin has a valid CA-signed certificate.
For origins behind Cloudflare Tunnel (HTTP origins), `full` is recommended.

## Directory layout

| File | Purpose |
|------|---------|
| `versions.tf` | Terraform + provider version constraints |
| `providers.tf` | Cloudflare provider block |
| `variables.tf` | Input variables (tokens, IDs, SSL settings, services) |
| `main.tf` | Company Tunnel UUID parsing + CNAME target |
| `dns.tf` | `cloudflare_dns_record` resources (CNAME + A) |
| `ssl.tf` | SSL/TLS zone settings (Universal SSL enforcement) |
| `tunnel.tf` | Company Tunnel ingress config (opt-in, fail-closed) |
| `outputs.tf` | Computed outputs |
| `waf.tf` | WAF managed + custom + API + bot management rules |
| `rate-limit.tf` | Rate limiting per IP (API/Auth/Portal/Catch-all) |
| `cache.tf` | Edge cache rules (static assets, API GET, bypass non-GET/auth) |
| `logpush.tf` | Logpush jobs (HTTP requests + firewall events, opt-in) |
| `terraform.tfvars.example` | Example variable values (copy to `terraform.tfvars`) |
| `MIGRATION_NOTE.md` | บันทึกการย้ายจาก `terraform/cloudflare/` → `edge/zedge/` |

## Domain structure

| Hostname | Purpose | Routing | SSL |
|----------|---------|---------|-----|
| `zcoder.zeaz.dev` | ZCoder WebApp | Proxied CNAME → Tunnel | Universal SSL |
| `api.zcoder.zeaz.dev` | ZCoder FastAPI Backend | Proxied CNAME → Tunnel (path `^/api(/.*)?$`) | Universal SSL |
| `auth.zeaz.dev` | ZEAZ Auth Portal | Proxied CNAME → Tunnel | Universal SSL |
| `www.zeaz.dev` | Company portal | Proxied CNAME → Tunnel | Universal SSL |
| `www.zeaz.dev/<app>` | Other app service packages | Path-based routing (tunnel ingress / reverse proxy) | Universal SSL |
| `zwsl.zeaz.dev`, `ha-a.zeaz.dev`, `ha-b.zeaz.dev` | Private infra | Non-proxied A records | DNS-only (no SSL termination by CF) |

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
| `cloudflare_api_token` | string (sensitive) | — | Scoped API token (DNS:Edit + Zone Settings:Edit + SSL:Edit) |
| `cloudflare_account_id` | string | — | 32-hex Cloudflare Account ID |
| `cloudflare_zone_id` | string | — | 32-hex Zone ID for `zeaz.dev` |
| `cloudflare_tunnel_id` | string | — | Company Tunnel ID (UUID or 32-hex) |
| `ssl_mode` | string | `"full"` | Cloudflare SSL/TLS mode (off, flexible, full, full_strict) |
| `min_tls_version` | string | `"1.2"` | Minimum TLS version on Cloudflare edge |
| `company_domain` | string | `"zeaz.dev"` | Corporate domain name |
| `company_name` | string | `"ZEAZ"` | Company short name for DNS comments |
| `company_services` | map(object) | `{}` | Important subdomains + `www.zeaz.dev` only |
| `company_private_records` | map(object) | `{}` | Critical private IPs only |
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

- **Never commit `terraform.tfvars`** containing real tokens.
- `manage_tunnel_config` defaults to `false`. Flip to `true` only after
  importing the existing remote tunnel ingress, otherwise you may overwrite
  unrelated routes.
- **Zero Trust Access is disabled** — all company services are open via
  Cloudflare Tunnel without email allowlisting.
- Private A records (`zwsl`, `ha-a`, `ha-b`) are DNS-only (not proxied) —
  Cloudflare does not terminate SSL for private IP addresses.

## Migration Note

ไฟล์ infrastructure Cloudflare สำหรับ `zeaz.dev` ถูกย้ายจาก
`infrastructure/terraform/cloudflare/` → `infrastructure/edge/zedge/`
แล้ว ดูรายละเอียดการย้ายได้ใน `MIGRATION_NOTE.md`
