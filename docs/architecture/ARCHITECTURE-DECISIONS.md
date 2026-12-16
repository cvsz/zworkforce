# Architecture Decision Records (ADR) — AUSI Consolidation

**Baseline Date:** 2026-11-05 UTC+7  
**Monorepo:** `cvsz/zworkforce`  
**Governing Standard:** IEEE 1471 / ISO 42010 Architecture Decisions  

---

## ADR-001: Retention of Separate Bounded FastAPI Sidecars vs Central Consolidation

### Context
การตรวจสอบเบื้องต้นพบ FastAPI services 3 ชุดใน repository (`zworkforce/`, `packages/ztrader/zeaz-intelligence/`, `packages/zider/server/`) ทำให้เกิดข้อสงสัยว่าเป็นการสร้างโค้ดซ้ำหรือไม่

### Decision
**ปฏิเสธการยุบรวม (Do Not Consolidate) ทั้ง 3 ชุดเข้าด้วยกัน**
- `zworkforce/` ทำหน้าที่เป็น Core Orchestration & Control Plane
- `ztrader/zeaz-intelligence/` ทำหน้าที่เป็น Quantitative Financial Scoring & Paper Trading Sidecar
- `zider/server/` ทำหน้าที่เป็น Browser Companion BFF & Playwright Automation Agent
ทั้ง 3 มี Data Model, Dependencies, และ Security Boundary ที่แยกจากกันโดยสิ้นเชิง การคงเป็น Bounded Services แยกกันช่วยรักษา Domain Isolation และป้องกัน Dependency Bloat

---

## ADR-002: Canonical Authority of `packages/zarvis/` Over `services/` Mirrors

### Context
พบโมดูล Z.A.R.V.I.S. ซ้ำซ้อนระหว่าง `packages/zarvis/services/` และ `services/zarvis-*` โดยตรวจพบ Code Drift ซึ่ง `packages/zarvis/` มีฟีเจอร์ใหม่กว่า (เช่น `live_voice.mjs`, `skill-catalog.mjs`)

### Decision
กำหนดให้ **`packages/zarvis/` เป็น Canonical Source of Truth** แต่เพียงผู้เดียว
- การพัฒนาและทดสอบทั้งหมดต้องทำใน `packages/zarvis/`
- โฟลเดอร์ `services/zarvis-*` มีสถานะเป็น Deployment Mirrors ที่จะถูก sync โค้ดผ่าน automated PR หรือ build pipeline
- ห้ามลบ `services/` ทิ้งทันทีเพื่อป้องกัน Docker Compose และ CI workflows แตก

---

## ADR-003: Database-Enforced Idempotency for Durable Billing Ledger

### Context
Issue #346 ระบุถึงความเสี่ยงของการหักเครดิตซ้ำซ้อนและการสูญหายของ State เมื่อ Service รีสตาร์ทใน `services/billing-ledger`

### Decision
เปลี่ยนจาก In-Memory Balance มาใช้ **PostgreSQL Durable Store** (`postgres-store.mjs`) ร่วมกับ Migration `001_durable_billing_ledger.sql`
- บังคับใช้ `idempotency_key UNIQUE` constraint ในระดับฐานข้อมูล
- เมื่อตรวจพบ Key ซ้ำ ให้คืนค่า transaction เดิมทันทีโดยไม่ประมวลผลซ้ำ (HTTP 200/409 idempotent handling)
- บังคับ Fail-Closed ใน production environment เมื่อไม่ได้กำหนด DSN ของ PostgreSQL

---

## ADR-004: Tenant-Isolated Secret & Session Key Pools

### Context
Issue #398 และ #375 พบความเสี่ยงที่การนับ Rate Limit และการ Push ข้อมูลผ่าน SSE จะปะปนข้าม Tenant (Cross-tenant Data Leakage)

### Decision
- **AI Gateway (#398):** บังคับ prefix Redis keys ด้วย `ratelimit:{tenantId}:{key}` พร้อมส่ง header `X-RateLimit-Tenant`
- **zTrader Intelligence (#375):** ปรับปรุง `EventBus` ให้แยก `_subscribers_by_tenant` และปรับ `AnalysisStore` ให้มีคอลัมน์ `tenant_id` ในทุกตาราง
- **Zider BFF (#397):** แยกที่จัดเก็บไฟล์ PDF ตาม sub-directory ของ Tenant ID

---

## ADR-005: Strict Removal of Cloudflare PostgreSQL Ingress Exposure

### Context
Issue #385 และ #399 พบการประกาศ Route `/postgres` ไปยังพอร์ต `127.0.0.1:5432` ภายใน Cloudflare Tunnel Ingress

### Decision
**ถอดถอน Route และ Ingress ทั้งหมดที่เกี่ยวกับฐานข้อมูลออกจาก Cloudflare Tunnel ทันที**
- ห้าม Expose PostgreSQL Port สู่ Public Network
- การเชื่อมต่อฐานข้อมูลต้องกระทำผ่าน Private VPC, WireGuard Overlay, หรือ Internal Supabase Session Pooler ภายใต้ Server-Side Credential Boundary เท่านั้น
## ADR-006: Canonical ZEAZDEV Desktop Runtime Boundary

**Status:** Proposed for independent review  
**Date:** 2026-12-17  
**Scope:** Z.A.R.V.I.S. Desktop Runtime / ZEAZDEV LiveControl

### Context

The repository already contains the Z.A.R.V.I.S. command/orchestration, owner identity, task approval, action gateway, audit, perception, voice and Windows operator-client boundaries. The current Windows client is an owner-only operator surface that establishes local SSH forwards; it is not a Windows screen-capture or desktop-input agent. The existing perception service is consent-based and one-shot. SAGI computer-use code validates intent and provides read-only browser observation; it is not a host desktop executor.

A separate product stack would duplicate identity, approval, policy, audit, voice and model-routing responsibilities and could bypass existing controls.

### Decision

Implement any future desktop-runtime capability as a bounded addition inside the canonical `packages/zarvis/` tree, using `packages/contracts/` for versioned public contracts and existing Z.A.R.V.I.S. services for identity, orchestration, policy, approval and audit.

- The desktop runtime is a new adapter boundary, not a new control plane.
- Existing `services/zarvis-*` mirrors remain deployment mirrors; do not create a second canonical implementation there.
- Reuse the current owner identity and trusted server-side identity assertion. The client MUST NOT choose its own owner or tenant.
- Do not replace or silently change the one-shot semantics of `zarvis-perception`.
- Do not overload the current `apps/zarvis-windows` operator client with privileged capture or input execution. A separately permissioned user-session process is required.
- Do not add a parallel scheduler, identity service, approval database, audit ledger or provider gateway.

### Consequences

The runtime can evolve without duplicating platform authorities. New code requires a package owner, nearest `AGENTS.md` review, contracts, threat model, tests, security review and rollback plan. The current fixed owner identity remains a repository constraint until a separately reviewed multi-tenant design changes it.

---

## ADR-007: Separate Isolated Browser Automation from Host Desktop Observation

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

SAGI's Playwright browser runtime is an ephemeral, read-only browser observation adapter. It is not a Windows desktop controller. A browser page, DOM, accessibility tree, screenshot or model output is untrusted input. Browser request interception and origin filters are not a complete network security boundary.

### Decision

Maintain two distinct execution domains:

1. **Browser worker:** isolated Playwright context, disposable profile, explicit staging/demo origin allowlist, network-level egress restrictions and no access to host browser profiles or host filesystem outside an explicit workspace.
2. **Desktop agent:** native Windows user-session process that observes only the display/window chosen by the operator through the Windows system picker and exposes bounded UI Automation observations.

The two adapters may share versioned observation and audit contracts, but MUST NOT share browser cookies, host credentials, process privileges or implicit action capabilities.

- Phase 1 browser tools are observation-only and restricted to approved non-production test origins.
- Phase 1 browser navigation is treated as network-active and must remain inside the disposable worker and egress policy.
- No browser extension or existing signed-in browser profile is used in Phase 1.
- No live click, fill, key, scroll, upload, submit, download or host desktop input is enabled in Phase 1.

### Consequences

A browser failure cannot grant access to the host desktop. Browser isolation and desktop consent are independently revocable and auditable. Security relies on OS/container/network controls in addition to Playwright options.

---

## ADR-008: Windows User-Session Capture Uses System Consent and UI Automation

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

Windows provides Windows.Graphics.Capture for acquiring frames from a display or application window. Its system picker lets the user choose the capture target and displays a system capture border. Microsoft UI Automation exposes semantic desktop controls through a provider/client tree, but provider coverage differs among applications.

### Decision

The first Windows adapter MUST:

- Run as an unprivileged process in the interactive, logged-in user session; never as a Session 0 Windows service.
- Use Windows.Graphics.Capture and the system picker for capture-target selection, then preserve the visible system capture indicator.
- Use UI Automation as the primary semantic observation path; use bounded image analysis only when semantic data is unavailable or insufficient.
- Restrict observations to the selected window/process and apply node-count, depth, text-length and time budgets.
- Redact or omit password, token, payment and configured sensitive controls before any model transmission.
- Stop capture immediately when the operator revokes consent, closes the session or activates the local emergency stop.
- Report unsupported, protected or elevated surfaces as unsupported. Do not bypass UAC, secure desktop, integrity-level or OS permission boundaries.
- Include no real input implementation in Phase 1. Input interfaces may use fakes in tests only and must be disabled by default in all builds.

### Consequences

The operator remains visible and in control of capture. Applications with incomplete UI Automation support can use sampled local vision as an assistive observation path, not as authorization. Protected surfaces remain out of scope.

---

## ADR-009: Local AI Is a Provider Adapter, Not an Execution Authority

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

The repository already has a server-side model/provider routing boundary. A local vision-language model can describe screen content and propose structured observations, but model output is probabilistic and screen content can contain prompt injection.

### Decision

Integrate local inference through the existing model/provider routing boundary with an Ollama adapter where appropriate.

- Qwen3-VL 4B may be evaluated as an initial CPU/local vision candidate; it is not a fixed contract dependency or a performance guarantee.
- Model choice and quantization MUST be selected by repeatable benchmarks on the target Windows/WSL2 hardware (latency, memory, image quality and concurrency).
- The local endpoint MUST remain loopback/private; port 11434 MUST NOT be exposed to LAN, Cloudflare Tunnel or a public interface.
- Phase 1 defaults to local-only image processing. There is no silent cloud fallback. Any future external processing requires separate user consent, policy and data-egress review.
- UIA and browser content, screenshots, OCR, model output and page-provided tool metadata are untrusted data. They MUST NOT grant capabilities, alter policy, approve an action or supply credentials.
- Prefer UIA/DOM snapshots and event-driven keyframes over submitting every video frame to the model.
- Model output is validated against strict schemas and then re-authorized by server-side policy; the model never calls OS APIs directly.

### Consequences

The model can be replaced without changing contracts. Hardware limits and inference latency are explicit deployment decisions. Model output remains advisory.

---

## ADR-010: Windows-to-WSL Transport Is Local-Only and Mutually Authenticated

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

Windows 11 WSL2 supports NAT and Mirrored networking modes, but host/guest localhost behavior differs by mode and configuration. The existing Windows operator client already uses local SSH forwarding to reach a loopback-bound Linux runtime. A localhost URL alone does not authenticate the peer.

### Decision

Use a transport adapter between the Windows user-session agent and the WSL2 runtime, with these invariants:

- The Windows agent initiates the connection; the Windows host exposes no LAN/public listener for desktop control.
- The initial candidate is a WSL-local service reached over Windows-to-WSL localhost forwarding. The exact bind address, WSL networking mode and Windows Firewall behavior MUST be verified on supported configurations before implementation admission.
- Where localhost forwarding cannot meet the required peer-authentication and isolation tests, use a loopback-only authenticated SSH local-forward adapter that reuses the supported Windows OpenSSH trust path. Do not fall back to a LAN or public endpoint.
- Authenticate both peers, pin the expected runtime identity, use short-lived session-bound credentials, enforce expiry/revocation and protect host credentials with Windows DPAPI or an equivalent OS-protected store.
- Never place credentials in URL query strings, ordinary logs, browser storage, clipboard or persisted plaintext configuration.
- Enforce protocol version, request size, frame rate, timeout, replay/idempotency and per-session capability checks.
- Disconnect, expired credentials, unknown peer, stale session or transport ambiguity MUST fail closed.

### Consequences

NAT and Mirrored networking require separate tests. The transport is replaceable and is not coupled to an assumed WSL IP address. No public desktop-control ingress is introduced.

---

## ADR-011: MCP Tools Are Narrow Capabilities Behind Existing Z.A.R.V.I.S. Authorization

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

The repository has an MCP endpoint/client and an orchestrator with a strict tool allowlist. The current orchestrator README states that only `github.repository.status` is registered and unknown or mutating tools fail closed. Adding an MCP server does not itself create authorization, tenant isolation or an OS sandbox.

### Decision

Expose future desktop/browser capabilities only through the existing Z.A.R.V.I.S. tool registration, policy and audit path. Add no raw desktop-control route or general-purpose shell tool.

Phase 1 may register only read-only observation tools such as:

- `desktop.session.status`
- `desktop.windows.list` (limited to the selected user session)
- `desktop.capture.observe` (consent-bound)
- `desktop.uia.snapshot` (bounded and redacted)
- `desktop.session.stop` (local stop/revoke only)
- `browser.session.status`
- `browser.navigate` (disposable worker; approved staging/demo origins only)
- `browser.snapshot` and `browser.inspect`

Tool names above are proposed contract names, not claims that these tools already exist. No Phase 1 tool may click, type, press keys, submit forms, upload/download files or mutate the host.

- MCP HTTP transport MUST use an appropriate authenticated/authorized transport profile and validate token audience; stdio credentials MUST be process-scoped and least-privilege.
- Remote MCP servers are separate trust domains and are not allowed to inherit desktop-session authority.
- Tool schemas are strict, versioned and reject unknown fields; tool results are untrusted observations.
- Local stop must work independently of the LLM and remote network.
- Mutating capabilities require a future ADR/spec revision and exact approval, atomic claim, fencing, fresh-frame binding, in-flight stop and independent admission evidence.

### Consequences

MCP is an interoperability layer, not a privilege-escalation path. Existing Z.A.R.V.I.S. policy, approval and audit authorities remain canonical.

---

## ADR-012: Phase Gates Are Mandatory; Phase 0 Documents Do Not Authorize Phase 1 or Live Input

**Status:** Proposed for independent review  
**Date:** 2026-12-17

### Context

A desktop agent can access sensitive screen content and potentially cause external side effects. The repository already requires independent review, exact-head checks, consent, deny-by-default mutation, audit and rollback.

### Decision

- Phase 0 contains only audit, ADRs, integration contracts, threat model and test/acceptance criteria. It contains no runtime implementation, migration, secret, deployment or feature-flag enablement.
- Phase 1 may begin only after Phase 0 is merged to `main` with required CI/security checks and independent `policedbc` review.
- Phase 1 is observe-only on the real host. Real host click/type/scroll/key input, shell execution, file mutation, persistent browser profiles and public endpoints remain disabled.
- Phase 2 may test reversible input only in a disposable desktop/browser fixture after exact canonical approval binding, durable atomic claim and completion fencing, screen freshness, in-flight stop, network isolation, audit and independent security review are complete.
- Production or ordinary user-desktop mutation requires a separate admission decision backed by immutable exact-candidate evidence.
- The submitter `cvsz` MUST NOT self-approve. No branch protection, required check, CODEOWNERS or security gate may be bypassed.

### Consequences

A green documentation CI is not implementation approval. Phase advancement is evidence-based and reviewable; the runtime remains disabled until each gate is explicitly admitted.
