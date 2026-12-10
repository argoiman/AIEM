# Deployment --- VPS with Docker Compose

## 1. Production topology

Recommended containers: - `nginx`: public ingress, TLS, reverse proxy. -
`api`: FastAPI application. - `worker`: background jobs, if enabled. -
`mysql`: private database network, persistent volume. - `redis`:
optional queue/cache/PubSub, private network. - Storage: private
persistent volume or external object storage.

Do not expose MySQL or Redis ports publicly. Publish only HTTP/HTTPS
through reverse proxy. SSH access should be restricted.

## 2. Repository layout

``` text
deploy/
├── compose.yaml
├── nginx/
│   └── default.conf
├── scripts/
│   ├── backup.sh
│   ├── restore-check.sh
│   └── deploy.sh
└── .env.production.example
```

Production secrets live outside Git, with restricted file permissions or
a secret manager.

## 3. Container rules

-   Use slim pinned Python base image.
-   Install only runtime dependencies in final image.
-   Run as non-root.
-   Use read-only filesystem where practical.
-   Add health checks.
-   Configure stop grace period.
-   Set CPU/memory limits after VPS capacity is known.
-   Do not mount Docker socket.
-   Do not bake `.env` or API keys into image.
-   Pin dependency versions and build reproducibly.
-   Keep persistent data in named volumes or external storage.

## 4. Example Compose topology (template)

This is a starting template, not a universal resource sizing. Set
secrets and resource limits for the actual VPS.

``` yaml
services:
  nginx:
    image: nginx:stable
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    depends_on:
      api:
        condition: service_healthy
    networks: [edge, private]

  api:
    image: ${AIEM_API_IMAGE}
    restart: unless-stopped
    env_file: .env.production
    expose:
      - "8000"
    depends_on:
      mysql:
        condition: service_healthy
    networks: [private]
    healthcheck:
      test: ["CMD", "python", "-c", "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health/live')"]
      interval: 30s
      timeout: 5s
      retries: 3
      start_period: 20s

  worker:
    image: ${AIEM_API_IMAGE}
    restart: unless-stopped
    command: ["python", "-m", "app.workers.run"]
    env_file: .env.production
    depends_on:
      mysql:
        condition: service_healthy
    networks: [private]
    profiles: ["workers"]

  mysql:
    image: mysql:8.4
    restart: unless-stopped
    environment:
      MYSQL_DATABASE: ${MYSQL_DATABASE}
      MYSQL_USER: ${MYSQL_USER}
      MYSQL_PASSWORD: ${MYSQL_PASSWORD}
      MYSQL_ROOT_PASSWORD: ${MYSQL_ROOT_PASSWORD}
    volumes:
      - mysql_data:/var/lib/mysql
    networks: [private]
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "127.0.0.1", "-u", "root", "-p${MYSQL_ROOT_PASSWORD}"]
      interval: 10s
      timeout: 5s
      retries: 10

  redis:
    image: redis:7-alpine
    restart: unless-stopped
    command: ["redis-server", "--appendonly", "yes"]
    volumes:
      - redis_data:/data
    networks: [private]
    profiles: ["redis"]

networks:
  edge: {}
  private:
    internal: true

volumes:
  mysql_data:
  redis_data:
```

Review network design: Nginx needs to reach API; API/worker need MySQL
and optional Redis. A production Compose file may use separate internal
networks and attach Nginx to both ingress and API network. Never publish
MySQL/Redis ports.

## 5. Environment variables

See `.env.example`. Use distinct secrets per environment. Never commit
production `.env`.

## 6. Deployment sequence

1.  Confirm VPS CPU/RAM/disk and free space.
2.  Confirm DNS points to VPS.
3.  Configure firewall and SSH.
4.  Install Docker Engine and Compose plugin from official repository.
5.  Create non-root deploy user with limited Docker/deploy access.
6.  Prepare persistent volume/storage and backup destination.
7.  Configure `.env.production` with restrictive permissions.
8.  Build image in CI/local where possible; tag immutable version.
9.  Pull image on VPS.
10. Start database and wait for health.
11. Take backup before schema migration.
12. Run Alembic migration once as release step.
13. Start API/worker.
14. Verify health/readiness, TLS, logs, DB connectivity.
15. Run smoke tests.
16. Monitor CPU/RAM/disk/connections after release.

## 7. Database operations

-   MySQL bound to private Docker network.
-   Use dedicated application DB user with least privilege.
-   Root account only for administration/bootstrap.
-   Disable remote root login.
-   Configure backup user with minimum required privileges.
-   Set `max_connections` and InnoDB buffer pool based on actual RAM.
-   Slow query log should be enabled with sensible threshold.
-   Test restore on separate environment.

## 8. Backup policy

Minimum: - Daily logical or physical database backup depending on
size. - Backup encrypted. - Copy off VPS to a separate
storage/provider. - Retention schedule (e.g. daily/weekly/monthly) set
by owner. - File storage backed up separately. - Test restore
regularly. - Record backup timestamp, size, checksum, and
success/failure. - Define RPO/RTO with project owner; do not promise
values without testing.

Never store the only backup on the same VPS disk as the database.

## 9. Safe update and rollback

-   Use immutable image tags, not only `latest`.
-   Keep previous known-good image.
-   Backup before destructive schema change.
-   Prefer backward-compatible expand/contract migrations.
-   Roll back application image if needed; DB rollback may not be safe
    after data writes.
-   Never delete persistent volumes during routine deploy.
-   Do not use `docker compose down -v` in production maintenance.
-   Do not run `docker system prune --volumes` as routine cleanup.
-   Prune unused images only after confirming current/rollback images
    and storage.

## 10. TLS and Nginx

-   Redirect HTTP to HTTPS.
-   TLS 1.2+.
-   Set body size limits matching upload policy.
-   Configure proxy read/send timeouts per endpoint type.
-   Avoid excessive timeout values that tie up resources.
-   Forward request ID and trusted proxy headers.
-   Trust forwarded client IP only from known proxy.
-   WebSocket upgrade headers must be configured for WS route.

## 11. Health endpoints

-   `/health/live`: process alive; no expensive dependency checks.
-   `/health/ready`: MySQL and required dependencies available.
-   `/health/dependencies`: restricted diagnostic endpoint, not public.
-   Do not return connection strings, credentials, hostnames, or stack
    traces.

## 12. Resource safety checklist

-   [ ] MySQL/Redis not public.
-   [ ] Container limits sized for VPS.
-   [ ] API/worker concurrency bounded.
-   [ ] MySQL pool total below max_connections with reserve.
-   [ ] Upload size/concurrency limited.
-   [ ] Logs rotate.
-   [ ] Disk alert configured.
-   [ ] Backup offsite.
-   [ ] Restore tested.
-   [ ] No secrets in Git/image/logs.
-   [ ] No routine destructive Docker prune.
-   [ ] Deployment migration runs once.
-   [ ] Rollback image retained.
