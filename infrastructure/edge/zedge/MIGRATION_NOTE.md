# Migration Note — Cloudflare Terraform → `zedge`

ย้ายไฟล์ infrastructure Cloudflare สำหรับโดเมน `zeaz.dev` จากตำแหน่งเดิมไปอยู่ภายใต้โครงสร้าง `zedge` แล้ว

## การเปลี่ยนแปลงเส้นทางไฟล์

| รายการ | เส้นทางเดิม | เส้นทางใหม่ |
|--------|-----------|------------|
| Cloudflare Terraform (zeaz.dev) | `/home/cvsz/zworkforce/infrastructure/terraform/cloudflare/` | `/home/cvsz/zworkforce/infrastructure/edge/zedge/` |

## ไฟล์ทั้งหมดใน `edge/zedge/`

| ไฟล์ | รายละเอียด |
|------|-------------|
| `versions.tf` | Terraform + provider `cloudflare/cloudflare ~> 5.28` |
| `providers.tf` | Cloudflare provider block |
| `variables.tf` | Input variables (tokens, IDs, SSL settings, services) |
| `main.tf` | Company Tunnel UUID parsing + CNAME target |
| `dns.tf` | `cloudflare_dns_record` resources (CNAME proxied + A private) |
| `ssl.tf` | SSL/TLS zone settings (`cloudflare_zone_setting`) |
| `tunnel.tf` | Company Tunnel ingress config (hostname + path-based, opt-in) |
| `outputs.tf` | Computed outputs |
| `waf.tf` | WAF managed + custom + API + bot management rules |
| `rate-limit.tf` | Rate limiting per IP (API/Auth/Portal/Catch-all) |
| `cache.tf` | Edge cache rules (static assets, API GET, bypass non-GET/auth) |
| `logpush.tf` | Logpush jobs (HTTP requests + firewall events, opt-in) |
| `terraform.tfvars.example` | Example variable values (copy to `terraform.tfvars`) |
| `README.md` | คู่มือการใช้งาน |
| `legacy/` | ไฟล์ .tf เดิมที่ย้ายมาก่อนหน้านี้ |

## สถานะ Terraform

- `terraform init -upgrade` → สำเร็จ (provider `cloudflare/cloudflare v5.28.1`)
- `terraform validate` → **Success** (ผ่าน validation, เหลือแค่ warning เรื่อง `logpull_options` deprecated)
- `terraform apply` → **ยังไม่ได้รัน** (ต้องการ `terraform.tfvars` ที่มี token/compartment ID จริงก่อน)

## สถานะบริการ ZCoder (container `zcoder`)

- แก้ไข `docker-compose.yml`: เปลี่ยน default `CMD ["--help"]` → `command: ["--interactive"]` ให้ container ทำงานค้างเป็นบริการ persistent
- `docker compose up -d zcoder` → **Up, healthy** (healthcheck ผ่าน)
- `zcoder-llm` (llama.cpp) → **Up, healthy**
- `zPostgreSQL` → **Up, healthy** (port 5432)

## หมายเหตุ

- `terraform.tfvars` **ห้าม commit** ลง git (มี credential จริง) ใช้เฉพาะ `terraform.tfvars.example`
- ก่อน `terraform apply` ต้องเติมค่าจริงใน `terraform.tfvars`: `cloudflare_api_token`, `cloudflare_account_id`, `cloudflare_zone_id`, `cloudflare_tunnel_id`
- Zero Trust Access ปิดใช้งานแล้ว (ไม่มี `company_access_apps`)
- Private A records (`zwsl`, `ha-a`, `ha-b`) ใช้ `proxied = false` (DNS-only) ตามนโยบาย Cloudflare (ไม่รองรับ proxy สำหรับ private IP RFC 1918)
