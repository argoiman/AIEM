# Observability & Operations Runbook

## 1. Logging

Use structured JSON logs. Each request/job should include: - timestamp
UTC - level - service - environment - request_id/correlation_id - route
template (not raw sensitive path data) - method - status code -
duration_ms - user_id/project_id only if policy permits and identifiers
are pseudonymous - error_code - job_id/provider metadata when relevant

Never log: - password or password reset token - access/refresh token -
API keys - database URL/password - raw audio - full private
transcripts - unrestricted finance/incident payload - raw AI
prompt/output containing sensitive data

## 2. Metrics

Track: - Request count, p50/p95/p99 latency, error rate by route. -
Active requests and worker count. - MySQL connection usage, pool wait,
query duration, slow query count. - CPU, RAM, swap, disk, inode, I/O. -
Redis memory/queue depth/availability if enabled. - Background jobs
queued/running/failed/retried and duration. - AI provider latency,
timeout, rate limit, fallback count, token usage/cost if available. -
WebSocket active connections, reconnects, event delivery failures. -
Upload bytes/failures. - Backup last-success timestamp.

Metrics should not contain PII or high-cardinality raw user content.

## 3. Alerts

Initial alerts: - API error rate sustained above threshold. - p95
latency above SLO. - MySQL unavailable or connection pool exhausted. -
Disk usage \> 80% warning, \> 90% critical (tune to disk size/backup
needs). - RAM pressure/OOM/restart loop. - Backup missed. - Queue
backlog growing continuously. - AI provider failures/fallback spikes. -
TLS certificate nearing expiry. - Abnormal login/invitation/AI request
rate.

## 4. Health semantics

-   Liveness checks process only.
-   Readiness checks dependencies required to serve traffic.
-   Optional dependencies (e.g. AI provider) should not make core API
    unready if core CRUD remains functional.
-   Health endpoint must be fast and bounded.

## 5. Common incidents

### MySQL connection exhaustion

1.  Check active connections and pool usage.
2.  Check slow queries and long transactions.
3.  Check API/worker replica × worker × pool budget.
4.  Reduce worker concurrency if necessary.
5.  Fix connection leaks; do not simply raise `max_connections` without
    RAM analysis.

### High RAM / OOM

1.  Inspect container memory and process RSS.
2.  Check AI concurrency, upload buffering, worker count, MySQL buffer
    pool.
3.  Check log growth and file processing temp files.
4.  Reduce concurrency/limits safely.
5.  Restart only after capturing diagnostic evidence.
6.  Do not delete volumes or run destructive cleanup.

### Disk pressure

1.  Check `df -h`, `df -i`, Docker disk usage, logs, uploads, backups.
2.  Identify largest directories.
3.  Confirm backups are copied offsite.
4.  Rotate/compress logs.
5.  Remove only verified disposable artifacts.
6.  Never delete MySQL volume or unverified user uploads to free space.

### AI provider outage

1.  Check provider status/quota/timeouts.
2.  Confirm fallback is enabled for the operation.
3.  Reduce concurrency and avoid retry storms.
4.  Keep manual input workflow available.
5.  Mark jobs failed/retryable; do not create fake outputs.

### WebSocket delivery failure

1.  Confirm API health.
2.  Check Redis Pub/Sub if multi-instance.
3.  Verify project membership/room subscription.
4.  Use REST sync from last event cursor.
5.  Do not bypass authorization to restore broadcast.

### Failed deployment

1.  Inspect image tag and startup logs.
2.  Check migration status.
3.  Confirm env variables/secrets.
4.  Restore previous app image if backward compatible.
5.  Do not run destructive DB downgrade blindly.
6.  Document incident and follow-up.

## 6. Operational maintenance

-   Weekly: review disk, memory, DB pool, failed jobs, backup status.
-   Monthly: dependency/security updates, restore drill, permission
    audit, cost/provider quota review.
-   Before release: staging migration, smoke test, load test for changed
    hot paths.
-   Periodically: review inactive sessions, expired invitations, orphan
    files, expired temporary exports according to retention policy.

## 7. Backup restore drill

1.  Provision isolated restore environment.
2.  Restore encrypted DB backup.
3.  Restore associated file backup.
4.  Run integrity checks and sample queries.
5.  Verify project/file references.
6.  Record elapsed restore time.
7.  Compare with RTO target.
8.  Destroy isolated environment securely after validation.
