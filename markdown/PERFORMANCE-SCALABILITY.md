# Performance, Caching & Scalability

## 1. Performance philosophy

Optimasi berdasarkan profiling, bukan menambahkan Redis, worker, atau
index tanpa alasan. Target utama adalah menjaga API responsif dan VPS
tetap stabil ketika beberapa proses berjalan bersamaan.

## 2. Initial SLO targets

Target awal untuk diuji pada staging dengan spesifikasi VPS dan dataset
representatif:

  Operation                                                         Target p95
  ----------------------- ----------------------------------------------------
  Health/readiness                                                   \< 100 ms
  Simple read endpoint                                               \< 300 ms
  CRUD ringan                                                        \< 500 ms
  Dashboard summary                                                  \< 800 ms
  Complex filtered list                                                 \< 1 s
  Job submission                                                     \< 500 ms
  AI completion                                   Async; return job ID quickly
  File upload               Depends on size/network; stream and enforce limits

P95 dihitung pada server-side request duration dan tidak termasuk waktu
pengguna melihat UI. Jangan menjadikan angka ini klaim sebelum load
test.

## 3. Database performance

-   Gunakan async driver SQLAlchemy yang kompatibel (mis. `asyncmy`)
    atau sync SQLAlchemy dengan worker model yang dipahami; jangan
    mencampur sync blocking call di async endpoint.
-   Gunakan connection pool bounded.
-   Pool total dari semua API/worker replica tidak boleh melebihi batas
    koneksi MySQL.
-   Hindari N+1; gunakan eager loading terukur.
-   Select hanya kolom yang diperlukan.
-   Pagination untuk semua collection.
-   Query filter dan sort harus memanfaatkan index yang sesuai.
-   Gunakan `EXPLAIN ANALYZE` pada query dashboard, tasks, finance,
    rundown, chat, dan audit.
-   Hindari `COUNT(*)` mahal berulang pada dataset besar;
    cache/approximate hanya jika UI dapat menerima.
-   Jangan melakukan query per item di loop.
-   Jangan menyimpan transaksi panjang sambil memanggil provider
    eksternal.
-   Archive data lama bila volume benar-benar memerlukan; jangan
    premature partitioning.

## 4. Connection pool budgeting

Hitung total koneksi potensial:

`API replicas × API workers × pool_size + overflow + worker pools + admin reserve`

Contoh ilustratif (bukan angka wajib): - 1 API container - 2 Uvicorn
workers - pool_size 5 per worker - max_overflow 2 per worker - 1 worker
process dengan pool kecil

Koneksi maksimum kira-kira `2 × (5+2) + worker_pool`. Pastikan MySQL
`max_connections` memiliki ruang untuk admin/monitoring dan tidak
terlalu tinggi dibanding RAM.

Jangan mengatur `pool_size=50` hanya agar "cepat"; koneksi berlebih
dapat menghabiskan RAM dan memperburuk latency.

## 5. Caching strategy

### 5.1 Cache candidates

-   Project template/reference data.
-   Static feature/module catalog.
-   Read-heavy project metadata dengan invalidation yang jelas.
-   Dashboard aggregates dengan TTL pendek jika konsistensi eventual
    dapat diterima.
-   AI operation metadata/model capability.

### 5.2 Never cache (default)

-   Authorization decisions tanpa revalidation.
-   Restricted incident/medical/finance response.
-   User-specific data tanpa key scope lengkap.
-   Token, password, secret.
-   Mutable transaction state yang butuh konsistensi kuat.
-   Response yang mengandung private file URL jangka panjang.

### 5.3 Cache key design

Cache key wajib mencakup: - environment/version - project ID - user ID
atau permission scope jika output personalized - resource/version -
filter/sort/page bila relevan

Jangan gunakan `project:{id}:dashboard` untuk data yang berbeda menurut
hak akses user kecuali dashboard benar-benar sama bagi semua role.

### 5.4 TTL and invalidation

-   TTL pendek untuk data yang sering berubah.
-   Invalidate setelah successful commit.
-   Gunakan version/event invalidation bila memungkinkan.
-   Cache miss/failure harus fallback ke MySQL.
-   Jangan menganggap Redis durable.
-   Cache stampede dicegah dengan request coalescing/single-flight atau
    short lock yang bounded.
-   Tambahkan jitter pada TTL untuk menghindari expiry serentak.

### 5.5 MVP choice

Mulai tanpa Redis cache bila beban masih rendah. Tambahkan Redis setelah
metrik menunjukkan query/latency yang perlu di-cache. Redis tetap dapat
dipakai lebih awal sebagai job broker/PubSub jika fitur
asynchronous/realtime membutuhkannya.

## 6. Async and background work

Pekerjaan asynchronous: - Transcription dan AI minutes. - Large
exports/imports. - Report generation. - File processing. - Notification
fan-out. - Scheduled cleanup.

Aturan: - API hanya validasi, persist job intent, dan return
`202 Accepted`. - Job status disimpan dan dapat di-query. - Worker
concurrency dibatasi. - Job idempotent. - Retry hanya untuk transient
error. - Dead-letter/failed state terlihat. - Job timeout dan maximum
attempts ditentukan per type. - Worker tidak boleh memproses audio/file
tak terbatas ke RAM; gunakan streaming/temp file bounded. - Pisahkan
CPU-heavy process bila profiling menunjukkan event loop blocking.

## 7. VPS resource protection

-   Tetapkan Docker memory/CPU limits setelah mengetahui kapasitas VPS.
-   Sisakan RAM untuk OS, filesystem cache, MySQL buffer pool, Docker
    daemon, dan emergency headroom.
-   Jangan set MySQL buffer pool mendekati total RAM VPS.
-   Batasi API workers berdasarkan RAM per worker.
-   Batasi AI concurrency karena request provider dan payload dapat
    menahan memory.
-   Batasi upload size dan concurrent uploads.
-   Gunakan Nginx request body/timeouts.
-   Gunakan log rotation.
-   Monitor disk usage, inode, memory, swap, CPU, load average, DB
    connections, slow queries.
-   Jangan menjalankan build image besar di VPS kecil jika dapat build
    di CI/local dan pull image.
-   Jangan jalankan benchmark/load test berat di production.
-   Hindari cron job overlap.

## 8. Scalability path

### Stage 1 --- Single VPS

-   Nginx
-   FastAPI
-   MySQL
-   Private storage
-   Worker ringan
-   Redis hanya bila dibutuhkan

### Stage 2 --- Higher concurrency

-   Redis queue/PubSub.
-   API stateless, multiple workers.
-   Worker pool terpisah.
-   Connection pool budget.
-   DB query optimization.
-   External object storage bila disk VPS menjadi bottleneck.

### Stage 3 --- Multi-node

-   Load balancer.
-   Multiple API instances.
-   Redis shared.
-   Worker autoscaling/manual scaling.
-   Managed/replicated MySQL strategy.
-   Shared object storage.
-   Centralized logs/metrics.

Jangan melompat ke Stage 3 tanpa data beban dan kemampuan operasional.

## 9. Load testing

Simulasikan: - Concurrent login. - Dashboard + tasks list. - Chat
send/read. - Rundown live update. - Concurrent uploads. - AI job
submissions. - Finance reads/writes. - Project switching. - WebSocket
reconnect storm.

Ukur p50/p95/p99, error rate, throughput, CPU, RAM, DB connections, slow
queries, queue depth, job duration, and disk I/O.

## 10. Performance regression gates

Sebelum release: - Query utama tidak mengalami full table scan tanpa
alasan. - Tidak ada N+1 query pada dashboard/list. - No unbounded
response payload. - No synchronous long AI request. - DB pool bounded. -
Worker concurrency bounded. - Cache invalidation tests lulus. - Load
test tidak menyebabkan OOM/restart loop.
