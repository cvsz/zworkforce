# Zopb ↔ ZWorkforce Integration Specification

- **Status:** Proposed; no connector endpoints are claimed to exist
- **Date:** 2026-12-16
- **Related ADR:** [ADR-0042](../adr/ADR-0042-zopb-zworkforce-integration.md)
- **Contract package:** `packages/contracts` (`@z-platform/contracts`)

## 1. Goals

- Enroll a Zopb installation as a tenant-scoped execution node.
- Advertise only explicitly enabled local agent capabilities.
- Deliver durable tasks to the local runtime and receive idempotent acknowledgements/results.
- Preserve local user control, standalone operation and local workspace isolation.
- Correlate central task, approval, artifact and audit records without centralizing provider secrets.

## 2. Non-goals

- Remote arbitrary shell, unrestricted filesystem, browser or computer-use access.
- Sharing Zopb and ZWorkforce databases or local conversation stores.
- Replacing provider-native authentication or copying provider credentials to ZWorkforce.
- Making MCP the only lifecycle transport.
- Changing existing ZWorkforce task APIs without a compatibility analysis.
- Enabling commercial distribution of Zopb before license clearance.

## 3. Components and responsibilities

| Component | Responsibility |
|---|---|
| ZWorkforce Enrollment API (proposed) | Device registration, status, revocation |
| ZWorkforce Agent Connector API (proposed) | Capability registration, task claim/ack/progress/result |
| ZWorkforce Policy Engine | Tenant policy, capability authorization, approval decision |
| ZWorkforce durable task repository | Task state, lease, retry and idempotency |
| ZWorkforce audit/outbox | Durable audit correlation and event delivery |
| Zopb connector adapter (new) | Authenticated protocol client and lifecycle mapping |
| Zopb local execution broker (extend) | Enforce local capability allowlist and user consent |
| Zopb provider adapters (reuse) | Launch and communicate with configured local providers |
| Zopb UI (extend) | Enrollment state, task consent, progress, revoke/disconnect |

Names marked proposed are design targets, not verified existing routes or services.

## 4. Transport and versioning

Initial transport: HTTPS JSON REST under a versioned namespace, proposed `/api/v1/connector/*`. Use bounded long-polling for task acquisition initially; evaluate SSE only for server-to-client status notifications. Avoid requiring a persistent inbound connection to a user device.

- OpenAPI is the transport contract.
- JSON Schemas are stored in `packages/contracts`.
- Every message has `schema_version`, `message_id`, `occurred_at`, `tenant_id`, `device_id`, and `correlation_id` where applicable.
- Unknown major versions are rejected. Additive optional fields are allowed within a major version.
- Breaking changes require a new major schema/API version and a documented compatibility window.
- Never accept tenant identity solely from a client-supplied header; derive it from the authenticated enrollment credential and verify resource ownership.

## 5. Proposed lifecycle

### Enrollment

1. User starts enrollment in Zopb and authenticates with a short-lived, single-use enrollment code.
2. ZWorkforce binds the device to the authenticated tenant/user and returns a device identity plus short-lived credential material.
3. Device stores credentials using OS-protected storage; refresh credentials are rotated and revocable.
4. Device submits capabilities from a local allowlist. Server stores the advertised set as metadata, not as permission to execute.
5. User can disconnect or revoke the device. Revocation prevents new task claims and invalidates refresh credentials.

Do not place long-lived bearer tokens in URLs, logs, crash reports, clipboard flows or renderer-accessible unprotected storage.

### Task dispatch

1. ZWorkforce creates a durable task and evaluates tenant policy.
2. A worker grants a bounded lease to an eligible enrolled device.
3. Zopb claims the task and validates expiry, signature/integrity, requested capabilities, local policy and user-consent requirements.
4. Zopb acknowledges acceptance or rejection with an idempotency key.
5. Zopb reports progress and heartbeats while the lease is valid.
6. Zopb submits a result or structured failure. ZWorkforce commits the transition once and records audit evidence.
7. Expired leases may be reclaimed. The connector must tolerate duplicate delivery and must not repeat non-idempotent side effects without an explicit idempotency strategy.

### Cancellation and disconnect

- Cancellation is a durable state transition; client cancellation is best-effort and must be acknowledged.
- Disconnect stops new claims immediately when the server observes it. In-flight task behavior follows task policy and local safe-stop rules.
- Revocation invalidates credentials and marks the device unavailable.
- Offline devices do not receive new leases. Local queued work remains local and is not silently uploaded.

## 6. Proposed API surface

These are proposed endpoint shapes for review; they are not implemented or live endpoints.

| Method | Proposed path | Purpose |
|---|---|---|
| POST | `/api/v1/connector/enrollments` | Exchange one-time enrollment code |
| POST | `/api/v1/connector/devices/{device_id}/heartbeat` | Heartbeat and runtime version |
| PUT | `/api/v1/connector/devices/{device_id}/capabilities` | Publish allowlisted capabilities |
| POST | `/api/v1/connector/tasks/claim` | Claim one eligible task / bounded wait |
| POST | `/api/v1/connector/tasks/{task_id}/ack` | Accept or reject leased task |
| POST | `/api/v1/connector/tasks/{task_id}/progress` | Report progress |
| POST | `/api/v1/connector/tasks/{task_id}/result` | Complete task with result reference |
| POST | `/api/v1/connector/tasks/{task_id}/cancel-ack` | Acknowledge cancellation |
| DELETE | `/api/v1/connector/devices/{device_id}/session` | Disconnect current device session |

All writes require authenticated device identity, tenant binding, request validation, rate limits, idempotency and audit correlation. Avoid returning provider credentials, raw environment variables or unrestricted filesystem paths.

## 7. Contract envelope

Illustrative envelope (field names and requiredness must be finalized in schema review):

```json
{
  "schema_version": "1.0",
  "message_id": "uuid",
  "correlation_id": "uuid",
  "tenant_id": "server-derived",
  "device_id": "enrolled-device-id",
  "occurred_at": "2026-12-16T00:00:00Z",
  "payload": {}
}
```

A task envelope should additionally include:
- `task_id`, `lease_id`, `lease_expires_at`
- `task_type` and bounded `input_ref` / redacted input
- `requested_capabilities[]`
- `policy_decision_id`, `approval_id` where applicable
- `deadline_at`, `attempt`, `idempotency_key`
- output constraints and artifact size/type limits

Do not put secrets or raw provider tokens in task inputs, outputs, event payloads or audit metadata.

## 8. Security model

### Authentication and authorization

- Device credential is distinct from user access token and provider credentials.
- Prefer short-lived access tokens with refresh rotation and server-side revocation.
- Bind every device to tenant and enrolling principal; enforce authorization on every request.
- Use TLS, strict audience/issuer checks where OIDC is used, and constant-time verification for signed envelopes.
- Rate-limit enrollment, heartbeat, claim and result endpoints.
- Reject replayed or expired messages and stale lease IDs.

### Capability model

Capabilities are explicit identifiers, not free-form shell strings. Initial proposed tiers:

- `read.workspace.metadata`
- `read.workspace.files.scoped`
- `agent.provider.invoke`
- `artifact.upload.scoped`

High-risk capabilities such as arbitrary shell, file write, browser control, computer use, deploy, credential access and external mutation are **disabled by default** and require a separate threat model, local consent and central approval. A server-side approval never overrides a local deny.

### Local runtime

- Renderer/UI must not directly hold device refresh credentials or invoke privileged IPC without validation.
- Local broker validates every requested capability and path boundary.
- Enforce process isolation, resource limits, timeouts and safe termination.
- Do not run central tasks under `danger-full-access` with `approvalPolicy: never` as a default.
- Preserve local data separation by agent/workspace; prevent path traversal and symlink escapes.
- Diagnostics and telemetry must redact prompts, file contents, tokens, provider errors and PII by default.

## 9. Reliability and delivery semantics

- At-least-once delivery with idempotent server transitions; do not claim exactly-once execution.
- Lease renewals are bounded and require current lease ownership.
- Exponential backoff with jitter for transient network errors; no retry for authorization/policy denials.
- Explicit task deadlines, maximum attempts, maximum payload size and maximum artifact size.
- Persist local task receipt before acknowledging acceptance.
- On restart, recover accepted tasks and report state; do not silently rerun a non-idempotent action.
- Use transactional outbox for central events and dedupe keys for client submissions.

## 10. Observability and data governance

Record task/device IDs, schema version, correlation ID, transition, policy/approval reference, timestamps, client version and outcome. Do not record prompts, file content, credentials or unrestricted tool arguments by default.

Define tenant-configurable retention for device metadata, task results, artifacts and audit records. Artifact access must be short-lived, tenant-scoped and content-hash verified. Provide user-visible export and deletion behavior consistent with audit retention obligations.

## 11. Compatibility and rollout

- Zopb without connector support continues standalone operation.
- ZWorkforce without connector deployment continues existing worker execution.
- Negotiate supported schema/API versions at enrollment and task claim.
- Feature flag by tenant and device cohort.
- Roll back by disabling claims and revoking connector credentials; preserve existing durable task and audit records.
- Minimum supported desktop/server versions must be recorded before GA.

## 12. Test plan and acceptance

### Contract tests
- Schema validation for valid/invalid messages and unknown major versions.
- Golden fixtures shared between Zopb and ZWorkforce.
- Backward/forward compatibility matrix across supported versions.

### Security tests
- Cross-tenant device/task access denied.
- Expired/revoked credential denied.
- Replay, duplicate claim, stale lease and forged device identity denied.
- Unapproved capability, path traversal, symlink escape and oversized artifact denied.
- Local deny remains effective despite central approval.
- Secrets and PII absent from logs, metrics and event payloads.

### Reliability tests
- Duplicate delivery and result submission are idempotent.
- Network loss, client restart, server restart and lease expiry recover safely.
- Cancellation and revocation stop future claims.
- Worker/device concurrency cannot create two active owners for one lease.

### Functional acceptance
- Device enrollment and revocation.
- Capability advertisement and server-side policy evaluation.
- Task claim, accept/reject, progress, result and cancellation.
- Local user consent and clear task provenance.
- Existing standalone Zopb workflows and ZWorkforce workers remain unaffected.

## 13. Implementation sequence

1. License and source-level security audit (blocking).
2. Contract schema and golden fixtures in `packages/contracts`.
3. ZWorkforce enrollment/connector service design and repository integration tests.
4. Zopb adapter and local permission broker.
5. Non-mutating task pilot.
6. Approval-gated capability expansion.
7. Production rollout after independent review and evidence.

No production endpoint, database migration, deployment or remote execution is authorized by this specification.
