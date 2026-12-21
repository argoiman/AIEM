# Decisions & Open Items

## 1. Confirmed decisions for this backend baseline

  -----------------------------------------------------------------------
  Area                                Decision
  ----------------------------------- -----------------------------------
  Product                             AIEM --- All In Event Management

  Client                              Flutter + Dart

  API backend                         FastAPI + Python

  Database                            MySQL 8.x

  Hosting                             VPS

  Containerization                    Docker + Docker Compose

  Architecture                        Modular monolith first

  AI Gateway                          Internal FastAPI module

  Perception/language AI              Groq primary, Gemini fallback

  Structured decision AI              Jev AI primary, OpenRouter fallback

  AI context                          Project-scoped,
                                      permission-filtered, AIEM-only

  AI review                           Human-in-the-loop

  Calculations                        Deterministic backend logic

  Project model                       Multi-project per account

  Primary roles                       Project Leader, Field Coordinator,
                                      Division Coordinator, Division
                                      Member

  Division functions                  Secretary, Treasurer, Event,
                                      Production, Logistics, Pubdok,
                                      Medical, Security

  Blueprint                           Structured JSON and SVG rendering,
                                      not free-form drag/drop editor

  Meeting recording                   Uploaded after meeting; no in-app
                                      live recording

  Audio limit                         20 MB baseline from product
                                      document

  Finance                             Treasurer review/approval; AI
                                      cannot finalize RAB

  Realtime                            WebSocket backend; Redis Pub/Sub if
                                      multiple API instances

  Files                               Private storage, access-controlled

  Cache                               Introduce only for measured
                                      read-heavy use cases

  Background jobs                     Separate bounded worker for long
                                      tasks
  -----------------------------------------------------------------------

## 2. Explicit replacement of legacy backend decisions

The source product document contains an earlier backend plan based on
Supabase/PostgreSQL. The current project owner has explicitly selected
FastAPI + Python + MySQL deployed on a VPS. Therefore, the
implementation baseline is:

  -----------------------------------------------------------------------
  Legacy term                         Current backend equivalent
  ----------------------------------- -----------------------------------
  Supabase Auth                       FastAPI auth/session service +
                                      Google token verification

  PostgreSQL                          MySQL 8.x

  Supabase RLS                        Server-side authorization
                                      policies + MySQL constraints

  Supabase Storage                    Private object/file storage
                                      abstraction

  Supabase Realtime                   FastAPI WebSocket + optional Redis
                                      Pub/Sub

  Supabase Edge Function AI Gateway   AI Gateway module inside FastAPI

  Supabase migrations                 Alembic migrations

  Supabase project secrets            VPS environment/secret management
  -----------------------------------------------------------------------

Do not implement Supabase components in parallel unless a new explicit
decision is made.

## 3. Open items to lock before implementation

### Infrastructure

-   VPS CPU, RAM, disk, swap, bandwidth.
-   Linux distribution/version.
-   Domain and TLS method.
-   Backup destination/provider.
-   Whether Redis is available/required from day one.
-   Whether object storage is external S3-compatible or private VPS
    volume.
-   Log/metrics service.

### Authentication

-   Email verification requirement.
-   Password reset flow.
-   Google OAuth client IDs/audiences.
-   Access token lifetime.
-   Refresh token rotation/reuse policy.
-   Account deletion and session revocation policy.

### Database

-   Final ERD and physical table names.
-   UUID storage format.
-   Exact project lifecycle statuses.
-   Soft delete vs archive rules.
-   MySQL minor version.
-   Backup RPO/RTO.
-   Data retention and export/delete behavior.

### Authorization

-   Full permission matrix by module and operation.
-   Whether custom per-user permission overrides are allowed.
-   Exact five communication room types and visibility.
-   Read access to financial summaries for Koorlap/Project Leader.
-   Exact visibility rules for meeting recordings and documents.

### AI

-   Verified vendor API endpoints and model IDs.
-   Provider quota and billing limits.
-   Provider data retention/processing terms.
-   Operation-specific token budgets and timeouts.
-   JSON schemas for every AI operation.
-   PII redaction rules.
-   Audio retention period.
-   Whether external AI use requires per-upload consent or broader
    project disclosure.
-   Fallback compatibility per operation.

### Business rules

-   Blueprint coordinate units, scale, shape types, overlap rules.
-   Exact Logistics status catalog.
-   Fields owned by blueprint vs Logistics.
-   RAB import/export spreadsheet mapping.
-   Rundown delta/buffer calculation policy.
-   Notification channels.
-   Medical/incident retention and data fields.
-   Archive/export format and lifecycle.

## 4. Safe defaults until decisions are made

-   Deny access unless explicitly granted.
-   Private files by default.
-   UTC timestamps.
-   Short-lived access token and rotating refresh token.
-   Page size 20, maximum 100.
-   Bounded request/upload size.
-   Bounded DB pool, worker concurrency, AI concurrency.
-   No synchronous long-running AI calls.
-   No automatic destructive deletion.
-   No AI auto-approval.
-   No public database/cache ports.
-   No unbounded cache.
-   No provider key in client.
-   No claim of production scalability without load test.

## 5. Change control

Any change to stack, role model, permission, schema, API contract, AI
operation, or data retention must: 1. State the reason. 2. Identify
affected docs and Flutter modules. 3. Include migration/backward
compatibility plan. 4. Include security and performance impact. 5.
Add/adjust tests. 6. Be reviewed before deployment.
