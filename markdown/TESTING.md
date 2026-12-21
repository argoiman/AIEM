# Backend Testing Strategy

## 1. Testing principles

Test business rules, permission boundaries, failure modes, and resource
behavior---not only whether endpoints return HTTP 200.

Use isolated test database and fake provider adapters. Never run
destructive tests against production data.

## 2. Test layers

### Unit tests

-   Permission policy mapping.
-   Project membership checks.
-   Task state transitions.
-   Progress calculation.
-   Finance decimal calculations.
-   Rundown delta/timer calculations.
-   Blueprint geometry validation.
-   Smart upsert field ownership.
-   Invitation expiry/one-use rules.
-   AI schema validators and out-of-domain guard.
-   Retry/backoff policy.

### Integration tests

-   FastAPI + MySQL migrations.
-   Repository transaction behavior.
-   Auth token rotation/revocation.
-   Invitation acceptance race.
-   Reimbursement approval atomicity.
-   Blueprint sync idempotency.
-   File metadata/storage consistency.
-   Worker job lifecycle.
-   WebSocket authorization and reconnect.
-   Redis outage fallback where Redis is used.

### Contract tests

-   OpenAPI schema.
-   Flutter request/response models.
-   Error envelope.
-   Pagination/filter semantics.
-   WebSocket event envelope.
-   AI output schema versioning.

### Security tests

-   IDOR across projects.
-   Division boundary violation.
-   Role escalation.
-   Finance/incident unauthorized access.
-   Token replay/revocation.
-   Brute-force/rate-limit.
-   Upload spoofing and oversize.
-   Prompt injection.
-   Unauthorized AI context retrieval.
-   WebSocket unauthorized room subscribe.
-   Cache cross-user/project leakage.

### Performance tests

-   Dashboard reads.
-   Task list pagination.
-   Chat pagination.
-   Concurrent rundown updates.
-   Simultaneous uploads.
-   AI job submission spikes.
-   Large project exports.
-   Database pool saturation.
-   Worker backlog.

## 3. Critical acceptance scenarios

### Multi-project isolation

Given user A is member of project A only, when user A requests a known
resource ID from project B, backend returns safe 403/404 and no data
leaks.

### Role per project

Given one user is `project_leader` in project A and `division_member` in
project B, permissions in project B must not inherit project A role.

### Invitation one-time use

Two simultaneous accept requests using one token result in at most one
membership creation and one successful consume.

### Minutes workflow

Audio upload requires consent; transcription is asynchronous; AI creates
draft; only Secretary with permission can publish.

### Blueprint workflow

AI output fails geometry validation → no sync. Production confirms →
sync creates/updates Logistics source-owned fields only. Repeat sync →
no duplicates.

### Finance workflow

Reimbursement is not recorded as final transaction until required
approval and Treasurer verification complete. Concurrent verification
must not double-create transaction.

### Rundown

Client clock skew does not alter server event time. Concurrent updates
detect version conflict. Authorized update is delivered to subscribed
clients.

### AI context

User from Division A asks about restricted Finance/Incident data → AI
context builder excludes it and AI does not reveal it.

### Out-of-domain AI

User asks a generic unrelated question → assistant refuses/redirects to
AIEM use cases and does not answer as a general assistant.

### Provider outage

Primary and fallback providers unavailable → job fails gracefully with
manual path; core CRUD remains operational.

## 4. Test data

Use factories with: - Multiple users. - Multiple projects. - Different
roles in different projects. - Multiple divisions. - Restricted and
public-in-project resources. - Finance and incident records. -
Valid/invalid invitations. - Blueprint versions. - Duplicate source
elements. - Concurrent task/rundown operations.

Never use real personal/medical/financial production data in tests.

## 5. CI quality gates

-   Formatting (e.g. Ruff format).
-   Linting (Ruff).
-   Type checking (mypy or pyright; choose one).
-   Unit tests.
-   Integration tests against MySQL service.
-   Migration upgrade test.
-   Dependency vulnerability scan.
-   Secret scan.
-   OpenAPI diff/contract check.
-   Build Docker image.
-   Optional staging smoke test.

## 6. Release acceptance

A release is blocked if: - Any critical cross-project access test
fails. - Any finance double-commit test fails. - Any secret is
exposed. - Migrations fail on a clean database. - API/worker enters
restart loop. - Backup/restore procedure is unverified for production. -
AI can bypass domain boundary or approval. - Load test causes OOM or
sustained DB saturation.
