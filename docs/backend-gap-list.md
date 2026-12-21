# Daftar Kebutuhan Backend AIEM

Dokumen ini membandingkan fitur yang sudah ada di aplikasi Flutter (`lib/controllers/*`, masih
**simulasi lokal**) dengan endpoint FastAPI di `backend/` (`/api/v1`, cabang `origin/feat/backend`).
Semua fitur frontend **dipertahankan**; item di bawah adalah pekerjaan backend yang perlu dibuat
agar fitur tersebut bisa tersambung ke server.

Prioritas: **P1** = memblokir integrasi fitur inti · **P2** = fitur yang sudah tampil di UI ·
**P3** = penyempurnaan.

## 1. Endpoint yang belum ada

| # | Fitur di aplikasi (controller → aksi) | Yang perlu dibuat di backend | Prioritas |
|---|---|---|---|
| 1 | Komunikasi → tombol "Tandai ditangani" siaran darurat (`comms.resolveEmergency`) | `POST /projects/{id}/security/emergency-broadcasts/{broadcast_id}/resolve`. Kolom `resolved_by`/`resolved_at` sudah ada di model, endpoint & event WebSocket-nya belum. | P1 |
| 2 | Keuangan → reimbursement "Sudah dibayar" (`finance.markPaid`) | Status `paid` + `POST /reimbursements/{id}/mark-paid` (otomatis mencatat transaksi pengeluaran di buku kas). Saat ini alur hanya review → verify / reject. | P1 |
| 3 | Keuangan → RAB per pos: setujui/tolak satu item (`finance.setBudgetStatus`) | Status per item anggaran + `PATCH /budgets/{budget_id}/items/{item_id}` (status, catatan). Saat ini hanya approve per anggaran. | P2 |
| 4 | Undangan → dialog konfirmasi sebelum join (`auth.findInviteByToken`) | `GET /invitations/{token}/preview` (nama proyek, divisi, peran, kedaluwarsa) tanpa langsung menerima. Saat ini hanya `POST /invitations/accept`. | P1 |
| 5 | Brankas Dokumen → tingkat akses "Koordinator+" dan "Terbatas" | Perluas `visibility` di `files`/`documents` dari `all_committee`/`division_only` menjadi + `coordinator_up` + `restricted`, dan terapkan di query `GET /documents`. | P1 |
| 6 | Brankas Dokumen → unggah dengan kategori Surat/Catatan Rapat/Tata Tertib/Laporan/Keuangan/Sertifikat | Validasi enum kategori di `POST /files/upload` (sekarang string bebas) agar filter di aplikasi konsisten. | P3 |
| 7 | Pubdok → tambah shot manual (`pubdok.addShot`) | `POST /pubdok/shot-list`. Saat ini hanya `generate-from-rundown` + `PATCH`. | P2 |
| 8 | Pubdok → isi tautan hasil publikasi (`pubdok.setPublishedLink`) | `PATCH /pubdok/publications/{id}` (status terbit, tautan). Saat ini hanya GET/POST. | P2 |
| 9 | Pubdok → Caption AI: simpan draf, edit, setujui (`addCaptionDraft`, `updateCaption`, `approveCaption`) | Tabel `caption_drafts` + `GET/POST /pubdok/captions`, `PATCH /pubdok/captions/{id}`, `POST /pubdok/captions/{id}/approve`. AI `pubdok/copy-draft` sudah ada, tetapi hasilnya belum bisa disimpan. | P2 |
| 10 | Rundown → "Reset gladi" (`rundown.resetRehearsal`) | `POST /rundown/reset` (khusus mode simulasi/gladi): kosongkan `actual_start_at`/`actual_end_at`/`delta_sec`, dan catat ke change-log. | P3 |
| 11 | Beranda → Audit log untuk Ketua/Koorlap (`auth.recordAudit` + daftar audit) | `GET /projects/{id}/audit-logs` (paginasi, filter aksi/aktor). Model & service audit sudah ada, endpoint baca belum. | P2 |
| 12 | Komunikasi → badge belum dibaca per ruang | `last_read_at` per anggota per ruang + `POST /communications/rooms/{room_id}/read` dan `unread_count` di `GET /rooms`. | P3 |

## 2. Integrasi aplikasi ↔ backend (sisi Flutter, belum dikerjakan)

1. **Konfigurasi API masih Supabase.** `lib/config/api_config.dart` membaca `SUPABASE_URL`,
   `SUPABASE_ANON_KEY` dan `AI_GATEWAY_URL` (Edge Function). Backend sebenarnya FastAPI, jadi perlu
   diganti dengan `API_BASE_URL` (`https://<vps>/api/v1`) dan `WS_URL`.
2. **Autentikasi JWT.** Ganti login simulasi dengan `POST /auth/google` / `POST /auth/login`, simpan
   access/refresh token di secure storage, refresh otomatis lewat `POST /auth/refresh`.
3. **Lapisan repository HTTP.** Controller saat ini memegang data dummy di memori. Tambahkan
   repository per modul (tasks, rundown, finance, pubdok, documents, chat, security) dan
   pertahankan simulasi lokal sebagai fallback offline / Mode Simulasi.
4. **AI Gateway.** `ai_gateway_controller` memanggil satu URL Edge Function; arahkan ke
   `POST /projects/{id}/ai/assistant/query` dan `/ai/pubdok/copy-draft`, tampilkan `quota` dan status
   job (`GET /ai/jobs/{job_id}`) untuk operasi yang butuh review manusia.
5. **WebSocket** (`/api/v1/ws/projects/{project_id}`) untuk chat, siaran darurat dan status rundown live.

## 3. Catatan kesesuaian dengan job desk

- Job desk menyebut **PostgreSQL, Supabase RLS dan Supabase Edge Functions**, sedangkan kode
  backend memakai **FastAPI + MySQL 8 + SQLAlchemy + Alembic**. Otorisasi dilakukan di service
  layer (permission per peran), bukan RLS; AI Gateway berupa modul FastAPI, bukan Edge Function.
  Arsitektur ini sesuai dengan DESIGN-2.md, tetapi ERD/dokumentasi job desk perlu disamakan.
- Provider AI **Groq, Gemini, Jev AI, OpenRouter** sudah ada beserta fallback primer → cadangan.
- **Transkripsi rapat & notulensi AI belum ada.** Registry AI v1.1 sengaja tidak memuat
  `meeting.transcribe` / `meeting.minutes_draft`, dan upload audio dibatasi. Notulen saat ini
  berbasis template manual (`meeting-notes`). Ini perlu: upload audio, job transkripsi
  asinkron (worker), draf notulen + action item, dan review manusia sebelum publish.
- **AI analisis & rekomendasi operasional** baru tersedia untuk anggaran, P3K, blueprint dan
  narasi evaluasi. Belum ada rekomendasi untuk progres tugas/risiko deadline di Beranda.
