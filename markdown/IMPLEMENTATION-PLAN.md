# Backend Implementation Plan

## 1. Delivery strategy

Implement the backend in vertical slices. First establish security,
identity, project isolation, and database foundations. Then build core
workflows before adding AI and realtime. Do not start by integrating
every AI provider or creating all screens' endpoints at once.

## 2. Phase 0 --- Technical baseline

Deliverables: - Python version pinned. - FastAPI, Pydantic, SQLAlchemy,
Alembic versions pinned. - MySQL 8.x local Docker environment. - Ruff +
type checker + pytest. - Settings via environment variables. -
Dockerfile and Compose development profile. - Request ID and standard
error envelope. - `/health/live` and `/health/ready`. - CI pipeline
skeleton.

Exit criteria: clean startup, migration works, tests run, no secret
committed.

## 3. Phase 1 --- Identity and project isolation

Implement: - Users/profiles. - Email auth and Google token
verification. - Access/refresh sessions. - Projects. - Project
members. - Four primary project roles. - Divisions and modules. -
Permission policies. - Project Switcher APIs. - Invitation token
lifecycle.

Exit criteria: - Role differs per project. - Cross-project IDOR tests
pass. - Invite is one-time and atomic. - All project endpoints require
project scope.

## 4. Phase 2 --- Core work management

Implement: - Tasks, assignments, checklist, reminders. - Deliverables
and progress. - Meeting records and transcript manual input. - Document
requests and approval. - Audit events.

Exit criteria: - Deterministic progress. - State transitions
validated. - Sensitive resources have explicit permissions.

## 5. Phase 3 --- Production, Logistics, Finance

Implement: - Blueprint JSON schema and geometry validation. - Blueprint
confirmation/versioning. - Logistics items and stock movements. - Smart
upsert. - Budgets, budget items, transactions. - Reimbursement
workflow. - Import preview/commit and export.

Exit criteria: - Blueprint sync idempotent. - Logistics-owned fields
preserved. - Finance transaction atomic and decimal-safe. - Concurrent
approval cannot duplicate transaction.

## 6. Phase 4 --- Rundown, Pubdok, Medical, Security, Chat

Implement: - Rundown sessions/readiness. - Server-side timer/delta. -
WebSocket project/room authorization. - Pubdok requests, shot list,
calendar, links. - Medical supplies/stock. - Security rules and
restricted incidents. - Five communication room types as specified by
product source.

Exit criteria: - Role/permission checks pass. - Realtime reconnect and
REST resync work. - Incident data cannot be read by ordinary members.

## 7. Phase 5 --- AI Gateway

Implement in this order: 1. Provider adapter interface. 2. AI operation
registry. 3. Context builder with authorization. 4. Pydantic
input/output schemas. 5. Groq adapter. 6. Gemini fallback. 7. Jev AI
adapter. 8. OpenRouter fallback. 9. Job queue/worker. 10. AI audit
metadata. 11. Human review and apply workflow. 12. Out-of-domain and
prompt-injection test suite.

Exit criteria: - No provider keys in client. - No generic assistant
behavior outside AIEM. - No unauthorized context retrieval. - Invalid
model output cannot be applied. - Human approval required. - Provider
outage does not break core API.

## 8. Phase 6 --- VPS hardening and release

-   Production Compose.
-   Nginx/TLS.
-   Firewall and SSH.
-   MySQL private network.
-   Resource limits and connection pool budget.
-   Backup/offsite copy.
-   Restore drill.
-   Observability and alerts.
-   Load and security tests.
-   Flutter integration smoke test.
-   Runbook and release notes.

## 9. Priority order

P0: - Authentication. - Project isolation. - RBAC/policies. - MySQL
schema/migrations. - Invitations. - Tasks. - Finance transaction safety.

P1: - Meeting workflow. - Blueprint/Logistics. - Rundown. - Documents. -
Realtime.

P2: - AI advanced operations. - Pubdok/Medical/Security expansions. -
Exports and archive automation. - Advanced caching/scaling.

Priority does not remove a product requirement; it sequences
implementation to reduce risk.

## 10. Developer ownership --- Reynaldo Yusellino (Aldo)

**Role:** Backend Engineer, AI Engineer & Database Developer.

Responsibilities: - Design MySQL schema, ERD, relations, indexes,
constraints. - Own Alembic migrations and data integrity. - Implement
FastAPI modular architecture, domain services, repositories, and API
contract. - Implement authentication, authorization, project isolation,
and audit trail. - Design secure file access and upload workflows. -
Implement AI Gateway and provider adapters (Groq, Gemini, Jev AI,
OpenRouter). - Design operation registry, prompts, Pydantic/JSON
schemas, context retrieval, output validation, and fallback. - Implement
meeting transcription, minutes, action-item workflow. - Implement
contextual AI restricted to AIEM product scope and project
permissions. - Implement operational AI suggestions for blueprint,
finance, P3K, Pubdok, and closing report with human review. - Tune MySQL
query performance, connection pool, cache, and worker concurrency. -
Prepare Docker/VPS deployment, health checks, logging, backup,
monitoring, and recovery procedures. - Maintain API documentation and
coordinate contract changes with Flutter developers. - Write unit,
integration, security, and load tests for backend-owned modules.

Definition of responsibility: - Backend owns enforcement and persisted
truth. - Flutter owns presentation and local interaction. - AI provider
proposes; backend validates; authorized human approves. - Database
constraints protect integrity even if application validation has a bug.

## 11. Integration rules for team

-   Flutter must consume documented API schemas.
-   Do not change endpoint shape without updating API-CONTRACT and
    notifying client developers.
-   Use stable UUIDs and UTC timestamps.
-   All errors follow standard envelope.
-   Avoid direct client-to-MySQL or client-to-AI-provider calls.
-   Seed/demo accounts must not be shipped with production credentials.
