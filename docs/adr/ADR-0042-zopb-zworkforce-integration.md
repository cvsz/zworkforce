# ADR-0042: Integrate Zopb as a Governed Local Agent Workspace

- **Status:** Proposed — pending independent review and license clearance
- **Date:** 2026-12-16
- **Decision owners:** ZEAZDEV architecture; repository owners retain implementation authority
- **Scope:** `cvsz/zopb` and `cvsz/zworkforce`
- **Target:** Incremental integration; separate repositories and release trains

## Context

Zopb is a local-first multi-agent workspace. Its current repository metadata identifies version 0.85.0, Electron as its desktop entry point, SolidJS-oriented workspace dependencies, Bun workspaces, Node.js >=24, and a PolyForm Noncommercial license. Its README documents persistent provider sessions, local workspaces, queues, agent-to-agent messaging, file transfer, embedded browser, optional computer-use driver, desktop/mobile clients, and a remote server mode.

ZWorkforce is a governed AI workforce control plane. Its current architecture documents tenant-scoped durable tasks, workers, workflows, schedules/events, provider routing, policy-as-code, approvals, audit, memory, artifacts, REST and MCP integration. Its monorepo already contains multiple apps/services and a `packages/contracts` package intended for versioned shared schemas.

The products overlap in agent concepts but have different trust boundaries and runtime responsibilities. A source merge would couple Electron/mobile dependencies to the control-plane release and would not itself solve identity, task ownership, or authorization.

## Decision

Adopt **Integration First, Separate Repositories**.

1. ZWorkforce remains the system of record for tenant identity, enrollment state, task assignment, policy decisions, approvals, central audit, usage accounting, and durable orchestration.
2. Zopb remains the local execution and interaction environment: provider/CLI process management, local workspaces, user conversations, local queues, browser/computer-use UX, and device-local state.
3. Integrate through a versioned, authenticated Agent Connector contract. Do not share databases, filesystem state, provider credentials, or private runtime internals.
4. Put server-side schemas and compatibility tests in `zworkforce/packages/contracts`; implement the client adapter in Zopb. The wire contract is authoritative, not a shared runtime dependency.
5. Keep the existing standalone Zopb mode operational. Central enrollment and task execution are optional capabilities and must fail closed when identity, policy, or connectivity is unavailable.
6. Do not copy, relicense, or distribute Zopb source as MIT-licensed ZWorkforce code. Resolve commercial rights before any commercial bundling or distribution. If rights cannot be obtained, implement a clean-room compatible connector/client from documented protocols and independently authored code.

## Alternatives considered

### A. Separate repositories with API/MCP integration — selected

- Preserves independent release cadence and platform-specific build tooling.
- Keeps local execution separate from central orchestration.
- Enables staged rollout and rollback by disabling the connector.
- Requires explicit contract versioning and operational compatibility tests.

### B. Move Zopb source into the ZWorkforce monorepo — rejected for now

- Couples Electron, SolidJS, mobile, Bun and Node build pipelines to the control-plane monorepo.
- Increases CI, dependency and release blast radius.
- Does not remove the PolyForm Noncommercial license restriction.
- Risks breaking standalone product lifecycle and platform-specific ownership.

Reconsider only after commercial rights are documented, a monorepo ownership model is approved, and a measured build/release benefit justifies migration.

### C. Reimplement the entire Zopb product inside ZWorkforce — rejected

- Duplicates mature local-workspace and provider-session behavior.
- Creates unnecessary product rewrite and parity risk.
- Is not required to obtain governed orchestration.

### D. Use MCP only — not sufficient as the complete contract

MCP is useful for tool discovery and operator/agent interoperability. Device enrollment, leases, idempotent task delivery, cancellation, heartbeat, and durable acknowledgements need explicit lifecycle semantics. MCP may expose selected operations, but it does not replace the Agent Connector lifecycle contract.

## Trust boundaries

- A Zopb installation is an untrusted, user-controlled execution node.
- ZWorkforce may request bounded work but cannot silently obtain arbitrary shell, filesystem, browser, or computer-use authority.
- A task carries an explicit capability set, resource scope, expiry, policy decision reference, and approval reference where applicable.
- Local user consent and local policy may further restrict a task; central approval cannot override a stricter local deny.
- Provider credentials remain in the local provider integration or server-side gateway according to the selected execution mode. They must never be copied into central task payloads, telemetry, or artifacts.
- Browser clients never receive control-plane database, provider, signing, or infrastructure credentials.
- Tenant isolation is enforced server-side on every enrollment, task, artifact, event, and audit operation.

## Consequences

### Positive

- ZWorkforce gains a governed local-agent execution target.
- Zopb gains central task visibility, approvals, policy context, and cross-device coordination.
- Both products retain their existing runtime and deployment models.
- The integration can be rolled out per tenant/device and disabled without removing standalone Zopb.

### Costs and risks

- Two repositories must coordinate contract compatibility.
- Device enrollment, offline recovery, replay protection, and revocation require implementation and testing.
- Local execution remains a high-risk boundary because Zopb documents powerful agent permissions. Default capabilities must be restrictive.
- Commercial distribution is blocked until Zopb license rights are resolved.

## Required gates before implementation

1. **License gate:** Obtain written commercial/distribution permission or formally choose a clean-room implementation path. Record rights holder, scope, territory, term, sublicensing and redistribution terms.
2. **Security gate:** Audit actual provider process permissions, local approval behavior, IPC boundaries, update/signing chain, remote server mode and computer-use controls. README-described `danger-full-access` / `approvalPolicy: never` behavior is not acceptable as the default for centrally dispatched tasks.
3. **Contract gate:** Approve schema, auth, task state machine, idempotency, retry, cancellation and compatibility policy.
4. **Data gate:** Define retention, PII redaction, artifact classification, export and deletion behavior.
5. **Operational gate:** Define supported versions, minimum server/client versions, rollout, kill switch and rollback.

## Rollout

- Stage 0: audit and license clearance; no runtime changes.
- Stage 1: schema package and contract fixtures; no production dispatch.
- Stage 2: opt-in device enrollment and heartbeat; read-only inventory.
- Stage 3: task dispatch limited to non-mutating, low-risk capabilities.
- Stage 4: approval-gated bounded actions, artifacts and audit correlation.
- Stage 5: tenant rollout, reliability/security testing and supported release.

## Rollback

Disable the Zopb connector feature flag and revoke device credentials. Zopb standalone mode and existing ZWorkforce task execution must continue. Do not delete local workspaces or central task/audit records during rollback.

## Evidence and references

This ADR is based on repository documentation and metadata inspected on 2026-12-16, not on a completed source-level security audit or deployed integration.

- [Zopb README](https://github.com/cvsz/zopb/blob/main/README.md)
- [Zopb package.json](https://github.com/cvsz/zopb/blob/main/package.json)
- [Zopb LICENSE](https://github.com/cvsz/zopb/blob/main/LICENSE)
- [ZWorkforce README](https://github.com/cvsz/zworkforce/blob/main/README.md)
- [ZWorkforce architecture](https://github.com/cvsz/zworkforce/blob/main/ARCHITECTURE.md)
- [Platform contracts README](https://github.com/cvsz/zworkforce/blob/main/packages/contracts/README.md)
- [Center Control Plane](https://github.com/cvsz/zworkforce/blob/main/docs/CENTER-CONTROL-PLANE.md)
