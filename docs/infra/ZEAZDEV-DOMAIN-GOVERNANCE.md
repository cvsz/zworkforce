# ZEAZDEV Primary Domain Governance — zeaz.dev

**Status:** Proposed control-plane standard; production DNS and routing are not yet reconciled.  
**Owner (target):** ZEAZDEV domain operator through `cvsz/zworkforce`.  
**Zone:** `zeaz.dev`.  
**Primary public URL:** `https://zeaz.dev`.  
**Last source review:** 2026-12-16.

## 1. Objective and non-negotiable decisions

This document establishes one operational governance model for the ZEAZDEV domain and all of its subdomains.

1. `https://zeaz.dev` is the canonical corporate website and storefront entry point.
2. `https://www.zeaz.dev` should permanently redirect to `https://zeaz.dev` after the actual Worker/DNS owner and current traffic path have been verified.
3. Do not create or use `trade.zeaz.dev` as a replacement storefront. Binance Bot is a product presented inside the primary ZEAZDEV site.
4. `cvsz/zworkforce` is the target domain operations/control-plane repository for the zone-wide inventory, DNS desired state, Tunnel routing governance, Access policy inventory, TLS/security baseline, drift checks and operator runbooks.
5. Product repositories may declare their hostname requirements and application-level settings, but must not independently provision Cloudflare DNS, Tunnel, Access, WAF or zone-wide TLS resources.
6. A hostname/resource has exactly one authoritative IaC owner and one Terraform state address. Worker route ownership is tracked separately from DNS record ownership.
7. No live Cloudflare change is authorized by this document. Existing records, Workers, tunnels, Access apps and Terraform state must be inventoried and reconciled before any apply.

The target ownership model is a migration target. It does not silently transfer ownership of existing live records or Terraform state.

## 2. Target responsibility model

| Responsibility | Target owner | Boundary |
|---|---|---|
| Zone-wide hostname registry and lifecycle | `cvsz/zworkforce` | Canonical inventory and change governance |
| DNS records and DNSSEC/CAA desired state | `cvsz/zworkforce` | One Terraform state/module after migration |
| Cloudflare Tunnel inventory and route policy | `cvsz/zworkforce` | Runtime ingress reconciled with DNS and origins |
| Access applications and policies | `cvsz/zworkforce` | Explicit public/private classification; least privilege |
| WAF, rate limits, security headers, TLS baseline | `cvsz/zworkforce` | Zone-wide policy and documented exceptions |
| Worker/Pages application source and releases | Owning application repository | App code/deployment only; no duplicate DNS authority |
| Product API contracts, CORS, callback URLs, trusted-proxy config | Product repository | Configuration only; no Cloudflare credentials or zone mutation |
| Customer/business app logic | Product repositories | Must remain Cloudflare-provider agnostic |

### Existing migration sources (do not delete yet)

- `cvsz/zeaz-platform`: existing domain inventories, DNS/Tunnel/Worker references and legacy Terraform ownership evidence. Treat as migration source material until its resources and state are imported/reconciled.
- `cvsz/z-platform`: extracted platform implementation; not a second authority for the zone.
- `cvsz/zworkforce`: target operator. Its current Terraform stack owns only resources explicitly declared there; current README explicitly says it does not own the whole zone. This must remain true until the migration is complete and verified.
- Product repositories, including CME: retain hostname, CORS, callback and trusted-proxy configuration only. No Cloudflare provider, token, zone ID, Terraform state or DNS provisioning code.

## 3. Public/private hostname classes

Every hostname must be recorded with: owner, purpose, environment, DNS type/target, proxy state, Worker route (if any), Tunnel ID, ingress rule, origin service/port, Access policy, TLS posture, deployment workflow, health probe, data classification, lifecycle state and rollback reference.

| Class | Typical examples | Required controls |
|---|---|---|
| Corporate public | `zeaz.dev`, `www.zeaz.dev` | Publicly reachable; no Cloudflare Access login wall; canonical HTTPS and redirect policy |
| Public product | Approved public product sites | Public only by explicit owner approval; proxied edge; origin private |
| Authenticated application | `app`, `admin`, operator dashboards | Cloudflare Access with explicit identity selectors; MFA; short sessions; no allow-all |
| API | `api.zeaz.dev` and product API hosts | Authentication, rate limits, strict CORS allowlist, request validation, webhook signature validation and per-route policy |
| Infrastructure/observability | Grafana, Prometheus, Loki, SSH, admin panels | Private by default; Access/WARP or private connectivity; never public anonymous access |
| Development/staging | Explicit `dev` / `staging` names | Separate origins, credentials, data and Access policies; no production secrets |

A hostname must not be considered active merely because it appears in a README, Terraform file, route list or tunnel config. Mark it `planned`, `configured`, `live-verified`, `deprecated` or `retired` with evidence and timestamp.

## 4. Desired edge and origin architecture

```text
Public Internet
    |
    v
Cloudflare DNS (proxied records; no public origin IP)
    |
    +--> zeaz.dev / www.zeaz.dev
    |       +--> Corporate website Worker / approved public origin
    |       +--> www -> 308 redirect to https://zeaz.dev
    |
    +--> Approved public product hostnames
    |       +--> Worker or Cloudflare Tunnel
    |
    +--> Authenticated app / admin / API hostnames
            +--> Access / WAF / rate-limit / route policy
                    |
                    +--> Cloudflare Tunnel
                            |
                            +--> private loopback origin / reverse proxy
```

- Use proxied CNAME records to the reviewed Tunnel endpoint for self-hosted services; do not publish origin IP addresses.
- Bind origins to loopback/private interfaces wherever possible. Do not expose database ports or internal control-plane ports through public ingress.
- Use a default-deny final Tunnel ingress rule (`http_status:404`).
- Match path-specific Worker routes narrowly. A route on `api.zeaz.dev` must not shadow unrelated API paths.
- Keep Worker deployment ownership and DNS record ownership separate but explicitly linked in the hostname registry.
- Do not enable public access to dashboards, metrics, SSH, control-plane, wallet-admin or internal AI endpoints by hostname convention alone.

## 5. Security baseline

### DNS and domain integrity
- Verify registrar ownership, authoritative nameservers and Cloudflare zone status before any migration.
- Enable DNSSEC only after registrar DS and Cloudflare DNSKEY state are coordinated and independently verified.
- Maintain CAA records consistent with the certificate issuers actually used.
- No wildcard DNS or wildcard public Access bypass without a documented security exception.
- Keep one SPF TXT record only. Preserve existing MX, SPF, DKIM and DMARC records; never replace mail records based on assumptions.
- Enforce DMARC with reporting first, then move to quarantine/reject only after all legitimate senders are inventoried.

### TLS and edge
- Use Full (strict) TLS when origins support valid certificates; Tunnel origins may use private HTTP only on loopback/private links.
- Minimum TLS 1.2; prefer TLS 1.3.
- Enable HSTS only after apex, www and all required subdomains are confirmed HTTPS-ready; use includeSubDomains/preload only after a separate domain-wide impact review.
- Apply managed WAF protections and route-specific rate limits to public APIs and authentication endpoints.
- Avoid caching authenticated responses, API mutations, private content or responses containing tenant data.
- Set security headers at the correct application/Worker layer and test CSP before enforcement.

### Access and identity
- Corporate website and public storefront must not be unintentionally gated by Cloudflare Access.
- Administrative and infrastructure surfaces require explicit allow policies for named identities/groups, MFA and least privilege.
- No `everyone`, email-domain-wide or allow-all policy for privileged applications.
- Review Access session duration, IdP configuration, recovery path and break-glass ownership.
- Do not expose SSH as a public HTTP origin; use an approved Access TCP/WARP/private path.

### Secrets and state
- Use narrowly scoped Cloudflare API tokens, separated by environment and capability.
- Store secrets only in approved secret storage / protected CI environment; never in Git, logs, command arguments or generated reports.
- Terraform state must be encrypted, access-controlled, locked, backed up and recoverable. Never hand-edit state JSON or disable locking to bypass a writer.

## 6. Source review findings — 2026-12-16

These are repository-source findings, not live Cloudflare observations.

1. `cvsz/zworkforce/README.md` and `docs/ZEAZDEV-WORK-CONTEXT.md` explicitly state that the current repository manages only Cloudflare resources/hostnames declared in its Terraform and does not own the entire zone.
2. `cvsz/zworkforce/infrastructure/terraform/cloudflare/README.md` describes a product-specific stack (MooPiew and related app hostnames), not a complete zone-wide inventory.
3. `cvsz/zworkforce/deploy/cloudflare/tunnel-ingress.yml` contains a tunnel ID/account ID and many ingress rules. This file is configuration evidence only; it does not prove that this is the live tunnel configuration.
4. `cvsz/zeaz-platform/docs/infra/cloudflare-dns-ownership-matrix.md` records 41 hostnames and duplicate definitions across multiple Terraform/tunnel/Worker sources. It reports 8 source definitions for `app.zeaz.dev`, 7 for `zveo.zeaz.dev`, and 5 for `api.zeaz.dev` and `auth.zeaz.dev`. The document itself warns about conflicting origins and stale sources. These figures must be revalidated against current Git trees and Cloudflare before use as a live inventory.
5. `cvsz/zeaz-platform/docs/infra/cloudflare-dns-consolidation-plan.md` proposes a single `terraform/cloudflare-apps` module, but its referenced paths must be checked against the current default-branch tree before migration. The companion `infra/cloudflare/config/dns.yml` is a reference stub, not a complete DNS record set.
6. `cvsz/zeaz-platform/configs/platform/apps-public-url-list.json`, `docs/apps-public-url-list.md`, `workers/zeaz-loading/README.md` and `workers/zeaz-loading/wrangler.toml` do not consistently identify the current production owner/route for `www.zeaz.dev`. The Wrangler file labels its route as a legacy rollback artifact and points to `cvsz/zeaz-web`, while the README describes `zeaz-loading` as the corporate Worker. Resolve this before touching apex/www.
7. The historical DNS ownership matrix and tunnel manifests contain many hostnames and conflicting origin ports. Do not copy their entries into production desired state without live verification.

### Live-state verification currently unavailable

No authenticated Cloudflare zone/API connection was available in this work session. Public DNS/HTTP probes also could not be completed from the execution environment. Therefore the following are **unverified**: registrar, authoritative NS, DNSSEC, complete DNS records, MX/TXT/CAA, current zone/account IDs, active tunnels/connectors, live ingress, Workers routes, Access applications/policies, TLS settings, WAF/rate limits, origin health and DNS drift.

A previous external check on 2026-12-02 reported that `https://zeaz.dev` redirected to the Cloudflare Access login. Treat this as a historical warning, not current-state proof. Recheck whether the primary corporate/storefront entry point is publicly accessible before making any routing change.

## 7. Mandatory read-only discovery before reconciliation

Collect and timestamp the following evidence:

1. Registrar and Cloudflare zone identity: domain status, authoritative nameservers, zone ID, account ID, plan and DNSSEC/DS state.
2. Complete DNS export: all record types, TTL, proxy state, comments, record IDs, MX/SPF/DKIM/DMARC/CAA and verification TXT records.
3. Cloudflare Workers/Pages: scripts, routes, custom domains, D1 bindings, deployment environments, source repository, production branch and latest deployment result.
4. Cloudflare Tunnels: all tunnel IDs/names/status, connector replicas/health, public hostnames, ingress order, catch-all and origin reachability.
5. Cloudflare Access: applications, policies, precedence, IdPs, identity selectors, MFA and session durations.
6. Security settings: SSL/TLS mode, minimum TLS, HSTS, WAF rules, rate limits, cache rules, redirects, Transform Rules and DNSSEC.
7. Every repository's Terraform/OpenTofu resources and state: enumerate all providers, modules, resource addresses, backends, workspaces and ownership overlaps. Never publish state contents or secrets.
8. Origin inventory: service owner, private address/port, health/readiness endpoint, authentication boundary, data classification and rollback.
9. DNS and route probes from at least two independent networks/resolvers, plus HTTP/TLS certificate and redirect tests for every production hostname.
10. Mail delivery baseline: MX resolution, SPF, DKIM selectors, DMARC policy/report destination and current legitimate sending services.

Store raw exports securely. Publish only redacted summaries and checksums to Git.

## 8. Zero-downtime reconciliation sequence

| Phase | Work | Exit criteria |
|---|---|---|
| 0 — Discover | Read-only Cloudflare + Git + origin inventory | All live resources have IDs, owners and timestamps |
| 1 — Normalize | Build one hostname registry and classify every host | No unknown/duplicate owner without an explicit exception |
| 2 — Design | Produce canonical DNS/Worker/Tunnel/Access desired state | One owner per resource; origin and policy reviewed |
| 3 — State recovery | Back up every Terraform state and export live config | Verified checksums, lineage, locking and restore test |
| 4 — Import | Import existing records/resources into canonical state | No create/delete plan for already-live resources |
| 5 — Plan review | Generate saved plan and SHA-256 manifest | Independent reviewer approves exact plan digest |
| 6 — Controlled apply | Apply the exact approved saved plan | No unapproved resource replacement/deletion |
| 7 — Verify | DNS, TLS, redirects, Worker, Tunnel, Access and origin probes | All acceptance checks pass from independent networks |
| 8 — Retire legacy | Remove old modules/configs only after state ownership is transferred | No references, no live resource ownership, rollback window expired |

### Hard apply gate

A production apply is blocked unless all conditions hold:

- Correct Cloudflare account, zone, workspace and backend are displayed and independently checked.
- Complete pre-change DNS/Worker/Tunnel/Access export and Terraform state backups are available.
- All existing live resources are imported or explicitly documented as externally managed.
- Saved Terraform plan shows **zero unexpected deletes/replacements** and no record ownership conflict.
- Plan SHA-256 is recorded and approval is bound to that exact digest.
- Independent review and required CI/security checks pass.
- Rollback procedure and an operator with recovery access are present.
- Post-apply DNS/HTTP/TLS/Access/origin probes are ready.

If any condition fails: stop. Do not apply, delete records, recreate tunnels, change nameservers or alter MX/DKIM/SPF/DMARC.

## 9. Acceptance criteria

- `https://zeaz.dev` is the canonical, publicly reachable corporate website/storefront entry point.
- `https://www.zeaz.dev` redirects to the apex using HTTPS without an Access login wall.
- No unintended `trade.zeaz.dev` storefront exists.
- Every production hostname has exactly one documented DNS owner and one route/origin owner.
- No conflicting Terraform resource addresses or multiple states manage the same DNS record.
- No public origin IP or internal database/control-plane port is exposed.
- Public/private classification matches Access, WAF and rate-limit configuration.
- TLS certificates are valid, renewal is observable, and redirects are loop-free.
- DNSSEC and email authentication are verified without breaking legitimate mail delivery.
- Tunnel connector health, ingress ordering, origin readiness and catch-all behavior are verified.
- Backups and restore procedures are tested; drift checks and expiry/renewal monitoring are operational.
- Documentation and deployment pipelines agree with the live Cloudflare state.

## 10. Immediate blockers / required inputs

- Authenticated read-only Cloudflare access to enumerate the zone, DNS, Workers, Tunnels, Access and security settings.
- Read access to all relevant Terraform/OpenTofu states and current live `cloudflared` configuration.
- Confirmation of the active production corporate Worker/application owner for `zeaz.dev` and `www.zeaz.dev`.
- An operator-approved migration window only after the read-only audit and exact saved plan are reviewed.

**Current status:** Source-level governance design drafted. Live domain management, DNS reconciliation, production routing and Cloudflare security changes are not performed or verified.
