# Backend Architecture

## 1. Architectural decision

Gunakan **modular monolith** berbasis FastAPI. Semua domain berada dalam
satu codebase dan satu API deployment pada tahap awal, tetapi memiliki
batas modul yang jelas. Worker background dapat dijalankan sebagai
proses/container terpisah dari codebase yang sama.

Alasan: - Lebih mudah dikembangkan dan dioperasikan oleh tim kecil. -
Menghindari kompleksitas distributed transactions dan service
discovery. - Tetap memungkinkan scaling horizontal API dan worker. -
Domain dapat dipisah menjadi service independen di masa depan jika
metrik membuktikan kebutuhan.

## 2. High-level topology

``` text
Flutter Android App
       |
       | HTTPS REST / WebSocket
       v
Nginx / Reverse Proxy (TLS, body limit, rate limit dasar)
       |
       v
FastAPI API (stateless)
  |       |          |
  |       |          +---- AI Gateway ---- Groq / Gemini
  |       |                         \---- Jev AI / OpenRouter
  |       |
  |       +---- Background Job Producer ---- Redis (opsional/terencana)
  |
  +---- Domain Services / Repositories
       |         |          |
       v         v          v
     MySQL    Private     Redis Cache/
     8.x      Storage     Pub/Sub (opsional)
       ^
       |
Worker Process (transcription, exports, imports, AI tasks, notifications)
```

MySQL adalah source of truth. Redis, cache, queue, dan WebSocket tidak
boleh menjadi sumber kebenaran bisnis.

## 3. Component responsibilities

### 3.1 Flutter client

-   Menampilkan UI dan mengirim command/request.
-   Menyimpan token secara aman pada secure storage.
-   Tidak menyimpan API keys provider.
-   Tidak menjadi otoritas harga, saldo, approval, progress, timer,
    role, atau permission.
-   Mengirim idempotency key untuk operasi yang rawan retry bila kontrak
    mewajibkan.

### 3.2 Nginx

-   TLS termination.
-   Reverse proxy ke API.
-   Request body size limit.
-   Timeout yang wajar dan konsisten.
-   Rate limiting dasar untuk endpoint sensitif.
-   Tidak menjadi tempat business logic atau authorization.

### 3.3 FastAPI

-   Authentication dan authorization.
-   Validasi request/response.
-   Orkestrasi domain service.
-   Transaction boundary.
-   AI Gateway.
-   Audit event.
-   API REST dan WebSocket authentication.
-   Health/readiness endpoint.

### 3.4 Domain services

Setiap domain memiliki service yang memuat aturan bisnis, bukan route
handler. Route handler tipis: validasi transport, panggil service,
bentuk response.

Domain: - identity - projects - memberships - divisions - invitations -
tasks - meetings - documents - blueprint - logistics - finance -
rundown - pubdok - medical - security - chat - files - ai - audit

### 3.5 MySQL

-   Relational source of truth.
-   Foreign keys, unique constraints, check constraints (sesuai dukungan
    versi), indexes, transactions.
-   InnoDB.
-   UTC timestamps.
-   `utf8mb4`.
-   Monetary values `DECIMAL`.
-   Migration versioned.
-   Tidak menerima koneksi publik secara langsung.

### 3.6 Redis (opsional tetapi direkomendasikan saat kebutuhan muncul)

Gunakan untuk: - Distributed rate limiting. - Cache data read-heavy yang
aman. - Job queue broker. - WebSocket Pub/Sub antar worker/replica. -
Short-lived coordination/locks jika memang diperlukan.

Jangan gunakan Redis untuk menyimpan satu-satunya salinan transaksi,
approval, atau inventory state. Jika Redis mati, data bisnis tetap aman
di MySQL.

### 3.7 Worker

Pekerjaan yang lama/berat: - Audio transcription. - AI
summarization/action extraction. - File conversion/thumbnail jika
diperlukan. - Spreadsheet import/export. - Report/LPJ generation. -
Notification dispatch. - Cleanup/retention jobs.

Worker harus memiliki concurrency limit, timeout, retry policy,
dead-letter handling, dan idempotency. Jangan memproses audio/AI berat
di request-response thread.

### 3.8 File storage

Simpan file privat di object storage S3-compatible atau volume privat
yang berada di luar webroot. Pilih satu implementasi untuk MVP dan
abstraksikan lewat `StorageService`. - Metadata file berada di MySQL. -
File key opaque, bukan nama file asli yang bisa ditebak. - Download
menggunakan endpoint authorization atau signed URL berumur pendek. -
Jangan expose bucket/directory publik secara default. - Backup file dan
database harus memiliki strategi konsisten.

## 4. Layering dan dependency direction

``` text
API Router
   |
   v
Application / Use-case Service
   |
   +---- Domain Rules / Policies
   |
   +---- Repository Interfaces
              |
              v
       SQLAlchemy Repositories
              |
              v
            MySQL
```

-   Router tidak mengandung SQL kompleks.
-   Repository tidak mengambil keputusan authorization.
-   Domain service tidak membaca request global.
-   Provider AI tidak memiliki akses langsung ke database.
-   AI context builder mengambil data melalui service/repository yang
    sudah menerapkan permission.
-   Tidak ada circular dependency antar-domain.

## 5. Struktur folder yang direkomendasikan

``` text
backend/
├── app/
│   ├── main.py
│   ├── core/
│   │   ├── config.py
│   │   ├── security.py
│   │   ├── permissions.py
│   │   ├── errors.py
│   │   ├── logging.py
│   │   ├── rate_limit.py
│   │   └── lifespan.py
│   ├── api/
│   │   ├── deps.py
│   │   └── v1/
│   │       ├── router.py
│   │       └── endpoints/
│   ├── db/
│   │   ├── session.py
│   │   ├── base.py
│   │   └── migrations/
│   ├── modules/
│   │   ├── auth/
│   │   ├── users/
│   │   ├── projects/
│   │   ├── memberships/
│   │   ├── divisions/
│   │   ├── invitations/
│   │   ├── tasks/
│   │   ├── meetings/
│   │   ├── documents/
│   │   ├── blueprint/
│   │   ├── logistics/
│   │   ├── finance/
│   │   ├── rundown/
│   │   ├── pubdok/
│   │   ├── medical/
│   │   ├── security/
│   │   ├── chat/
│   │   ├── files/
│   │   ├── ai/
│   │   └── audit/
│   ├── integrations/
│   │   ├── ai_providers/
│   │   ├── storage/
│   │   └── notifications/
│   └── workers/
├── tests/
│   ├── unit/
│   ├── integration/
│   ├── security/
│   └── load/
├── alembic/
├── scripts/
├── docker/
├── docs/
├── .env.example
├── Dockerfile
├── compose.yaml
├── pyproject.toml
└── README.md
```

Setiap module dapat mengikuti struktur: `router.py`, `schemas.py`,
`models.py`, `repository.py`, `service.py`, `policies.py`, `tests/`.

## 6. Request lifecycle

1.  Nginx menerima HTTPS request.
2.  FastAPI melakukan request ID/correlation ID.
3.  Authentication memverifikasi token.
4.  Dependency mengambil current user.
5.  Project context dan membership divalidasi.
6.  Permission policy memeriksa aksi/resource.
7.  Pydantic memvalidasi payload.
8.  Application service menjalankan aturan domain.
9.  Repository mengakses MySQL menggunakan transaction bila diperlukan.
10. Audit/event dicatat pada transaksi yang sesuai.
11. Response schema diserialisasi.
12. Structured log mencatat latency/status tanpa data sensitif.

## 7. Transaction policy

-   Gunakan satu transaction untuk satu unit perubahan bisnis yang harus
    atomic.
-   Hindari transaction terbuka saat memanggil provider AI, upload file
    besar, atau menunggu network.
-   Untuk workflow lintas proses, gunakan job/outbox pattern.
-   Gunakan unique constraints sebagai pertahanan terakhir dari
    duplicate.
-   Gunakan optimistic locking/version column untuk resource yang rawan
    konflik.
-   Gunakan `SELECT ... FOR UPDATE` hanya ketika diperlukan dan jaga
    transaction singkat.

## 8. Realtime

MySQL tidak menyediakan mekanisme push realtime ke Flutter. Gunakan
WebSocket FastAPI: - Client subscribe hanya ke project/room/resource
yang diizinkan. - Server memverifikasi ulang membership dan permission
saat connect dan saat subscribe. - Pesan/event persisten disimpan di
MySQL. - Redis Pub/Sub digunakan untuk menyebarkan event ke semua API
replica jika horizontal scaling diperlukan. - Event memiliki `event_id`,
`project_id`, `resource_type`, `resource_id`, `event_type`, `version`,
`occurred_at`. - Client reconnect dengan `last_event_id` atau cursor
untuk mengambil event yang terlewat. - Jangan broadcast data sensitif ke
channel seluruh project.

## 9. Failure boundaries

  -----------------------------------------------------------------------
  Dependency gagal                    Perilaku
  ----------------------------------- -----------------------------------
  AI provider                         Retry terbatas/fallback; core CRUD
                                      tetap tersedia.

  Redis cache                         Cache bypass; baca MySQL.

  Redis queue                         Tolak/queue-later secara eksplisit;
                                      jangan mengaku job diterima jika
                                      belum durable.

  WebSocket                           REST tetap berjalan; client
                                      reconnect dan sync.

  Storage                             Upload/download gagal aman;
                                      metadata tidak boleh menunjuk file
                                      yang belum tersimpan.

  MySQL                               Readiness gagal; jangan menerima
                                      mutation yang tidak dapat
                                      dipersist.

  Worker                              API tetap hidup; job tertunda
                                      ditampilkan sebagai pending/failed
                                      dan dapat di-retry.
  -----------------------------------------------------------------------

## 10. Anti-pattern yang dilarang

-   Microservices untuk setiap divisi sejak awal.
-   Menjalankan semua proses AI/transcription di endpoint synchronous.
-   Query database langsung dari route.
-   Menaruh semua permission hanya di Flutter.
-   Cache seluruh response proyek tanpa key berisi
    user/project/permission scope.
-   Menaruh file upload di folder static/public.
-   Membuat API provider call dari Flutter.
-   Membuka port MySQL ke internet.
-   Menambah worker tanpa menghitung RAM dan DB connection pool.
-   Menjalankan migration otomatis tanpa kontrol pada setiap startup
    replica.
