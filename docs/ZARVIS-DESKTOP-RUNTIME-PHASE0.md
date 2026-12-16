# Z.A.R.V.I.S. Desktop Runtime — Phase 0 Audit and Implementation Specification

**Status:** Phase 0 specification; proposed, not implemented  
**Audit date:** 2026-12-16  
**Repository:** `cvsz/zworkforce`  
**Audited base:** `main` at `11c9430ccab4b9d7da95a0c763706ce0c0d6c03c`  
**Target integration branch:** `main` through reviewed pull requests only  
**Deployment scope:** Local-first Windows 11 + WSL2 + native Linux; no production infrastructure changes

## 1. Executive decision

Build a native, local-first desktop runtime as a new Z.A.R.V.I.S. capability. Reuse zWorkforce identity, durable task state, policy, approval, audit and model-routing boundaries. Do not replace the existing Z.A.R.V.I.S. voice, perception, action-gateway, browser-observation or Windows operator-client implementations.

The current SAGI Computer Use work is a useful **experimental browser-observation and authorization-contract foundation**. It is not a desktop controller and is not approved for live browser mutation or host desktop input. The first implementation slice must therefore be observe-only on the real host, with input adapters testable behind disabled-by-default gates until canonical authorization, fencing, emergency-stop and verification requirements are met.

### Non-goals

- No production deployment, infrastructure apply, Cloudflare/DNS/tunnel change, secret rotation or production database migration in Phase 0.
- No public remote-desktop endpoint or inbound listener on the Windows host.
- No unattended control of the operator's interactive desktop.
- No arbitrary shell, filesystem, credential-store, payment, financial, account-security or destructive actions.
- No replacement of existing voice, orchestrator, policy, approval or audit systems.
- No claim that a local model or OpenAI product internals have been reproduced.

## 2. Audited repository baseline

### 2.1 Verified repository state

- Default branch: `main`.
- Audited HEAD: `11c9430ccab4b9d7da95a0c763706ce0c0d6c03c`.
- Root `AGENTS.md`, `README.md`, `ARCHITECTURE.md`, `SECURITY.md`, `docs/THREAT-MODEL.md`, `packages/zarvis/AGENTS.md` and relevant Z.A.R.V.I.S. component documentation were inspected.
- GitHub reported successful push workflows for the audited SHA: ZARVIS, CMe Operator Contract, CI, CodeQL and Windows Client.
- GitHub reported 20 open PR search results and 24 open issue search results in the queried result window. This is not a complete paginated inventory.
- The GitHub connector did not expose a local working-tree status. No local clone status is claimed.
- Server-side branch protection/ruleset configuration could not be verified through the available read interface.

### 2.2 Existing components and their actual boundaries

| Existing component | Verified responsibility | Desktop-runtime implication |
|---|---|---|
| `zworkforce/sagi_computer_use.py` | Validates bounded observe/click/type/scroll/key intent metadata bound to tenant, actor, plan, session and screen digest | Reuse intent concepts; it is not an executor |
| `zworkforce/sagi_computer_session.py` | Validates supplied session/approval snapshots and emergency-stop callback | Preflight only; requires canonical live authority at execution |
| `zworkforce/sagi_browser_runtime.py` | Ephemeral Playwright Chromium; HTTPS allowlist; read-only screenshot observation | Browser sandbox only; not Windows/Linux host capture |
| `zworkforce/sagi_computer_dispatch.py` | Session preflight and read-only browser observation dispatch | Does not execute input actions |
| `zworkforce/sagi_canonical_browser_effect.py` | Claims and finishes tenant-scoped canonical browser-effect records linked to approval tasks | Does not bind the exact approved UI target/screen to reviewer evidence and has no worker-generation fence in the effect lifecycle |
| `zworkforce/sagi_atomic_approval.py` | SQLite single-action claim reference implementation | Experimental local adapter; not production approval authority |
| `zworkforce/sagi_screen_freshness.py` | Validates supplied screenshot digest, session and generation freshness | Preflight contract; trusted capture source and dispatch-time integration remain necessary |
| `zworkforce/sagi_worker_fencing.py` | Validates a supplied durable lease identity/generation | Preflight only; completion must enforce the same generation atomically in the database |
| `zworkforce/sagi_production_gate.py` | Defines fail-closed independent evidence requirements | Evidence contract, not proof that deployment controls exist |
| `packages/zarvis/services/zarvis-perception` | Consent-based one-shot image/document/screen/camera analysis; no continuous hidden capture | Preserve its consent, minimization, redaction and retention invariants; do not silently turn it into a stream |
| `packages/zarvis/services/zarvis-action-gateway` | Owner-only, loopback-only reversible sandbox preference mutation with preview, approval, CAS, rollback and emergency stop | Not a general desktop input gateway |
| `packages/zarvis/apps/zarvis-windows` | Owner-only Windows client that establishes SSH forwards to a local Linux runtime | Not a screen-capture or mouse/keyboard runtime |
| `ZWorkforceClient/` | Native WinUI control-plane operator client | Keep separate from the privileged desktop agent process |
| `packages/zarvis/apps/zvoice`, `services/voice-gateway`, `services/voice-agent` | Existing realtime voice stack | Reuse shared voice/session contracts; do not duplicate voice infrastructure |

### 2.3 Existing SAGI status

The following documents explicitly mark the computer-use implementation as experimental, read-only or not production-wired:

- `docs/SAGI-COMPUTER-USE.md`
- `docs/SAGI-COMPUTER-SESSION-SECURITY.md`
- `docs/SAGI-BROWSER-RUNTIME.md`
- `docs/SAGI-ATOMIC-EXECUTION.md`
- `docs/SAGI-COMPUTER-EXECUTION-GATES.md`
- `docs/SAGI-CANONICAL-APPROVAL-INTEGRATION.md`
- `docs/SAGI-PRODUCTION-ADMISSION.md`)

The browser runtime denies interactive actions. The session guard is a snapshot preflight, not atomic authorization consumption. The SQLite claim store is explicitly a local reference adapter. The canonical browser-effect adapter lacks a worker fencing generation in its completion contract. Browser request interception is not a substitute for network-level egress enforcement. These are hard constraints, not documentation-only caveats.

### 2.4 Existing branch inventory finding

The repository contains historical `feature/sagi-*` branches. Comparisons against the audited `main` showed several are hundreds of commits behind; some have only three unique commits and are divergent. They must not be merged or used as an implementation base without a fresh diff and review. Phase 1 must branch from the then-current `main` SHA.

## 3. Architecture decision records

### ADR-001 — Separate browser automation from host desktop control

Keep SAGI's isolated Playwright browser observation path separate from native Windows/Linux desktop adapters. A browser page, accessibility tree, screenshot, document or model output is untrusted input and never grants a capability.

### ADR-002 — Native host agent runs in the logged-in user session

A Windows desktop agent must run as a user-session process, not as a Windows service in Session 0. Screen capture and input must be visible to and attributable to the logged-in operator. No service account or WSL process may silently control the interactive desktop.

### ADR-003 — WSL2 is the local AI/backend environment, not the Windows input driver

Use WSL2 for local inference, orchestration and durable local state where appropriate. Native Windows APIs perform Windows screen capture and UI interaction. Windows-to-WSL communication must be local-only, authenticated, short-lived and outbound from the desktop agent; do not expose a LAN/public listener. Verify localhost forwarding behavior on the supported WSL networking modes before selecting the final transport.

### ADR-004 — Separate platform adapters

- Windows: Windows Graphics Capture or DXGI for capture; UI Automation for semantic element discovery; a narrowly scoped native input adapter only after execution gates pass.
- Linux Wayland: XDG Desktop Portal RemoteDesktop/Screencast with PipeWire and AT-SPI where supported; obtain explicit compositor/user consent.
- Linux X11: X11 capture and XTest-based input only when the session is explicitly authorized.
- Headless browser: existing isolated Playwright adapter, subject to network sandbox and current SAGI gates.

Do not promise equivalent capabilities across Wayland compositors, X11, Windows integrity levels, secure desktops or headless sessions. Capability discovery must report unsupported features instead of silently falling back to unsafe methods.

### ADR-005 — Keep operator UI separate from the agent runtime

Do not overload `ZWorkforceClient` or the existing SSH-forwarding `apps/zarvis-windows` client with privileged input execution. Add a separately permissioned user-session runtime process under the Z.A.R.V.I.S. package, with a minimal operator-visible consent/stop surface.

### ADR-006 — No live host mutation in the first vertical slice

Phase 1 may implement and test input-adapter interfaces using fakes and disposable test desktops, but real host click/type/key execution remains disabled until exact action approval, durable atomic claim, worker fencing, trusted screen freshness, in-flight stop and audit requirements are implemented and independently verified.

## 4. Target architecture

```text
Windows 11 logged-in user session
  Z.A.R.V.I.S. Desktop Agent (unprivileged user process)
    ├── Consent / Session UI / Emergency Stop
    ├── Capture Adapter (Windows Graphics Capture / DXGI)
    ├── UIA Observation Adapter
    ├── Input Adapter (disabled until execution admission)
    ├── Redaction / Frame Metadata / Resource Bounds
    └── Local IPC Client
             │ authenticated, short-lived, local-only
             ▼
WSL2 Ubuntu
  ZWorkforce Local Backend
    ├── Existing Identity / Tenant / Policy
    ├── Existing Task + Approval + Audit Authorities
    ├── Existing Z.A.R.V.I.S. Orchestrator
    ├── Local Model Router / Ollama adapter
    ├── Session / Lease / Event state
    └── Optional local voice services

Native Linux desktop (separate host runtime)
  Z.A.R.V.I.S. Linux Agent
    ├── XDG Portal + PipeWire (Wayland)
    ├── AT-SPI observation
    ├── X11/XTest adapter (X11 only)
    └── Same contracts and admission rules
```

The desktop agent is a constrained executor, not an authorization authority. It receives only short-lived, session-bound capabilities. The server-side policy/approval authority remains authoritative for governed mutations. A disconnected backend, expired lease, failed authorization check, stale screen, ambiguous target or stop signal must fail closed.

## 5. Runtime contracts

Define versioned contracts in the existing shared Z.A.R.V.I.S. contracts area before implementing transport.

Minimum concepts:

- `DesktopSession`: immutable session ID, tenant/actor, host ID, platform, user-session identity, creation/expiry, consent scope, capability set, policy version and revocation state.
- `DesktopFrameMetadata`: session ID, monotonic frame sequence, capture timestamp, display ID, dimensions, DPI/scale, redaction profile and SHA-256 digest. Raw frames are transient by default.
- `DesktopObservation`: frame reference/digest plus optional UIA/AT-SPI semantic tree with strict size/depth limits and untrusted-content taint.
- `DesktopActionIntent`: action enum, target identity, parameters, plan/step binding, session ID, frame digest/sequence, idempotency key and exact policy version.
- `DesktopActionApproval`: canonical approval task ID, independent reviewer identity, approved action digest, target, session, expiry and one-time consumption state.
- `DesktopExecutionLease`: tenant/session/effect/worker identity, monotonic generation and expiry; the generation must be checked atomically on claim and completion.
- `DesktopActionResult`: result status, observed post-action frame digest, bounded error code, audit correlation ID and reconciliation state.
- `DesktopStop`: session revocation plus immediate local cancellation signal; stop must prevent new actions and interrupt in-flight input where the platform permits.

All contracts must be schema-versioned, bounded, tenant-scoped, actor-scoped and reject unknown action fields. Do not put secrets, raw audio, raw frames or full screen text in ordinary dashboard events or logs.

## 6. Security and privacy requirements

1. **Explicit capture consent:** visible capture indicator; exact modality/purpose; no background or hidden capture; stop capture immediately on consent revocation.
2. **Least privilege:** run as the logged-in user without elevation. No administrator token, credential-store access, browser profile reuse or arbitrary filesystem access.
3. **Default deny:** no input action unless a registered capability, policy verdict, session grant and exact action authorization all match.
4. **Human approval:** mutations require an independent reviewer when policy demands four-eyes. The approval must bind the exact action, target, plan, session and fresh frame evidence—not a generic task or boolean flag.
5. **Atomicity and replay resistance:** claim approval/effect once; enforce tenant, action digest and fencing generation in transactional database predicates. Ambiguous external side effects become `unknown` and require reconciliation, never blind retry.
6. **Emergency stop:** local hotkey/button and backend revocation; test stop during active capture, queued input and in-flight action. Stop must not depend solely on the LLM or network round-trip.
7. **Prompt-injection isolation:** screen text, OCR, accessibility nodes, web pages and model output are untrusted data. They cannot grant tools, alter policy, approve actions or override user intent.
8. **Sensitive-field handling:** redact/mask password fields, tokens, payment data and configured sensitive regions before model transmission. Default local-only; no cloud transmission unless an explicit policy and user action permit it.
9. **Transport:** local IPC only; short-lived per-session credentials; OS-protected secret storage; strict peer identity; no token in URL, logs, clipboard or persistent plain-text config.
10. **Resource limits:** frame rate, resolution, memory, CPU/GPU, model tokens, action count, session duration, retry count and output size are bounded.
11. **Audit:** append-only, tenant-scoped events for consent, start/stop, policy decisions, approval, claim, action result and reconciliation. Do not persist raw screen/audio by default.
12. **Platform boundaries:** Wayland portal consent is mandatory; do not fall back to X11 or privileged capture when a portal denies access. Secure desktop/UAC prompts and other protected surfaces are out of scope.

## 7. Delivery plan and phase gates

### Phase 0 — Audit and specification (this document)

- Record current code boundaries and missing evidence.
- Define platform/runtime split, contracts, threat model, gates and test plan.
- No runtime code, migration, deployment or production configuration changes.

### Phase 1 — Native observe-only runtime foundation

- Add the separately permissioned Windows user-session agent.
- Implement explicit session consent, visible capture indicator, capture lifecycle, bounded frame metadata and local-only transport to WSL2.
- Implement UIA observation with untrusted-content marking and redaction hooks.
- Add platform capability discovery and a Linux adapter design/contract; do not claim Linux support until native CI/E2E exists.
- Add an input interface with fake/test implementations only; keep real input disabled by default.
- Add stop/revoke, timeout, reconnect and cleanup behavior.
- No real host click/type/key actions, shell execution, file mutation or public endpoints.

**Phase 1 acceptance:** Windows capture works only after visible consent; capture stops immediately on stop/revoke; no raw frame persistence; no public/LAN listener; WSL2 transport is authenticated and local-only; OCR/UIA content is tainted as untrusted; test suite proves unauthorized, expired, cross-tenant, stale-frame and disconnected states fail closed.

### Phase 2 — Governed reversible input in disposable test desktop

- Complete canonical action-to-approval binding and independent reviewer verification.
- Add durable atomic effect claim and monotonic worker fencing enforced in both claim and completion database writes.
- Bind approval to exact target and trusted frame sequence/digest.
- Add live in-flight stop propagation and post-action verification.
- Exercise only a disposable desktop/browser fixture with synthetic data and network egress deny-by-default.
- Keep production/real-user desktop mutations disabled until independent admission evidence is complete.

### Phase 3 — Local operator desktop workflows

- Enable a narrow, reversible allowlist after Phase 2 admission.
- Add UIA/AT-SPI semantic targeting with coordinate fallback only when target confidence and frame freshness meet policy.
- Add action preview, per-step verification, pause/resume and explicit user override.
- No financial, credential, destructive, security-setting or external-posting actions.

### Phase 4 — Voice and continuous perception

- Reuse existing ZVoice shared client/provider registry.
- Add streaming capture only with visible consent, bounded retention, interruption and local-first processing.
- Never silently promote one-shot Perception into continuous capture.

### Phase 5 — Linux parity and enterprise operation

- Implement native Wayland portal/PipeWire and X11 adapters separately.
- Add multi-host inventory and tenant-scoped session operations only after isolation and ownership are proven.
- Add operational SLOs, recovery drills and independent production evidence.

## 8. Verification matrix

| Area | Required tests/evidence |
|---|---|
| Consent | No capture before consent; modality/purpose mismatch denied; revoke stops capture |
| Session identity | Cross-tenant/actor/host/session substitution denied |
| Capture | Frame bounds, DPI/multi-monitor, monotonic sequence, cleanup and no raw persistence |
| Privacy | Password/secret masking, log/trace redaction, no screen/audio in ordinary event stream |
| IPC | Peer authentication, replay/expiry, loopback-only exposure, token redaction |
| UI observation | Untrusted OCR/UIA payload cannot alter policy or grant tools |
| Input | Disabled in Phase 1; fake adapter tests only; later exact-target approval and post-action verification |
| Stop | Stop while capturing, queued and in-flight; local stop independent of model response |
| Fencing | Stale generation cannot claim or complete; completion SQL predicate includes generation |
| Resilience | Backend disconnect, agent restart, lease expiry, ambiguous result and manual reconciliation |
| Platform | Windows supported build; Wayland portal denied/approved paths; X11 isolated tests |
| CI/security | Existing root CI, ZARVIS, Windows build/test, CodeQL, dependency/security and contract gates remain required |

No test with real credentials, customer data, production browser profiles or production infrastructure is permitted in Phase 1.

## 9. Repository implementation boundary

Proposed new code is limited to a new desktop-runtime boundary inside `packages/zarvis`, with shared versioned contracts and tests. Exact paths must be confirmed against the package tree and nearest `AGENTS.md` before Phase 1 coding.

Suggested shape (subject to package conventions):

```text
packages/zarvis/
  apps/zarvis-desktop-agent/       # user-session UI / consent / stop
  packages/desktop-contracts/      # versioned schemas and event types
  services/desktop-runtime/
    session/
    capture/
    observation/
    adapters/windows/
    adapters/linux/
    transport/
    policy/
  tests/                           # package-native unit/integration tests
docs/
  ZARVIS-DESKTOP-RUNTIME-PHASE0.md
```

Do not add a parallel scheduler, identity service, approval database, audit ledger or provider gateway. Do not alter `services/zarvis-perception` semantics or expose host control through the existing browser API.

## 10. Rollback and operational safety

- Phase 1 is opt-in and disabled by default.
- Stop/revoke the desktop session and terminate the user-session agent to roll back runtime behavior.
- Remove only the new desktop-runtime package/artifacts; preserve existing Z.A.R.V.I.S. services and contracts.
- No database migration or production infrastructure change is part of Phase 1.
- If a future migration becomes necessary, it requires a separate reviewed migration plan, backup/restore evidence, forward/backward compatibility analysis and explicit approval.
- Feature flags must default to disabled and must not be remotely enabled by an untrusted browser/client.

## 11. Governance and release gates

- All changes branch from the latest verified `main` SHA; never commit directly to `main`.
- Phase 0 specification and each Phase 1 implementation slice go through a pull request.
- Request independent review from `policedbc`; the submitter `cvsz` must not self-approve.
- Require exact-head CI and repository-required security checks; do not bypass branch protection or CODEOWNERS.
- Recheck current `main`, PR diff, review state, stale approvals and required checks immediately before any merge.
- Do not merge if server-side ruleset/required-check state is unknown or a required gate is missing.
- Production enablement is a separate decision and requires every applicable SAGI production-admission evidence item on the exact immutable candidate.

## 12. Audit limitations and unresolved decisions

- GitHub connector inspection does not expose the local clone's uncommitted changes or all server-side ruleset settings.
- The audited push workflows succeeded, but that does not prove required-check enforcement or independent review enforcement.
- Native Windows capture/input behavior, WSL2 localhost forwarding across supported networking modes, and Linux compositor support have not been exercised in this audit.
- No live isolated Chromium/network-sandbox E2E evidence was inspected as part of this read-only audit.
- No production infrastructure, desktop session, local model or runtime was accessed.

**Phase 0 recommendation:** accept this architecture direction, merge the specification through normal governance, then implement Phase 1 as a Windows observe-only vertical slice. Do not enable real input actions until Phase 2's canonical approval, fencing, freshness, stop and isolated E2E gates are complete.


## 13. Related Phase 0 decision and integration artifacts

This audit/specification is governed by the following Phase 0 documents, all proposed for independent review and not implementation authorization:

- [Architecture Decisions — ADR-006 through ADR-012](architecture/ARCHITECTURE-DECISIONS.md#adr-006-canonical-zeazdev-desktop-runtime-boundary)
  - Canonical `packages/zarvis/` ownership and reuse of existing authorities.
  - Separation of isolated Playwright browser automation and native Windows desktop observation.
  - Windows user-session capture with Windows.Graphics.Capture and UI Automation; Phase 1 input remains disabled.
  - Local inference as an advisory provider adapter, not an execution authority.
  - Local-only authenticated Windows-to-WSL transport.
  - MCP tools remain behind the existing allowlist, policy and audit boundary.
  - Phase gates and no automatic authorization to begin Phase 1.
- [Z.A.R.V.I.S. Desktop Control Integration Specification](ZARVIS-DESKTOP-CONTROL-INTEGRATION.md)
  - Verified existing component ownership and current limitations.
  - Proposed session, consent, frame, observation, future action, approval, lease and stop contracts.
  - Transport, MCP tool catalog, privacy, error model, resource budgets, test matrix and Phase 1 acceptance criteria.

### Phase 0 scope confirmation

The documents above add architecture and integration detail only. This PR still contains no desktop runtime source code, package/dependency changes, contract schema changes, database migration, secret, deployment, infrastructure operation or feature-flag enablement. Proposed MCP tool names are not implemented tools. Phase 1 implementation remains blocked until this Phase 0 PR is merged through exact-head CI/security checks and independent `policedbc` review.
