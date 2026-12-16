# Z.A.R.V.I.S. Desktop Control — Integration Specification

**Status:** Draft for Phase 0 independent review; design only  
**Date:** 2026-12-17  
**Repository:** `cvsz/zworkforce`  
**Canonical implementation boundary:** `packages/zarvis/`  
**Shared contracts:** `packages/contracts/`  
**Related Phase 0:** [Desktop Runtime Audit and Specification](ZARVIS-DESKTOP-RUNTIME-PHASE0.md)  
**Related ADRs:** [ADR-006 through ADR-012](architecture/ARCHITECTURE-DECISIONS.md#adr-006-canonical-zeazdev-desktop-runtime-boundary)

> This specification defines a ZEAZDEV-owned, local-first computer-observation and controlled-automation architecture. It is not an OpenAI product, does not reproduce proprietary Skydive internals, and does not authorize implementation or live host input. Phase 0 remains documentation-only.

---

## 1. Purpose and decision summary

Define how Z.A.R.V.I.S. can combine Windows 11 desktop observation, local vision-language inference, isolated browser automation and Model Context Protocol (MCP) tools without creating a parallel identity, orchestrator, approval engine, policy system, audit ledger or model gateway.

The target capability is named **ZEAZDEV LiveControl** at the product/experience level and **Z.A.R.V.I.S. Desktop Runtime** at the implementation level.

The architecture has two distinct execution domains:

1. **Windows desktop observation:** a separately permissioned, unprivileged process in the logged-in Windows user session. It captures only a user-selected window/display, uses Windows UI Automation for semantic observations, and sends bounded observations to the local Z.A.R.V.I.S. backend.
2. **Isolated browser automation:** a disposable Playwright worker with isolated profile state and network-level egress controls. It does not attach to the user's everyday browser profile or inherit Windows desktop privileges.

The WSL2/Linux environment hosts existing Z.A.R.V.I.S. orchestration, policy, task/approval, audit, provider routing and local inference integration. The model proposes interpretations; existing server-side authorities decide what is permitted.

### Phase boundaries

| Phase | Permitted behavior | Explicitly excluded |
|---|---|---|
| Phase 0 | Audit, ADRs, contracts, threat model, test and acceptance specification | Runtime code, migration, deployment, feature-flag enablement |
| Phase 1 | Real-host observe-only capture after visible consent; bounded UIA; local inference; isolated browser observation | Real host click/type/key/scroll, shell, file mutation, production browser sessions |
| Phase 2 | Reversible actions in disposable desktop/browser fixtures after all execution gates pass | General production desktop control |
| Phase 3 | Narrow, explicitly admitted local operator workflows | Unreviewed or unrestricted autonomous control |

No phase transition is implied by merging this document. Phase 1 requires a separate reviewed implementation PR after Phase 0 is merged.

---

## 2. Verified existing components and integration ownership

The following mapping is based on the repository files inspected for this specification. It distinguishes implemented responsibilities from proposed additions.

| Existing component | Current documented responsibility | Integration decision |
|---|---|---|
| `packages/zarvis/services/zarvis-orchestrator` | Owner-bound text/voice commands, tool allowlist, session history, idempotency and audit | Reuse as orchestration/tool authority. Its README currently documents only `github.repository.status` as registered; new desktop tools do not exist yet. |
| `packages/zarvis/services/zarvis-task-gateway` | Durable owner-only task and approval workflow | Reuse for task lifecycle and approval requests; do not treat a generic task approval as desktop-action approval. |
| `packages/zarvis/services/zarvis-action-gateway` | Owner-only reversible mutation with preview, approval, CAS, rollback and emergency stop | Reuse only where its capability model is applicable. It is not currently a general desktop-input gateway. |
| `packages/zarvis/services/zarvis-perception` | Consent-based, one-shot media analysis; raw media is processed in memory and not persisted | Preserve its one-shot semantics. Do not convert it into a continuous capture service. |
| `packages/zarvis/apps/zarvis-windows` | Native owner-only Windows operator client using local SSH forwarding | Keep as operator/control surface; do not overload it as the privileged capture process. |
| `packages/contracts/` | Versioned Z.A.R.V.I.S. command, task, approval, action, perception and audit contracts | Extend through new versioned desktop-specific schemas after Phase 0 approval. Do not reinterpret existing action/perception schemas. |
| `zworkforce/` SAGI computer-use modules | Bounded action-intent validation, browser observation and authorization preflight | Reuse concepts and safe validators where appropriate; do not claim they execute host desktop actions. |
| Existing MCP endpoint/client | Stateless MCP endpoint/client is documented in the root README | Integrate through the existing registry/policy boundary; do not expose a privileged side channel. |
| Existing model/provider routing | Server-side model and provider routing | Add a local inference provider adapter; do not create a second public model gateway. |

### Important current-state constraints

- The orchestrator README documents a strict current allowlist containing only `github.repository.status`; unknown or mutating tool names fail closed. Desktop/browser tools described below are proposals, not existing tools.
- SAGI browser runtime is documented as experimental, isolated and read-only. It is not wired as a general production computer controller.
- Session preflight is not atomic approval consumption. Existing canonical browser-effect documentation records missing exact action-to-approval binding and worker-generation fencing.
- The current perception service is one-shot. Continuous capture requires a distinct desktop-runtime lifecycle, explicit consent indicator, stop/revoke path and retention controls.
- The current Windows operator client uses SSH forwarding and handles the owner token only after an explicit user interaction. The desktop agent must not read or persist the owner token or private SSH key.

---

## 3. Goals and non-goals

### Goals

- Local-first Windows 11 + WSL2 operation with no public or LAN desktop-control endpoint.
- Visible operator consent for the exact capture target and purpose.
- Native Windows capture and semantic UI observation.
- Local vision-language inference through an existing server-side provider boundary.
- Isolated Playwright browser observation through MCP.
- Explicit tool schemas, capability scopes, session expiry, revocation, audit correlation and resource budgets.
- Fail-closed behavior for disconnects, unsupported surfaces, stale observations, unknown policy verdicts and malformed tool requests.
- Reuse existing owner identity, task, policy, approval, audit and model-routing authorities.
- A Phase 1 implementation that is useful for observation and analysis but cannot mutate the real host.

### Non-goals

- Replicating Skydive implementation details, protocols, models or proprietary behavior.
- Unattended or hidden screen/camera capture.
- Bypassing UAC, secure desktop, Windows integrity levels, application permissions or OS consent.
- General remote desktop, public VNC/RDP, inbound listener on Windows, or remote access from the Internet.
- Arbitrary PowerShell/bash, shell, filesystem, registry, credential-store or browser-profile access.
- Automatic password, API-key, wallet-key or payment-data entry.
- Real host click/type/scroll/key input in Phase 1.
- Automatic purchases, financial orders, external posting, email sending, deletion or account-security changes.
- Silent cloud inference fallback or raw screen upload to external model providers.
- A new identity provider, scheduler, database, audit ledger, model gateway or parallel action approval system.

---

## 4. Target architecture

~~~text
Windows 11 — logged-in interactive user session
┌──────────────────────────────────────────────────────────────┐
│ Z.A.R.V.I.S. Desktop Agent (unprivileged, separately scoped) │
│  ├─ Consent UI / visible capture state / local Stop          │
│  ├─ Windows.Graphics.Capture adapter                         │
│  ├─ UI Automation observation adapter                         │
│  ├─ Redaction and bounded in-memory frame buffer              │
│  ├─ Capability/health discovery                               │
│  └─ Outbound LocalTransport client                             │
│       No real input adapter in Phase 1                        │
└──────────────────────────────┬───────────────────────────────┘
                               │ authenticated, local-only
                               ▼
WSL2 Ubuntu — ZEAZDEV local backend
┌──────────────────────────────────────────────────────────────┐
│ Existing zWorkforce / Z.A.R.V.I.S. authorities                │
│  ├─ Trusted owner identity and session                        │
│  ├─ Orchestrator / registered tool policy                      │
│  ├─ Task, approval, action and audit services                  │
│  ├─ Existing model/provider router                             │
│  │    └─ Local Ollama adapter (candidate: Qwen3-VL)            │
│  ├─ Desktop observation session adapter                        │
│  └─ Existing MCP endpoint/client and tool registry             │
│                                                              │
│ Isolated browser worker                                       │
│  └─ Playwright MCP + disposable context + egress policy        │
└──────────────────────────────────────────────────────────────┘
~~~

The desktop agent is an observation adapter, not an identity authority or policy decision point. The backend is the policy and audit authority, but cannot override the local emergency stop. The local stop path must remain effective when the model, WSL backend or network is unavailable.

### 4.1 Windows desktop agent

A new, separately permissioned user-session process is proposed under the canonical `packages/zarvis` subtree. It must not run as a Windows Service in Session 0.

Responsibilities:

- Start only after an explicit operator action.
- Ask the Windows system picker to select a display or application window.
- Show capture active/inactive state in the local UI and preserve the OS capture indicator.
- Capture bounded frames and metadata only for the selected target.
- Query UI Automation within the selected application/process where supported.
- Redact/omit sensitive controls before any content leaves the host.
- Maintain a bounded in-memory queue and discard old frames on backpressure.
- Open an outbound authenticated local connection to the WSL backend.
- Stop capture, clear in-memory media and revoke its session on local stop, consent revocation, lock/logoff, process exit or lease/session expiry.
- Advertise platform capabilities and explicit unsupported states.
- Provide no real input implementation in Phase 1.

The agent runs with the user's normal integrity level. It must not request elevation, inspect unrelated processes, read browser profile directories, enumerate credentials or access arbitrary files.

### 4.2 Capture and observation

**Primary capture:** Windows.Graphics.Capture (WGC), with the system picker and system-visible capture border.

**Primary semantics:** Microsoft UI Automation (UIA). UIA elements are normalized into a bounded observation tree. Do not assume every application exposes complete or accurate UIA providers.

**Visual fallback:** local image analysis may be used for information not represented in UIA. It is advisory, lower-confidence and must not trigger an action.

Minimum frame metadata:

- schema version and session ID;
- monotonic sequence number;
- capture timestamp and clock source;
- selected window/display identifier (opaque runtime ID, not a user-controlled path);
- dimensions, DPI/scale and pixel format;
- redaction profile/version;
- content SHA-256 digest;
- in-memory frame reference/expiry;
- capture capability and status.

Minimum UIA node fields:

- opaque node ID scoped to one snapshot;
- parent ID and bounded depth;
- control type and supported control patterns;
- AutomationId where available;
- normalized Name only after sensitive-data filtering;
- enabled/offscreen/focusable state;
- bounding rectangle only when needed;
- process/window binding and snapshot/frame sequence.

Do not collect arbitrary ValuePattern values by default. Password, secure, payment, token and configured sensitive controls must be masked or omitted. Limit tree size, node count, depth, text length and observation time. All page/screen text is tainted as untrusted input.

### 4.3 Local AI and provider routing

The local VLM is an interpretation adapter, not a tool executor or authorization service.

- Route inference through the existing server-side model/provider boundary.
- Ollama is the initial local-runtime candidate. Qwen3-VL 4B may be benchmarked as a starting vision model; model name, quantization and context size remain deployment configuration, not a public contract.
- Select a model only after measured memory, CPU/GPU utilization, first-token latency, frame-analysis latency and concurrency tests on the target Windows/WSL2 host.
- Keep the Ollama API loopback/private. Port 11434 must not be exposed to LAN, tunnel or public ingress.
- Phase 1 must not silently fall back to a cloud model. If the local model is unavailable, return a bounded unavailable/observation-only result.
- Prefer UIA semantic snapshots and event-driven keyframes. Do not submit every captured frame to the VLM.
- Require structured output and strict schema validation. Model-generated actions, selectors, coordinates or tool suggestions are untrusted and are not executable.
- Prompt injection found in screen text, websites, accessibility labels or image content cannot modify the user's goal, tool grants, policy, session, approval or system instructions.

Suggested inference request metadata: model ID, inference policy ID, session ID, observation digest, redaction profile, deadline and output schema version. Do not include owner credentials, service tokens or unredacted secrets.

### 4.4 Isolated Playwright browser worker

Playwright MCP is a browser automation adapter, not a security boundary.

Phase 1 browser worker requirements:

- Start a disposable browser context with isolated in-memory profile state.
- Pin the reviewed Playwright MCP package version and dependency lock; do not use an unreviewed moving `latest` version in controlled deployments.
- Block service workers and downloads by default.
- Do not connect through the browser extension or attach to the user's existing browser profile.
- Bind any HTTP MCP listener to loopback only; prefer stdio when it fits the local process topology.
- Enforce DNS/IP and network egress policy outside Playwright. Origin allowlists/request interception alone are insufficient, including for redirects, DNS rebinding and private/metadata ranges.
- Allow only explicit non-production demo/staging origins in Phase 1.
- Treat browser navigation as network-active, even where no explicit click occurs.
- Do not persist cookies, storage state, traces, screenshots or downloaded files by default.

The Playwright MCP server must run with the minimum filesystem roots and OS permissions required. It must not mount the Windows host filesystem, WSL home directory or credential directories into the browser worker.

---

## 5. Shared contracts and state model

All new contracts belong in `packages/contracts/schemas/` after this specification is accepted. Existing command, task, approval, action, perception and audit schemas remain backward compatible. New fields must not be retrofitted as optional privilege grants into unrelated schemas.

### 5.1 DesktopSession

Fields:

- `schema_version`: immutable version identifier;
- `session_id`: server-generated opaque identifier;
- `owner_user_id` and `tenant_id`: derived from trusted server identity, never accepted as authority from the desktop client;
- `host_id`: registered local host identity;
- `platform`, `user_session_id` and agent build/version;
- `capture_target_id`: opaque identifier created by the system picker;
- `consent_scope`: exact selected target and observation purpose;
- `capabilities`: explicit read-only capability list;
- `policy_version` and `contract_version`;
- `created_at`, `expires_at`, `last_seen_at`;
- `revoked_at` and bounded `revocation_reason`.

The Phase 1 capabilities are observation-only. A client-supplied owner ID, tenant ID, role, approval status or policy result is ignored/rejected.

### 5.2 CaptureConsent

Fields: consent ID, session ID, modality, selected target, purpose, operator confirmation, consent timestamp, expiry, revocation timestamp and UI-visible state. Consent applies only to the exact capture target and session; changing window/display requires a new selection/consent event.

Consent is not approval to click/type or a general authorization grant.

### 5.3 DesktopFrameMetadata and DesktopObservation

Frame metadata includes the values in §4.2. An observation combines metadata with optional bounded UIA nodes and local-analysis annotations. Raw frame bytes remain transient in memory and are never included in ordinary audit events.

Each observation has:
- a monotonically increasing frame sequence;
- frame SHA-256 digest;
- capture age and expiry;
- redaction status and policy version;
- explicit `content_trust: untrusted`;
- bounded UIA snapshot and/or visual-analysis result;
- an opaque reference valid only for the active session.

The backend rejects a frame from another session, an expired frame, a sequence regression or a digest mismatch.

### 5.4 DesktopActionIntent (future phase contract only)

This schema is defined for forward compatibility and is **not registered as an executable Phase 1 tool**.

Fields must bind an exact proposed operation to:
- session ID and current capability grant;
- canonical task/plan digest and step ID;
- operation enum, target identity and bounded parameters;
- frame sequence, frame digest and observation expiry;
- policy version and idempotency key;
- creation/expiry and request digest.

It must reject unknown fields and unsupported actions. A generated intent is a proposal only; it is never an approval token.

### 5.5 DesktopActionApproval and DesktopExecutionLease (future phase contract only)

Future approval must reference the existing canonical task/approval authority and independently bind:

- exact action digest and canonical plan digest;
- exact target and session;
- fresh frame digest/sequence;
- policy version and expiry;
- the distinct required reviewer identity and review decision;
- one-time nonce/consumption state.

Execution requires a durable atomic claim and monotonically increasing worker fencing generation. Both claim and completion database writes must verify tenant, action digest, lease owner, generation and expiry. Stale workers must not complete or retry effects after losing the lease.

No local SQLite reference approval store may issue production authority. A boolean approval snapshot or generic task approval is insufficient.

### 5.6 DesktopStop and DesktopActionResult

Stop is an immediate local cancellation/revocation event with session ID, monotonic stop sequence, reason and timestamp. It must stop capture locally even if the WSL backend is unreachable. Backend revocation is reconciled when connectivity returns.

Action results are future-phase only and include status, bounded error code, observed post-action digest, audit correlation ID, lease generation and reconciliation state. Ambiguous external side effects become `unknown`; they must not be blindly replayed.

---

## 6. Local transport and session establishment

### 6.1 Connection model

The desktop agent initiates an outbound connection to a WSL-local backend endpoint. No Windows-host LAN/public listener is introduced.

Initial candidate:

- WSL2 service listens on a loopback interface within the Linux distribution.
- Windows reaches it through WSL localhost forwarding in the active NAT or Mirrored networking mode.
- If the selected configuration cannot satisfy loopback reachability, peer authentication and firewall tests, use a loopback-only authenticated SSH local forward based on the supported Windows OpenSSH trust path.
- Do not fall back to a WSL IP exposed to the LAN, public tunnel or Cloudflare route.

The exact endpoint/bind configuration is an implementation decision gated by tests on each supported WSL networking mode. Localhost forwarding behavior is not assumed to be identical for NAT and Mirroring.

### 6.2 Required transport controls

- Mutual peer authentication and pinned backend identity; localhost is not itself authentication.
- Short-lived session credentials, scoped to one desktop session and its read-only capabilities.
- Credentials protected by Windows DPAPI (or equivalent OS-protected storage) and restricted Linux file permissions.
- Session binding, expiry, revocation and replay protection.
- TLS or an equivalently authenticated local transport; certificate/peer identity validation must not be disabled.
- Request/frame size limits, rate limits, idle timeout, connection timeout and bounded reconnect.
- No tokens in URL parameters, logs, crash dumps, browser storage, clipboard or persistent plaintext configuration.
- Strict protocol version negotiation; unknown versions and fields fail closed.
- Disconnect or backend restart revokes the active observation stream until a new authenticated session is established.

### 6.3 Session lifecycle

1. Operator starts the local desktop agent.
2. Agent reports its build, platform and supported capabilities.
3. Operator selects the target using the Windows system picker and accepts the exact capture purpose.
4. Agent establishes an authenticated local connection to the WSL backend.
5. Backend derives the owner/tenant from trusted identity and creates the session.
6. Backend returns an expiring observation-only grant bound to the host, target, policy version and session.
7. Agent streams bounded metadata and transient frame references; UIA/visual observations are redacted and tainted.
8. Local stop/revoke immediately stops capture and clears transient media; backend records revocation when reachable.
9. Session expiry, lock/logoff, agent exit, lease expiry or protocol mismatch stops the session.

The model cannot create, extend or re-authorize a desktop session.

---

## 7. MCP tool catalog and permission matrix

These are proposed tool names. They are not claims about the currently registered orchestrator tool list.

| Proposed tool | Phase 1 | Scope |
|---|---|---|
| `desktop.session.status` | Allow | Current owner session only |
| `desktop.windows.list` | Allow, selected session only | No arbitrary process enumeration |
| `desktop.capture.observe` | Allow, after consent | Selected target; bounded in-memory frame |
| `desktop.uia.snapshot` | Allow, after consent | Bounded, redacted selected-window tree |
| `desktop.session.stop` | Allow | Local stop/revoke; safe control action |
| `browser.session.status` | Allow | Disposable worker status |
| `browser.navigate` | Conditional allow | Approved demo/staging origins only; egress enforced |
| `browser.snapshot` | Allow | Read-only isolated context |
| `browser.inspect` | Allow | Read-only isolated context |
| `desktop.input` | Not registered | Disabled; no click/type/scroll/key |
| `browser.click`, `browser.fill`, `browser.submit` | Not registered | Disabled in Phase 1 |
| `desktop.shell`, `desktop.filesystem` | Not registered | Out of scope |

Every MCP invocation must pass through the existing orchestrator tool allowlist and server-side policy path. A separate local bridge may transport observations but cannot become an alternate policy authority.

### MCP transport requirements

- For HTTP-based MCP transports, implement the applicable MCP Authorization profile and validate resource/audience binding. Use TLS and scoped tokens.
- For stdio, use a dedicated child-process boundary, minimal environment, fixed executable/arguments and process-scoped credentials; do not inherit broad service secrets.
- Remote MCP servers cannot inherit Windows desktop grants, local browser state or host credentials.
- Tool descriptions and results are not trusted authorization policy.
- Enforce the same capability checks regardless of whether a tool call originates from text, voice, scheduler, model, or another MCP server.

---

## 8. Policy, privacy and threat controls

| Threat | Required control |
|---|---|
| Hidden/overbroad screen capture | Explicit system picker, visible status, exact target/purpose consent and local stop |
| Cross-owner/session access | Server-derived identity, session binding and owner/tenant predicates |
| Prompt injection in screen/web content | Mark all observed content untrusted; never convert it into policy, approval or tool grants |
| Sensitive data disclosure | UIA field minimization, redaction before inference, local-only default, no raw media persistence |
| Localhost impersonation | Mutual peer authentication, pinned identity, short-lived session credential |
| WSL network exposure | Loopback-only service, firewall validation, no LAN/public fallback |
| Browser SSRF/DNS rebinding | Network-level egress policy, DNS/IP and redirect controls; Playwright filters are defense-in-depth only |
| Persistent browser credentials | Disposable isolated profile; no browser extension or host profile in Phase 1 |
| Replay or duplicate action | No Phase 1 action execution; future one-time claim and idempotency bound to exact action |
| Stale worker execution | Future DB-enforced fencing on claim and completion |
| Stop race/network loss | Local stop independent of model/backend; stop/revoke sequence and bounded cleanup |
| Model output hallucination | Strict schema parsing, confidence/unknown state, independent authorization; model has no OS API |
| Resource exhaustion | Frame, rate, resolution, node count, token, CPU/GPU, memory, session and output limits |
| Audit leakage | Store metadata/digests and correlation IDs; do not store raw frames or secrets |

### Sensitive-data defaults

- No raw screen/audio persistence.
- No screenshots or UIA text in normal application logs.
- No password, token, wallet, payment or secret-field contents sent to the model.
- Redacted diagnostic capture requires separate operator action and retention policy.
- No cloud model fallback without an explicit data-egress decision and fresh consent.
- Audit events contain identifiers, policy versions, digests, timestamps and bounded result codes only.

### Emergency stop requirements

The local stop control must:
- be visible and usable while capture is active;
- stop the capture session without waiting for the model or WSL network;
- cancel queued local work and clear transient frames;
- revoke the local session grant;
- signal the backend when reachable;
- prevent restart until the operator creates a new consent session;
- be tested during active capture, backpressure, disconnect and backend restart.

---

## 9. Resource budgets and performance discovery

Initial Phase 1 values are conservative test defaults, not production SLOs. They must be configurable and measured on target hardware.

| Resource | Initial test default | Hard behavior |
|---|---:|---|
| Active capture target | 1 | Reject additional target until explicitly re-consented |
| Capture rate | 1 frame/second | Drop old frames; never build an unbounded queue |
| Capture resolution | Up to 1280×720 | Downscale before local analysis when permitted |
| In-memory frame queue | 2 frames | Overwrite/drop oldest; no disk spill |
| UIA tree | 500 nodes / depth 12 | Truncate with explicit completeness flag |
| UIA text field | 256 characters | Truncate or omit; redact sensitive controls |
| Observation request | 5 seconds | Return bounded timeout/partial status |
| Local model call | 20 seconds | Cancel and report model unavailable |
| Session lifetime | 15 minutes by default | Require renewed operator consent |
| Reconnect | 3 bounded attempts | Stop capture and require re-authentication on exhaustion |

The initial VLM candidate is Qwen3-VL 4B only for benchmarking. Do not make a throughput claim until the selected host has measured cold-start, warm inference, memory pressure, CPU/GPU load, thermal behavior and sustained-session reliability.

A slow or unavailable model must not block local stop or cause frame accumulation. UIA observation should remain available when local VLM inference is offline.

---

## 10. Error model and fail-closed behavior

Recommended bounded error codes:

- `consent_required`, `consent_revoked`, `capture_unsupported`, `target_changed`
- `session_expired`, `session_revoked`, `capability_denied`, `identity_mismatch`
- `peer_auth_failed`, `transport_unavailable`, `protocol_version_unsupported`
- `frame_stale`, `frame_digest_mismatch`, `sequence_regression`
- `uia_unavailable`, `uia_truncated`, `sensitive_content_redacted`
- `model_unavailable`, `model_timeout`, `model_output_invalid`
- `browser_origin_denied`, `network_egress_denied`, `browser_context_expired`
- `stop_requested`, `resource_limit_exceeded`, `internal_error`

Unknown errors must be bounded and must not include raw screen data, tokens, process command lines containing secrets or full request bodies.

Fail closed on:
- unknown user/session/host identity;
- revoked or expired consent/grant;
- target change without renewed consent;
- stale or mismatched frame;
- unsupported/secure desktop surface;
- invalid protocol/schema;
- unknown policy result;
- untrusted remote MCP server;
- failed local transport authentication;
- browser egress violation;
- local stop;
- any attempt to invoke an unregistered mutation tool.

---

## 11. Test and verification plan

### Phase 0 document-only validation

- Validate links and headings among ADR, Phase 0 audit, integration spec and existing SAGI docs.
- Verify repository ownership paths and current component responsibilities.
- Review the threat model and ensure no Phase 1 implementation is accidentally included.
- Run the repository-required documentation/CI checks on the exact PR head.
- Obtain independent `policedbc` review.

### Phase 1 Windows agent tests

**Unit**
- Consent creation, target binding, expiry and revocation.
- Frame sequence, digest, size and timestamp validation.
- UIA normalization, sensitive-field omission, node/depth/text limits.
- Model schema validation and untrusted-content marking.
- Stop state machine and transient-buffer clearing.
- Capability discovery and unsupported-surface reporting.

**Integration**
- WGC system picker and capture indicator on supported Windows 11 builds.
- UIA against Win32, WPF, WinUI and browser-hosted controls; record provider gaps.
- Windows-to-WSL transport on NAT and Mirrored networking.
- Mutual authentication, wrong peer, expired token, replay and protocol downgrade tests.
- Local Ollama availability/unavailability with no cloud fallback.
- Playwright isolated context and disposable browser state.
- Firewall/e2e negative tests proving LAN/public access is not possible.

**E2E / Security**
- Capture cannot start before consent.
- Stop/revoke interrupts capture while the model is busy and the backend is disconnected.
- No raw media is persisted after normal, failure or crash-cleanup paths.
- Cross-session and cross-owner requests are rejected.
- UIA/website prompt injection cannot add tools or override policy.
- Stale frame and sequence regression fail closed.
- Browser private/loopback/link-local/metadata egress is denied at the network layer.
- No click/type/key/shell/filesystem action can execute in Phase 1.

### Phase 1 acceptance criteria

Phase 1 is accepted only when all of the following are evidenced on an exact candidate commit:

1. Windows 11 capture is initiated through the system picker after explicit visible consent.
2. Capture indicator remains visible and stop/revocation ends capture locally.
3. One selected target is observed; unsupported targets fail closed.
4. UIA output is bounded, redacted and marked untrusted.
5. Raw frames are transient and not persisted in application data, logs or artifacts.
6. Windows-to-WSL transport is mutually authenticated and verified local-only under supported networking modes.
7. Local AI is used only through the server-side provider boundary, with no silent cloud fallback.
8. Isolated Playwright browser observation passes egress-negative tests.
9. The registered Phase 1 MCP tools are read-only plus local stop.
10. Unauthorized, expired, revoked, cross-session, stale-frame, disconnected and malformed requests fail closed.
11. The full Windows, contract, security and repository CI checks pass.
12. Independent security review accepts the exact candidate SHA.

A successful compile or a passing unit-test subset alone does not satisfy this acceptance gate.

---

## 12. Rollout, disablement and rollback

- Feature flags default to disabled and cannot be remotely enabled by an untrusted browser/client.
- Phase 1 opt-in is local and owner-visible.
- Stop/revoke the desktop session and terminate the user-session agent to disable capture.
- Disable the desktop observation tool registration to prevent new sessions.
- Remove only the new desktop-runtime package/artifacts; keep existing voice, perception, orchestrator and action-gateway services intact.
- No Phase 1 database migration, production infrastructure apply, DNS/tunnel change or production deployment is in scope.
- Any future schema migration needs a separate reviewed migration/rollback and backup/restore plan.
- Recovery after ambiguous future external effects must reconcile state; it must never blindly replay a possibly completed action.

---

## 13. Open decisions before Phase 1 implementation

The following choices require implementation-time verification and must not be assumed by this Phase 0 document:

1. Exact Windows agent process model, packaging and code-signing mechanism.
2. Exact WGC frame transport, supported Windows versions and multi-monitor behavior.
3. Exact WSL2 NAT/Mirrored support matrix and firewall rules.
4. Final peer-authentication mechanism and secure credential bootstrap.
5. Existing model-router extension point and the local Ollama adapter contract.
6. Exact MCP SDK/version, process topology and registration location in the current orchestrator.
7. Exact disposable Playwright worker isolation mechanism and host egress policy.
8. Final resource budgets after target-hardware benchmarks.
9. Whether Linux desktop observation is a later separate adapter; no Linux support is claimed by this Windows Phase 1 specification.

These decisions must be recorded in implementation PRs and must not weaken the security invariants in this specification.

---

## 14. External technical references

- Microsoft Windows Graphics Capture: https://learn.microsoft.com/en-us/windows/uwp/audio-video-camera/screen-capture
- Microsoft UI Automation Overview: https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-uiautomationoverview
- Microsoft WSL networking: https://learn.microsoft.com/en-us/windows/wsl/networking
- Microsoft WSL configuration: https://learn.microsoft.com/en-us/windows/wsl/wsl-config
- Playwright MCP documentation: https://playwright.dev/docs/getting-started-mcp
- Playwright MCP configuration options: https://playwright.dev/mcp/configuration/options
- Ollama Qwen3-VL model library: https://ollama.com/library/qwen3-vl
- MCP authorization specification: https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization

These references document upstream interfaces and configuration. They do not constitute ZEAZDEV implementation, deployment, security or production-readiness evidence.
