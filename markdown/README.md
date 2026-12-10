# AIEM Backend Documentation

**All In Event Management (AIEM)** --- *One Workspace for Every Event
Team*

Dokumentasi teknis backend AIEM untuk aplikasi Android berbasis
Flutter/Dart.

  -----------------------------------------------------------------------
  Komponen                            Keputusan
  ----------------------------------- -----------------------------------
  Client                              Flutter + Dart

  Backend API                         FastAPI + Python

  Database                            MySQL 8.x

  Deployment                          VPS, Docker, Docker Compose

  AI Gateway                          Modul internal FastAPI

  File storage                        Private object/file storage, bukan
                                      direktori publik aplikasi

  Realtime                            WebSocket; Redis Pub/Sub saat
                                      multi-worker/multi-instance

  Background processing               Worker terpisah untuk pekerjaan
                                      berat

  API style                           REST `/api/v1`, JSON, OpenAPI

  Arsitektur                          Modular monolith terlebih dahulu
  -----------------------------------------------------------------------

> **Dokumen ini menetapkan FastAPI + MySQL di VPS sebagai arsitektur
> backend AIEM.** Keputusan ini menggantikan rancangan backend lama yang
> menyebut Supabase, PostgreSQL, Supabase RLS, Supabase Storage,
> Supabase Realtime, dan Supabase Edge Functions. Fitur serta aturan
> produk AIEM tetap dipertahankan kecuali dinyatakan sebagai keputusan
> teknis yang perlu dikunci.

## Daftar dokumen

1.  [REQUIREMENT.md](REQUIREMENT.md) --- kebutuhan fungsional dan
    nonfungsional backend.
2.  [ARCHITECTURE.md](ARCHITECTURE.md) --- arsitektur sistem, komponen,
    alur, dan batas tanggung jawab.
3.  [API-CONTRACT.md](API-CONTRACT.md) --- kontrak REST API, format
    request/response, error, pagination, dan WebSocket.
4.  [DATABASE.md](DATABASE.md) --- rancangan domain MySQL, relasi, kolom
    standar, indeks, dan transaksi.
5.  [SECURITY.md](SECURITY.md) --- autentikasi, otorisasi, isolasi
    proyek, keamanan data, file, dan threat model.
6.  [AI-ARCHITECTURE.md](AI-ARCHITECTURE.md) --- AI Gateway, konteks
    tertutup, provider, validasi, fallback, dan human review.
7.  [PERFORMANCE-SCALABILITY.md](PERFORMANCE-SCALABILITY.md) --- target
    performa, caching, connection pool, query, concurrency, dan batas
    sumber daya VPS.
8.  [DEPLOYMENT-VPS.md](DEPLOYMENT-VPS.md) --- Docker, Nginx, TLS,
    backup, environment, dan deployment aman.
9.  [OBSERVABILITY-RUNBOOK.md](OBSERVABILITY-RUNBOOK.md) --- logging,
    metrics, alerting, incident response, dan pemeliharaan.
10. [TESTING.md](TESTING.md) --- strategi unit, integration, security,
    load, dan acceptance testing.
11. [IMPLEMENTATION-PLAN.md](IMPLEMENTATION-PLAN.md) --- urutan
    implementasi backend dan deliverable.
12. [DECISIONS-AND-OPEN-ITEMS.md](DECISIONS-AND-OPEN-ITEMS.md) ---
    keputusan tetap, asumsi, dan hal yang harus dikunci.

## Prinsip desain

-   **Security first:** semua akses data diperiksa di backend, bukan
    hanya dengan menyembunyikan UI Flutter.
-   **Project isolation:** seluruh operasi data proyek wajib dibatasi
    oleh membership, role, divisi, modul, dan izin pengguna.
-   **Modular monolith:** satu aplikasi FastAPI dengan modul domain
    terpisah; jangan memecah microservices sebelum ada kebutuhan dan
    kapasitas operasional.
-   **Database as source of truth:** MySQL menyimpan keadaan bisnis yang
    sah. Cache, queue, dan WebSocket bukan sumber kebenaran.
-   **Deterministic business logic:** uang, saldo, progress, stok,
    timer, delta rundown, dan kuantitas dihitung oleh kode
    backend/database, bukan AI.
-   **AI is bounded:** AI hanya membantu pekerjaan internal AIEM dan
    hanya menerima konteks yang diizinkan.
-   **Human approval:** keluaran AI tidak otomatis menjadi keputusan
    final.
-   **Resource-aware:** pekerjaan berat dijalankan asynchronous; request
    API tidak boleh menahan worker terlalu lama.
-   **Fail safely:** kegagalan AI, Redis, storage, atau koneksi tidak
    boleh menyebabkan kebocoran data atau merusak konsistensi transaksi.

## Ruang lingkup produk yang dipertahankan

AIEM adalah alat kerja internal kepanitiaan, bukan sistem penjualan
tiket, registrasi peserta publik, atau media sosial acara. Backend
mendukung multi-project, template/custom division, undangan berjenjang,
empat role utama, modul divisi, tugas, rapat, dokumen, keuangan,
blueprint, logistik, rundown, Pubdok, Medis, Keamanan, chat, arsip, dan
AI kontekstual.

## Status dokumen

Dokumen ini adalah baseline rancangan teknis. Detail yang belum
dipastikan diberi label **TBD** dan harus diputuskan sebelum modul
terkait dinyatakan production-ready. Jangan mengarang API vendor, model
ID, atau konfigurasi VPS yang belum diuji.
