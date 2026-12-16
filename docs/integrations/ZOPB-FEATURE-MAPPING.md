# Zopb ↔ ZWorkforce Feature Mapping

- **Status:** Repository-documentation baseline; proposed disposition, not implementation evidence
- **Date:** 2026-12-16
- **Related:** [ADR-0042](../adr/ADR-0042-zopb-zworkforce-integration.md) · [Integration Specification](./ZOPB-ZWORKFORCE-INTEGRATION.md)

## Disposition definitions

- **REUSE:** Keep the existing owning subsystem and integrate through its public interface.
- **EXTEND:** Preserve the existing subsystem and add a bounded capability/adapter.
- **BUILD:** A missing capability must be designed and implemented.
- **DO NOT PORT:** Duplicates a stronger existing responsibility or violates the trust boundary.
- **BLOCKED:** Requires licensing, security or product-owner decision before implementation.

## Feature mapping

| Zopb capability documented in README | ZWorkforce counterpart | Disposition | Integration decision / gap |
|---|---|---|---|
| Persistent provider sessions (Codex, Claude, Grok, OpenCode, Gemini, Cursor, Cline, Kimi, Devin, Copilot, Mistral, Hermes via ACP) | AI Gateway, provider pool, agent provider services | REUSE + EXTEND | Keep local provider process/session ownership in Zopb. Add capability metadata and optional task adapter. Do not duplicate provider secrets or assume all providers support identical semantics. |
| Custom OpenAI-compatible endpoints and custom ACP agents | AI Gateway and provider routing | REUSE + EXTEND | Gateway remains server-side provider path; local custom endpoints remain local. Model execution mode must be explicit per task. |
| Local agent workspaces | Artifact Store / workspace runtime | REUSE + EXTEND | Keep working directories local. Add scoped artifact references for explicit upload/download; never mount a user's local filesystem into server runtime. |
| FIFO per-agent queues with pause/resume/cancel and crash-safe persistence | Durable task repository, workers, scheduler | REUSE + EXTEND | ZWorkforce queue is authoritative only for centrally assigned tasks. Zopb local queue remains authoritative for local-only conversations. Define mapping and recovery; avoid dual ownership. |
| Agent-to-agent messages, replies, reactions, images | Sub-agents, task/workflow events, artifacts | EXTEND | Map delegated work to durable tasks; keep conversational UX and ephemeral reactions local. Persist only approved, scoped messages/results centrally. |
| Shared desktop channel chat with one task owner and delegation controls | Workflow DAG, task ownership, audit | EXTEND | Add task/delegation correlation and central provenance; do not replace existing shared-chat UX. |
| Embedded browser and optional computer-use driver | Bounded tools, Policy Engine, approvals | BLOCKED → EXTEND | High-risk local capability. No remote browser/computer-use dispatch until local broker, consent, policy binding and threat model are reviewed. |
| Per-agent model/reasoning/profile/notification/browser/panel state | Agent templates and immutable agent versions; dashboard | REUSE + EXTEND | Keep user/device presentation preferences local. Sync only non-sensitive capability/profile metadata with explicit opt-in. |
| Context monitoring and automatic compaction | Memory, task context, artifact store | EXTEND | Keep provider-specific context window handling in Zopb; expose token/usage summaries only if redacted and useful to FinOps. |
| Prompt-driven agent creation/editing | Agent templates and semantic versions | EXTEND | Add optional template import/export mapping; preserve local drafts and require tenant policy checks before central publication. |
| Desktop UI (Electron + SolidJS) | Agent Control Panel / frontend apps | REUSE | Keep Zopb as independent desktop client. ZWorkforce panel remains central operator surface; do not transplant UI framework. |
| Mobile client | ZWorkforce browser/mobile surfaces (if any) | REUSE + EXTEND | Keep Zopb mobile release ownership. Add connector status and task notification contract only after mobile capability parity is audited. |
| Optional email-code Zopb accounts on Cloudflare Workers/D1 | ZWorkforce OIDC, API keys, tenant RBAC | BLOCKED → REPLACE/ADAPT | Do not assume identities are interchangeable. Define account linking, tenant mapping and migration. Avoid two independent sources of truth for central authorization. |
| Remote server mode, Docker and self-hosted server | ZWorkforce Docker/Kubernetes deployment | REUSE + EXTEND | Keep Zopb remote server as an execution node only if its threat model and lifecycle fit; do not duplicate ZWorkforce task DB or control plane. |
| Local data and privacy-safe diagnostics export | ZWorkforce audit, artifacts and observability | REUSE + EXTEND | Keep local export. Central telemetry must be opt-in, allowlisted and redacted; no prompts/files/tokens by default. |
| Computer-use binary and child-process lifecycle | Tool Gateway / approval workflow | BLOCKED | Requires independent security review, signed binary provenance, OS permission checks and local per-action consent. |
| Zopb plugin/invitation deep links (`zopb://`) | Agent templates / registry | EXTEND | Define safe deep-link payload validation; never let a link grant permissions or execute work by itself. |

## Cross-cutting capabilities

| Concern | Target owner | Required work |
|---|---|---|
| Tenant identity and authorization | ZWorkforce | Device-to-tenant binding, server-side authorization on every request |
| Device enrollment/revocation | ZWorkforce + Zopb adapter | New enrollment service and OS-secure credential storage |
| Task lifecycle | ZWorkforce | New connector contract mapped to existing durable task repository |
| Local execution | Zopb | Extend local broker with capability allowlist and local deny enforcement |
| Approvals | ZWorkforce | Reuse Policy Engine/approval records; bind approval to immutable action digest |
| Local consent | Zopb | Add explicit task provenance and consent UX for sensitive capabilities |
| Audit | ZWorkforce | Add device/task/correlation metadata; redact payloads |
| Provider secrets | Existing provider owner | Never transfer to connector payloads or browser |
| Artifacts | ZWorkforce Artifact Store + Zopb adapter | Scoped, size-limited, hash-verified transfer |
| Billing/FinOps | ZWorkforce | Meter centrally dispatched work; avoid double-counting local-only usage |
| Updates/signing | Zopb release pipeline | Preserve independent platform signing and rollback |
| Contracts | `packages/contracts` | Versioned schemas, golden fixtures, compatibility tests |

## Reuse inventory in ZWorkforce

Existing documented foundations to evaluate before adding new services:

- `packages/contracts` — versioned shared request/event/error schema package; initial contracts include AI chat, usage and agent job events.
- `zworkforce/` task repository and worker runtime — durable task state and leasing.
- `PolicyEngine` — deny-by-default tenant policy checks.
- Approval workflow — four-eyes and gated high-risk actions.
- Agent Orchestrator — asynchronous job lifecycle.
- Artifact Store — content-addressed artifact persistence.
- Outbox and event handling — durable delivery and dedupe.
- OIDC/API-key identity — existing server-side authentication primitives.
- Agent Control Panel — operator-facing management surface.
- Prometheus/OTLP — operational metrics and traces.

These are candidate reuse points from current architecture documentation. Their exact callable interfaces, completeness and production evidence must be confirmed in source-level audit before implementation.

## Build inventory

New work expected, subject to source-level verification:

1. Agent Connector protocol schemas and OpenAPI specification.
2. Device enrollment, credential rotation and revocation lifecycle.
3. Connector API/service adapter over existing durable task repository.
4. Capability registration, policy mapping and device health model.
5. Zopb connector client and local permission broker extension.
6. Task claim/lease/ack/progress/result/cancel lifecycle mapping.
7. Artifact transfer adapter with quotas, content hashes and scoped access.
8. Cross-repository contract fixtures and compatibility CI.
9. Tenant/device feature flags, rollout controls and connector kill switch.
10. End-to-end security, offline/restart and duplicate-delivery test suites.

## Explicitly do not duplicate

- Do not create a second tenant/RBAC/approval authority inside Zopb.
- Do not create a second central durable task queue in Zopb.
- Do not move Electron, SolidJS or mobile build pipelines into ZWorkforce.
- Do not centralize local conversations or workspace contents by default.
- Do not duplicate provider routing where ZWorkforce AI Gateway already owns a server-side model call.
- Do not expose browser UI with provider, database, signing or infrastructure credentials.

## Blocking findings

### License

Zopb `package.json` identifies `PolyForm-Noncommercial-1.0.0`; the repository LICENSE is PolyForm Noncommercial 1.0.0. ZWorkforce is MIT. Commercial bundling, redistribution, or derivative integration containing Zopb code is blocked until the rights holder grants suitable written commercial rights or the product uses a clean-room independently implemented connector path. A connector protocol alone does not grant rights to redistribute Zopb.

### Local execution security

Zopb README warns that agents run with `danger-full-access` and `approvalPolicy: never` after first-launch consent. Centrally dispatched tasks must not inherit that posture. The local broker must enforce capability-level limits and local consent; central policy is an additional gate, not a replacement.

## Recommended implementation order

1. License clearance and source-level security audit.
2. Map existing task repository, Policy Engine, approvals, OIDC, artifact and outbox interfaces.
3. Define schemas and golden fixtures in `packages/contracts`.
4. Implement read-only enrollment/heartbeat and device inventory.
5. Pilot non-mutating task claim/result with strict capabilities.
6. Add artifact transfer and approval-gated actions.
7. Add rollout flags, SLOs, operational runbooks and independent review.

## Completion definition

This mapping is complete as a planning artifact only. A feature is not considered integrated until code exists in both repositories, contract tests pass across supported versions, security tests pass, required CI is green, independent review is complete, and runtime evidence exists for the deployed environment.
