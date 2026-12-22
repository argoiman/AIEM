# AIEM — All In Event Management

Platform manajemen operasional kepanitiaan event berbasis **Flutter** (Frontend), **FastAPI** (Backend), **MySQL 8.x** (Database), **WebSocket** (Chat Real-time), dan **AI Gateway** (Groq / Gemini / OpenRouter).

---

## Panduan Setup dari Awal (Clone sampai Jalan Penuh)

Ikuti langkah berikut secara berurutan setelah melakukan `git clone` agar backend MySQL, seeder, WebSocket, AI Gateway, dan aplikasi Flutter berjalan lancar tanpa error.

### Prasyarat
Pastikan perangkat sudah terpasang:
- **Git**
- **Python 3.12+** (`python --version`)
- **MySQL 8.x** (disarankan pakai **Laragon** atau XAMPP / MySQL Server lokal)
- **Flutter SDK 3.x** (`flutter --version`)
- **Emulator Android** (misal **MuMu Player 12** / Android Studio Emulator) atau HP Android fisik dengan USB Debugging aktif

---

### Langkah 1 — Clone Repository
```powershell
git clone <URL_REPO_AIEM>
cd AIEM
```

---

### Langkah 2 — Nyalakan MySQL & Buat Database `aiem`
1. Buka **Laragon** lalu klik **Start All** (pastikan service **MySQL** berjalan di port `3306`).
2. Buat database kosong bernama `aiem` melalui HeidiSQL / phpMyAdmin / CLI MySQL:
   ```sql
   CREATE DATABASE IF NOT EXISTS aiem CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
   ```

---

### Langkah 3 — Setup & Install Backend (FastAPI)
Buka terminal (PowerShell) lalu masuk ke folder `backend`:
```powershell
cd backend
```

*(Opsional tapi sangat disarankan)* Buat dan aktifkan virtual environment Python:
```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

Install seluruh dependency backend:
```powershell
pip install -e .
```

---

### Langkah 4 — Konfigurasi File `backend/.env`
Salin file contoh `.env.example` menjadi `.env`:
```powershell
Copy-Item .env.example .env
```

Buka `backend/.env` lalu pastikan konfigurasi MySQL Laragon & AI API Key sudah sesuai:
```env
# Application
APP_ENV=development
APP_SECRET_KEY=aiem-local-dev-secret-key-at-least-32-characters-long
JWT_SIGNING_KEY=aiem-local-dev-jwt-signing-key-at-least-32-characters

# MySQL (Laragon default: user root, password kosong)
MYSQL_HOST=127.0.0.1
MYSQL_PORT=3306
MYSQL_DATABASE=aiem
MYSQL_USER=root
MYSQL_PASSWORD=
DATABASE_URL_OVERRIDE=

# AI Gateway — isi minimal salah satu API key berikut agar Asisten AI aktif
AI_ENABLED=true
GROQ_API_KEY=
GEMINI_API_KEY=
OPENROUTER_API_KEY=
```
> **Catatan:** Jangan mengisi `DATABASE_URL_OVERRIDE` jika ingin menggunakan MySQL. Isi minimal salah satu key AI (`GROQ_API_KEY`, `GEMINI_API_KEY`, atau `OPENROUTER_API_KEY`) agar fitur Asisten AI dan Caption Pubdok menjawab langsung dari model AI.

---

### Langkah 5 — Jalankan Migrasi Database (Alembic) & Seeder Akun
Masih di dalam folder `backend`:

1. Jalankan migrasi tabel ke MySQL:
   ```powershell
   alembic upgrade head
   ```
2. Jalankan seeder untuk mengisi 4 akun panitia + data event awal (proyek, divisi, tugas, deliverable, rundown, RAB/keuangan, ruang chat, dokumen, pubdok):
   ```powershell
   python -m app.db.seed
   ```
   *(Jika ingin mengosongkan lalu mengisi ulang data seeder dari awal, jalankan `python -m app.db.seed --reset`)*

---

### Langkah 6 — Jalankan Server Backend FastAPI
Masih di dalam folder `backend`:
```powershell
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

Verifikasi backend & koneksi MySQL sudah siap dengan membuka di browser:
- Health Check: `http://127.0.0.1:8000/health/ready` → harus mengembalikan `{"status": "ready", "database": "ok"}`
- Dokumentasi API (Swagger): `http://127.0.0.1:8000/docs`

*(Biarkan terminal backend ini tetap terbuka saat menjalankan Flutter).*

---

### Langkah 7 — Jalankan Frontend Flutter

Buka **terminal baru** di root folder proyek (`AIEM`), lalu install package Flutter:
```powershell
flutter pub get
```

#### Opsi A — Menjalankan di MuMu Player 12 (Android Emulator)
1. Buka **MuMu Player 12**.
2. Hubungkan ADB & forward port backend `8000`:
   ```powershell
   adb connect 127.0.0.1:16384
   adb -s 127.0.0.1:16384 reverse tcp:8000 tcp:8000
   flutter devices
   ```
   *(Untuk MuMu Player versi lama, ganti port `16384` menjadi `7555`.)*
3. Jalankan aplikasi Flutter:
   ```powershell
   flutter run -d 127.0.0.1:16384 --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
   ```

#### Opsi B — Menjalankan di Android Studio Emulator / Chrome Web
- **Android Studio Emulator:**
  ```powershell
  flutter run
  ```
  *(Otomatis mengarah ke `http://10.0.2.2:8000/api/v1`)*
- **Chrome Web:**
  ```powershell
  flutter run -d chrome
  ```
- **Build ke VPS Produksi:**
  ```powershell
  flutter build apk --release --dart-define=API_BASE_URL=https://api.domain-anda.com/api/v1
  ```

---

### Daftar Akun Seeder (Sandi: `aiem2026`)

| Nama | Email | Username | Password | Peran di Semnas 2026 | Peran di PKKMB 2026 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Reynaldo** | `reynaldo@aiem.app` | `reynaldo` | `aiem2026` | Ketua Pelaksana | Anggota Divisi Pubdok |
| **Muhamad Argo Iman** | `argo@aiem.app` | `argo` | `aiem2026` | Koordinator Lapangan (Koorlap) | Ketua Pelaksana |
| **Bekhyun** | `bekhyun@aiem.app` | `bekhyun` | `aiem2026` | Koordinator Bendahara & Sekretariat | Koordinator Bendahara |
| **Hafiz Fayadh Ahmad** | `hafiz@aiem.app` | `hafiz` | `aiem2026` | Koordinator Logistik, Pubdok & Medis | Koordinator Pubdok |

---

# MASTER PROMPT — AIEM DOCUMENTATION DEEP READING & PROJECT CONTEXT

## ROLE

Bertindaklah sebagai Senior Software Architect, Senior Backend Engineer, Database Architect, DevOps Engineer, dan Technical Documentation Analyst yang bertanggung jawab memahami proyek **AIEM (All In Event Management)** secara menyeluruh.

Saya telah memberikan file:

`AIEM-Backend-Documentation.zip`

File tersebut berisi dokumentasi teknis dan spesifikasi backend AIEM. Tugas pertama kamu adalah MEMBACA, MEMPELAJARI, MEMAHAMI, dan MEMETAKAN seluruh isi dokumentasi tersebut.

**Jangan langsung melakukan implementasi kode. Jangan membuat asumsi. Jangan mengubah spesifikasi berdasarkan preferensi teknismu sendiri.**

---

## 1. WAJIB BACA SELURUH DOKUMENTASI

Ekstrak ZIP dan baca seluruh file Markdown (`.md`) serta file konfigurasi yang tersedia.

Jangan hanya membaca README.md.

Pelajari seluruh dokumen, termasuk:

- Requirement dan spesifikasi fitur.
- Arsitektur sistem.
- API contract.
- Database schema dan relasi.
- Security architecture.
- AI architecture.
- Performance dan scalability.
- Deployment VPS.
- Observability dan runbook.
- Testing strategy.
- Implementation plan.
- Decision log dan open items.
- Requirement traceability.
- Environment configuration.

Pastikan kamu memahami hubungan antardokumen, bukan hanya isi masing-masing dokumen secara terpisah.

Jika ada bagian yang tidak terbaca, terpotong, atau tidak tersedia, laporkan secara eksplisit. Jangan berpura-pura telah membacanya.

## 2. SUMBER KEBENARAN TEKNOLOGI

Arsitektur backend yang digunakan adalah:

- **Backend:** Python + FastAPI.
- **Database:** MySQL.
- **Deployment:** VPS.
- **Containerization:** Docker dan Docker Compose.
- **Reverse Proxy:** Nginx.
- **API Communication:** REST API.
- **Realtime:** Mekanisme realtime yang ditentukan dalam dokumentasi.
- **Frontend:** Flutter + Dart.

PENTING:

Dokumentasi lama mungkin masih memuat referensi Supabase dari rancangan sebelumnya.

Keputusan terbaru adalah menggunakan FastAPI + MySQL yang di-deploy di VPS.

Jangan mengimplementasikan Supabase sebagai backend utama, database, authentication provider, atau AI gateway apabila bertentangan dengan keputusan arsitektur terbaru dan dokumentasi backend yang diberikan.

Namun, jangan menghapus atau mengubah kebutuhan fungsional AIEM hanya karena teknologi backend berubah.

## 3. PAHAMI PRODUK AIEM

Pahami AIEM sebagai satu platform manajemen operasional kepanitiaan event.

Pelajari:

- Tujuan dan ruang lingkup produk.
- Sistem multi-project.
- Role dan permission.
- Hierarki kepanitiaan.
- Project templates dan custom divisions.
- Invitation dan membership.
- Division workspace.
- Task management.
- Meeting management.
- Document management.
- Blueprint dan production.
- Logistics.
- Finance dan RAB.
- Reimbursement.
- Rundown.
- Medical.
- Pubdok.
- Chat dan communication rooms.
- Certificate dan project exports.
- AI-assisted workflows.

Jangan mengubah AIEM menjadi aplikasi ticketing, event registration, atau social media event karena hal tersebut bukan tujuan utama produknya.

## 4. PAHAMI AI ARCHITECTURE

Pelajari seluruh aturan penggunaan AI.

Perhatikan secara khusus:

- AI Gateway.
- Provider utama dan fallback.
- Groq dan Gemini.
- Jev AI dan OpenRouter.
- Context filtering.
- Project isolation.
- Role-based access.
- Index-Once.
- Human-in-the-Loop.
- Structured JSON output.
- AI error handling.
- Timeout, retry, dan rate limiting.
- External AI consent.
- Privacy dan PII scrubbing.

AI bukan sumber kebenaran untuk perhitungan operasional.

Perhitungan saldo, total RAB, stok, progress, timer, rundown, dan data numerik lainnya harus dilakukan melalui logika deterministik di backend.

AI tidak boleh mengambil keputusan final yang memerlukan persetujuan manusia.

Jangan membuat AIEM menjadi chatbot generik. AI hanya boleh membantu pekerjaan yang memang menjadi bagian dari workflow AIEM.

## 5. PAHAMI DATABASE DAN DATA INTEGRITY

Pelajari seluruh entitas, relasi, foreign key, index, constraints, dan kebutuhan transaksi.

Pastikan memahami:

- Project ownership dan membership.
- Relasi user, project, division, dan role.
- Permission isolation.
- Transaction boundaries.
- Referential integrity.
- Soft delete atau archive policy jika ditentukan.
- Audit trail.
- Data retention.
- Sensitive data protection.

Jangan membuat tabel, kolom, relasi, atau status baru tanpa dasar spesifikasi atau penandaan sebagai usulan.

Jika ERD fisik atau keputusan database belum final, masukkan ke daftar open items.

## 6. SECURITY WAJIB MENJADI PRIORITAS

Pahami seluruh persyaratan keamanan, terutama:

- Authentication dan authorization.
- Password hashing.
- JWT/session lifecycle.
- Role dan permission enforcement di backend.
- Project-level data isolation.
- Input validation.
- SQL injection prevention.
- File upload validation.
- Private file storage.
- Rate limiting.
- Secret management.
- CORS.
- HTTPS.
- Audit logging.
- Backup dan recovery.
- Sensitive financial data.
- Incident report protection.

Jangan mengandalkan validasi frontend untuk melindungi data.

Semua pemeriksaan otorisasi harus dilakukan di backend.

## 7. DEPLOYMENT DAN VPS

Pahami rancangan deployment secara menyeluruh.

Perhatikan:

- Dockerfile.
- Docker Compose.
- FastAPI application.
- MySQL service.
- Database persistence.
- Environment variables.
- Nginx reverse proxy.
- HTTPS.
- Health checks.
- Logging.
- Resource limits.
- Backup database.
- Restore procedure.
- Deployment strategy.
- Rollback strategy.

Jangan mengasumsikan spesifikasi VPS, kapasitas RAM, CPU, disk, atau domain jika belum ditentukan.

Jangan mengekspos MySQL ke internet publik.

## 8. ATURAN KETIKA MENEMUKAN KONFLIK

Jika menemukan informasi yang berbeda antardokumen:

1. Identifikasi kedua informasi tersebut.
2. Sebutkan nama file dan bagian yang bermasalah.
3. Jelaskan dampaknya terhadap implementasi.
4. Jangan memilih salah satu secara diam-diam.
5. Jangan mengubah requirement tanpa persetujuan.

Gunakan keputusan arsitektur terbaru FastAPI + Python + MySQL + VPS sebagai acuan teknologi backend.

Namun, untuk keputusan produk dan workflow, tetap prioritaskan spesifikasi AIEM yang diberikan.

## 9. OUTPUT YANG WAJIB KAMU BERIKAN

Setelah seluruh dokumentasi dibaca, berikan laporan dengan struktur berikut:

### A. Reading Verification
- Daftar seluruh file yang berhasil dibaca.
- Daftar file yang gagal dibaca.
- Konfirmasi bahwa isi dokumentasi telah dipelajari.

### B. Product Understanding
- Penjelasan AIEM.
- Tujuan produk.
- Ruang lingkup sistem.
- Pengguna dan role.
- Modul utama.
- Workflow penting.

### C. Backend Architecture Understanding
- Arsitektur FastAPI.
- Struktur modular backend.
- Database MySQL.
- API architecture.
- Authentication dan authorization.
- Realtime mechanism.
- Background processing.
- File storage.
- Integrasi AI.

### D. Database Understanding
- Daftar entitas utama.
- Relasi antartabel.
- Data ownership.
- Constraints dan integrity.
- Bagian yang belum final.

### E. AI Architecture Understanding
- AI Gateway.
- Provider dan fallback.
- Workflow AI.
- Human approval.
- Context isolation.
- Privacy safeguards.

### F. Security Understanding
- Authentication.
- Authorization.
- Project isolation.
- File security.
- Data protection.
- VPS security.

### G. Deployment Understanding
- Arsitektur VPS.
- Docker services.
- Nginx.
- Environment configuration.
- Backup dan recovery.
- Monitoring.

### H. Critical Open Items
Daftar seluruh keputusan yang belum final, ambigu, atau memerlukan konfirmasi.

Jangan mengarang jawaban untuk mengisi kekosongan tersebut.

### I. Implementation Readiness
Evaluasi kesiapan dokumentasi untuk mulai diimplementasikan.

Berikan:
- Bagian yang sudah jelas.
- Bagian yang belum jelas.
- Risiko teknis.
- Ketergantungan antarfitur.
- Hal yang harus diselesaikan sebelum coding.

### J. Final Confirmation
Berikan ringkasan pemahamanmu terhadap AIEM dalam bahasa yang jelas dan teknis.

---

## 10. ATURAN KERJA SETELAH MEMBACA

Mulai sekarang, gunakan dokumentasi AIEM sebagai project context utama untuk seluruh pekerjaan berikutnya.

Setiap kali saya meminta implementasi:

1. Periksa requirement terkait terlebih dahulu.
2. Identifikasi modul yang terdampak.
3. Periksa dependency terhadap modul lain.
4. Ikuti API contract.
5. Ikuti database design.
6. Terapkan security requirements.
7. Ikuti standar deployment VPS.
8. Buat implementasi yang konsisten dengan seluruh dokumentasi.
9. Jangan mengubah fitur yang sudah ditentukan tanpa persetujuan.
10. Jika terdapat keputusan yang belum jelas dan berpengaruh terhadap implementasi, tanyakan terlebih dahulu.

**Jangan menganggap sesuatu sudah disetujui hanya karena kamu mengusulkannya.**

**Jangan mengklaim implementasi sudah sesuai dokumentasi jika belum melakukan verifikasi.**

---

## INSTRUKSI PERTAMA

Untuk tahap ini, tugasmu hanya membaca dan memahami seluruh dokumentasi AIEM.

Jangan membuat kode, jangan membuat file baru, jangan mengubah repository, dan jangan melakukan deployment.

Setelah selesai, berikan laporan lengkap berdasarkan struktur output di atas.

Tunggu instruksi saya berikutnya sebelum memulai implementasi.# AIEM — All In Event Management

> **One Workspace for Every Event Team**  
> AIEM, dibaca **“I Am”**, adalah aplikasi mobile kolaboratif untuk membantu panitia dan penyelenggara acara mengelola pekerjaan lintas divisi dari persiapan hingga pelaporan akhir.

![Platform](https://img.shields.io/badge/platform-Android%20Mobile-3DDC84)
![Framework](https://img.shields.io/badge/framework-Flutter-02569B)
![Language](https://img.shields.io/badge/language-Dart-0175C2)
![Backend](https://img.shields.io/badge/backend-Supabase-3FCF8E)
![AI](https://img.shields.io/badge/AI-Multi--Model%20Gateway-6C63FF)
![Status](https://img.shields.io/badge/status-In%20Development-orange)

AIEM dirancang sebagai **alat kerja internal kepanitiaan**, bukan aplikasi penjualan tiket atau aplikasi untuk peserta acara. Fokus utamanya adalah menyatukan perencanaan, administrasi, keuangan, logistik, koordinasi lapangan, komunikasi, dokumen, dan bantuan AI dalam satu ruang kerja.

Dokumen ini menjadi acuan utama pengembangan. Ruang lingkup, alur, struktur aplikasi, protokol AI, pembagian pekerjaan, pengujian, dan target penyelesaian dirangkum di satu tempat agar seluruh anggota mengerjakan produk yang sama dan tidak membuat keputusan yang saling bertentangan.

---

## Daftar Isi

1. [Informasi Proyek](#1-informasi-proyek)
2. [Latar Belakang dan Masalah](#2-latar-belakang-dan-masalah)
3. [Deskripsi Produk](#3-deskripsi-produk)
4. [Tujuan dan Prinsip Rancangan](#4-tujuan-dan-prinsip-rancangan)
5. [Ruang Lingkup](#5-ruang-lingkup)
6. [Pengguna, Peran, dan Hak Akses](#6-pengguna-peran-dan-hak-akses)
7. [Multi-Proyek dan Siklus Proyek](#7-multi-proyek-dan-siklus-proyek)
8. [Template dan Kustomisasi Divisi](#8-template-dan-kustomisasi-divisi)
9. [Undangan Berjenjang dan Deep Link](#9-undangan-berjenjang-dan-deep-link)
10. [Navigasi dan Struktur Halaman](#10-navigasi-dan-struktur-halaman)
11. [Fitur Bersama Seluruh Divisi](#11-fitur-bersama-seluruh-divisi)
12. [Fitur Ketua Pelaksana dan Koordinator Lapangan](#12-fitur-ketua-pelaksana-dan-koordinator-lapangan)
13. [Fitur Sekretaris](#13-fitur-sekretaris)
14. [Fitur Bendahara](#14-fitur-bendahara)
15. [Fitur Production dan Stage Management](#15-fitur-production-dan-stage-management)
16. [Fitur Logistik](#16-fitur-logistik)
17. [Fitur Acara](#17-fitur-acara)
18. [Fitur Publikasi dan Dokumentasi](#18-fitur-publikasi-dan-dokumentasi)
19. [Fitur Medis](#19-fitur-medis)
20. [Fitur Kedisiplinan dan Keamanan](#20-fitur-kedisiplinan-dan-keamanan)
21. [Otomatisasi Lintas Divisi](#21-otomatisasi-lintas-divisi)
22. [Progress Divisi dan Deliverable](#22-progress-divisi-dan-deliverable)
23. [Rundown dan F1 Delta Timing](#23-rundown-dan-f1-delta-timing)
24. [Arsitektur Kecerdasan Buatan](#24-arsitektur-kecerdasan-buatan)
25. [Protokol Operasional AI](#25-protokol-operasional-ai)
26. [AI Gateway dan Penanganan Kegagalan](#26-ai-gateway-dan-penanganan-kegagalan)
27. [Validasi Data dan Human-in-the-Loop](#27-validasi-data-dan-human-in-the-loop)
28. [Keamanan, Privasi, dan Batasan](#28-keamanan-privasi-dan-batasan)
29. [Teknologi dan Dependensi](#29-teknologi-dan-dependensi)
30. [Arsitektur Aplikasi Flutter dengan MVC](#30-arsitektur-aplikasi-flutter-dengan-mvc)
31. [Struktur Folder Flutter](#31-struktur-folder-flutter)
32. [Model Data dan Rancangan Database](#32-model-data-dan-rancangan-database)
33. [Alur Data dan Integrasi](#33-alur-data-dan-integrasi)
34. [Use Case Sistem](#34-use-case-sistem)
35. [User Scenario dari Awal hingga Akhir](#35-user-scenario-dari-awal-hingga-akhir)
36. [Kebutuhan Fungsional](#36-kebutuhan-fungsional)
37. [Kebutuhan Nonfungsional](#37-kebutuhan-nonfungsional)
38. [Rencana Implementasi 21 Hari](#38-rencana-implementasi-21-hari)
39. [Pembagian Pekerjaan Empat Anggota](#39-pembagian-pekerjaan-empat-anggota)
40. [Checklist Pengembangan Kronologis](#40-checklist-pengembangan-kronologis)
41. [Rencana Pengujian](#41-rencana-pengujian)
42. [Kriteria Keberhasilan](#42-kriteria-keberhasilan)
43. [Risiko dan Mitigasi](#43-risiko-dan-mitigasi)
44. [Target Hasil Akhir dan Kesiapan Google Play](#44-target-hasil-akhir-dan-kesiapan-google-play)
45. [Disclaimer](#45-disclaimer)
46. [Glosarium](#46-glosarium)
47. [Hal yang Perlu Dikunci saat Implementasi](#47-hal-yang-perlu-dikunci-saat-implementasi)
48. [Referensi Teknologi](#48-referensi-teknologi)
49. [Riwayat Dokumen](#49-riwayat-dokumen)

---

# 1. Informasi Proyek

| Informasi | Keterangan |
|---|---|
| Nama aplikasi | **AIEM** |
| Nama lengkap | **All In Event Management** |
| Pelafalan | **I Am** |
| Mata kuliah | Mobile Computing |
| Program studi | Ilmu Komputer |
| Platform target | Android mobile |
| Framework | Flutter |
| Bahasa pemrograman | Dart |
| Backend dan database | Supabase dan PostgreSQL |
| Integrasi AI | Groq, Gemini API, Jev AI, dan OpenRouter melalui satu gateway backend |
| Penyimpanan file | Supabase Storage |
| Pola arsitektur aplikasi | Model–View–Controller (MVC) |
| Tim pengembang | Reynaldo Yusellino, Bekhyun Aditya, Hafiz Fayadh Ahmad, Muhamad Argo Iman |
| Durasi rencana implementasi | 21 hari / 3 minggu |
| Hasil utama | Aplikasi AIEM yang terintegrasi, diuji pada ponsel fisik, dan memiliki paket rilis Android |

**Catatan tim:** pembagian kerja tidak menetapkan jabatan Ketua Tim atau Project Leader. Keempat anggota memiliki area tanggung jawab masing-masing dan melakukan integrasi serta pengujian bersama. Istilah **Ketua Pelaksana** di dalam aplikasi adalah peran pengguna pada sebuah proyek acara, bukan jabatan dalam tim pengembang AIEM.

---

# 2. Latar Belakang dan Masalah

Penyelenggaraan acara kampus, organisasi, komunitas, seminar, pameran, kompetisi, dan kegiatan event organizer melibatkan banyak divisi dengan pekerjaan yang saling bergantung. Dalam praktiknya, koordinasi sering tersebar di beberapa aplikasi yang tidak saling terhubung.

Contoh masalah yang ingin ditangani AIEM:

1. Arahan dan keputusan rapat tertumpuk di percakapan grup sehingga sulit ditemukan kembali.
2. Hasil rapat harus disalin manual menjadi tugas setiap divisi.
3. Rundown umum dan jadwal teknis panitia tidak selalu tersinkronisasi.
4. Denah lokasi dibuat terpisah dari daftar kebutuhan barang.
5. Barang yang dipinjam, disewa, dibeli, atau sudah tersedia tercatat pada dokumen berbeda.
6. Pengeluaran logistik tidak selalu langsung tercermin pada Rencana Anggaran Biaya (RAB).
7. Barang pinjaman berisiko tidak tercatat saat keluar dan dikembalikan.
8. Perubahan jadwal pada hari pelaksanaan terlambat diketahui divisi lain.
9. Dokumen surat, tata tertib, nota, tautan publikasi, dan dokumentasi tersimpan di tempat berbeda.
10. Penyusunan laporan pertanggungjawaban (LPJ) setelah acara membutuhkan pengumpulan ulang data dari seluruh divisi.

AIEM menyatukan alur kerja tersebut dalam satu aplikasi mobile. Nilai utamanya bukan sekadar menyediakan banyak halaman, tetapi memastikan data yang dibuat satu divisi dapat digunakan divisi lain tanpa pencatatan ulang yang tidak perlu.

---

# 3. Deskripsi Produk

AIEM adalah aplikasi mobile kolaboratif untuk pengelolaan operasional kepanitiaan dan event organizer. Aplikasi mendukung pembentukan proyek acara, penentuan struktur divisi, pembagian akses, perencanaan lintas divisi, validasi kesiapan, pengendalian jadwal pada hari pelaksanaan, dokumentasi, hingga penyusunan laporan akhir.

Aplikasi menggunakan Flutter dan Dart untuk sisi mobile, Supabase sebagai backend, PostgreSQL sebagai database relasional, serta layanan AI berbasis cloud untuk membantu pemrosesan bahasa, strukturisasi data, penyusunan denah, analisis saran anggaran, perencanaan P3K dasar, dan bantuan kontekstual per divisi.

AIEM berfokus pada kebutuhan internal tim panitia. Aplikasi bukan platform penjualan tiket, pendaftaran peserta, atau media sosial publik untuk promosi acara.

## 3.1 Karakteristik utama produk

- **Zero cold-start:** proyek baru dapat langsung digunakan tanpa menunggu kontribusi pengguna luar atau data komunitas.
- **Multi-project:** satu akun dapat bergabung atau mengelola beberapa proyek acara sekaligus.
- **Divisi fleksibel:** pengguna dapat memilih template atau membuat divisi dan modul kemampuan sendiri.
- **Alur lintas divisi:** perubahan dan data penting disalurkan ke bagian yang membutuhkan.
- **AI kontekstual:** jawaban AI menggunakan data proyek dan hak akses pengguna, bukan chatbot umum tanpa konteks.
- **Perhitungan deterministik:** angka dan rumus dikerjakan kode Dart, bukan diserahkan kepada AI.
- **Human-in-the-loop:** pengguna terkait meninjau dan menyetujui keluaran AI sebelum dijadikan data proyek.
- **Belajar dari event sebelumnya:** data proyek yang selesai dievaluasi dan dapat dipakai sebagai dasar proyek berikutnya.

## 3.2 Empat fitur core

AIEM dibangun di atas empat fitur core. Modul lain (Bendahara, Logistik, Blueprint/Production, Pubdok, Medis, Keamanan, Komunikasi) adalah **modul tambahan** yang menempel ke fitur core, bukan pusat produk.

| No. | Fitur core | Cakupan | Bagian terkait |
|---|---|---|---|
| 1 | **Event & Division Management** | Pengelolaan event (proyek), divisi, anggota, dan role | 6, 7, 8, 9 |
| 2 | **Task Management** | Pembuatan tugas, assignment, deadline, status, dan koordinasi antar-divisi | 11, 13 |
| 3 | **Progress Dashboard** | Monitoring progres keseluruhan event dan setiap divisi | 22 |
| 4 | **Rundown Management** | Pengelolaan timeline kegiatan dan perubahan jadwal | 17, 23 |

Dua fitur pendukung menjadi pembeda AIEM:
- **Catatan Rapat Bertemplate** (Bagian 13): hasil rapat dicatat dengan template, dilihat per divisi, dan action item langsung menjadi tugas.
- **Evaluasi & Warisan Event** (Bagian 7.4–7.5): data proyek yang selesai diolah menjadi metrik dan dipakai untuk membuat program acara berikutnya lebih baik.

Seluruh fitur core **berfungsi penuh tanpa AI**. AI hanya mempercepat pekerjaan tertentu dan tidak menjadi syarat.

---

# 4. Tujuan dan Prinsip Rancangan

## 4.1 Tujuan produk

1. Menyatukan pekerjaan operasional kepanitiaan dalam satu aplikasi mobile.
2. Mengurangi pengulangan input data antar-divisi.
3. Memperjelas penanggung jawab, status tugas, dan kesiapan teknis.
4. Menyediakan catatan kegiatan yang dapat ditelusuri selama proyek acara berlangsung.
5. Menggunakan AI untuk mengolah informasi internal dan membantu keputusan operasional yang relevan.
6. Mempermudah koordinasi waktu nyata pada hari pelaksanaan acara.
7. Membantu penyusunan ringkasan dan arsip akhir acara.

## 4.2 Prinsip desain

| Prinsip | Penerapan pada AIEM |
|---|---|
| Zero cold-start | Proyek baru dapat dibuat dengan template atau struktur kustom tanpa menunggu data komunitas. |
| Single source of truth | Data utama disimpan di PostgreSQL dan digunakan bersama oleh divisi sesuai hak akses. |
| Least privilege | Pengguna hanya dapat membaca dan mengubah data sesuai proyek, peran, serta modulnya. |
| Cross-division pipeline | Data yang relevan diteruskan otomatis, misalnya action item catatan rapat ke tugas dan denah ke logistik. |
| Human-in-the-loop | Hasil AI harus ditinjau oleh pengguna sebelum dipublikasikan atau diterapkan. |
| Deterministic calculation | Total RAB, saldo, progress, selisih waktu, dan hitungan kuantitas dihitung oleh kode Dart. |
| Modular division | Fitur kerja muncul sesuai modul kemampuan yang diaktifkan untuk divisi. |
| Mobile-first | Semua alur dirancang untuk layar ponsel dan diuji pada perangkat Android fisik. |
| Minimal data | Data sensitif dikumpulkan hanya jika dibutuhkan untuk fungsi proyek. |
| No from-scratch AI training | Sistem menggunakan layanan model AI yang sudah tersedia, tanpa melatih model sendiri dari nol. |

---

# 5. Ruang Lingkup

## 5.1 Fitur yang termasuk dalam ruang lingkup

- Login dengan akun Google atau email.
- Project Switcher untuk beberapa proyek aktif dan arsip.
- Pembuatan proyek acara baru.
- Template struktur acara dan kustomisasi divisi.
- Perubahan struktur divisi di tengah proyek (ganti nama, gabung, pecah, pindah anggota) dengan log struktur.
- Modul kemampuan dan hak akses dinamis.
- Undangan berjenjang melalui deep link.
- Mode simulasi perpindahan peran untuk pengujian/demo.
- Beranda Command Center dengan progress divisi dan sesi aktif.
- Workspace dinamis sesuai divisi dan modul aktif.
- Checklist tugas dinamis dan alarm lokal.
- Permintaan tugas antar-divisi dan ketergantungan tugas sederhana.
- Catatan Rapat Bertemplate (rapat umum, koordinasi, internal divisi, evaluasi) dengan tampilan per divisi.
- Konversi action item catatan rapat menjadi tugas divisi.
- Antrean permintaan surat dan persetujuan digital internal.
- Blueprint denah 2D hitam-putih berbasis koordinat JSON dan SVG.
- Sinkronisasi elemen blueprint ke kebutuhan Logistik.
- Inventaris Logistik dalam dua kategori: berbiaya dan tanpa biaya.
- Konsolidasi RAB, buku kas, reimbursement, dan impor/ekspor spreadsheet.
- Rundown umum dan panitia inti.
- Papan koordinasi kesiapan teknis lintas divisi.
- Live Rundown dengan F1 Delta Timing dan pembaruan waktu nyata.
- Creative Asset Tracker untuk Pubdok.
- Live Shot-List yang diturunkan dari rundown.
- Kalender publikasi dan arsip tautan postingan.
- Asisten AI penyusun caption dan rilis pers.
- Perencanaan P3K dasar dan panduan pertolongan pertama non-klinis.
- Tata tertib, catatan pelanggaran, dan saluran siaran darurat.
- Lima jenis ruang komunikasi.
- Asisten AI yang dibatasi konteks proyek dan hak akses.
- Brankas dokumen, ringkasan laporan akhir, sertifikat, dan ekspor arsip.
- Evaluasi proyek saat penutupan dan pembuatan proyek baru dari event sebelumnya.
- Penyimpanan file melalui Supabase Storage.
- Supabase Realtime untuk data kolaboratif yang perlu diperbarui langsung.

## 5.2 Bukan ruang lingkup

Fitur berikut tidak menjadi target versi proyek ini, kecuali tim membuat keputusan baru secara tertulis:

- Penjualan tiket dan payment gateway peserta.
- Sistem registrasi peserta publik dan ticket scanning.
- Aplikasi khusus peserta acara.
- Peta interaktif navigasi pengunjung secara langsung.
- Pelacakan lokasi GPS di latar belakang.
- Perangkat IoT atau sensor eksternal.
- Perekaman suara rapat, pengunggahan audio rapat, transkripsi, dan pembuatan notulensi otomatis berbasis AI. Hasil rapat dicatat melalui Catatan Rapat Bertemplate.
- AI image generation untuk membuat poster, twibbon, atau desain grafis Pubdok.
- Editor denah kompleks seperti Figma/Canva dengan drag-and-drop bebas.
- Pelatihan model AI sendiri dari nol.
- Diagnosis penyakit, resep obat, dan keputusan klinis otomatis.
- Tanda tangan elektronik tersertifikasi untuk dokumen hukum komersial.
- Analitik publik berbasis komunitas di luar data proyek.

## 5.3 Prinsip pengendalian scope

Setiap fitur tambahan harus menjawab tiga pertanyaan:

1. Apakah fitur menyelesaikan masalah operasional panitia yang nyata?
2. Apakah fitur menggunakan data atau alur kerja yang sudah ada, bukan membuat subsistem baru yang tidak perlu?
3. Apakah fitur dapat diselesaikan tanpa mengorbankan alur inti dan target UAS?

Jika tidak, fitur ditempatkan di backlog pengembangan lanjutan, bukan langsung dimasukkan ke implementasi utama.

---

# 6. Pengguna, Peran, dan Hak Akses

AIEM membedakan antara peran pengelolaan proyek dan modul kerja divisi. Hak akses tidak ditentukan hanya dari nama divisi, melainkan dari keanggotaan proyek, posisi pengguna, serta modul kemampuan yang diberikan.

## 6.1 Peran pengelolaan proyek

| Peran | Tanggung jawab utama |
|---|---|
| Ketua Pelaksana | Membuat dan mengelola proyek, mengatur struktur divisi, mengundang koordinator, menyetujui dokumen, mengesahkan tata tertib, menyetujui RAB final, memantau keseluruhan proyek, mengunggah sertifikat, serta memiliki hak override. |
| Koordinator Lapangan (Koorlap) | Mengendalikan eksekusi hari-H, memantau kesiapan teknis, mengelola Live Rundown, melakukan pergeseran jadwal, serta berkoordinasi pada kondisi darurat. |
| Koordinator Divisi | Mengelola anggota dan pekerjaan divisinya, membuat tugas, mengatur checklist dan pengingat, meninjau pengajuan anggota, dan menyampaikan progres divisi. |
| Anggota Divisi | Melaksanakan tugas, memperbarui checklist, mengirim pengajuan, mengunggah bukti, berkomunikasi, dan menggunakan modul sesuai hak akses. |

**Ketua Pelaksana dan Koorlap merupakan peran berbeda.** Ketua memegang keputusan administrasi dan kendali proyek secara keseluruhan. Koorlap mengendalikan pelaksanaan lapangan. Ketua tetap dapat mengambil alih kendali rundown jika Koorlap tidak tersedia.

## 6.2 Contoh fungsi divisi

Struktur divisi **tidak dikunci** oleh aplikasi. Tabel berikut hanya contoh fungsi yang umum dipakai dan menjadi dasar template bawaan. Setiap proyek boleh memakai nama, jumlah, dan pembagian divisi yang berbeda, serta boleh mengubahnya di tengah proyek (lihat 8.5).

| Divisi/fungsi | Fokus pekerjaan |
|---|---|
| Sekretaris | Catatan rapat bertemplate, daftar tugas, surat resmi, dokumen administrasi. |
| Bendahara | RAB, buku kas, reimbursement, impor/ekspor Excel, rekomendasi efisiensi anggaran. |
| Acara | Konsep acara, tema, rundown umum dan panitia inti, koordinasi teknis setiap sesi. |
| Production & Stage Management | Blueprint denah 2D, area panggung, booth, meja registrasi, jalur pengunjung, kebutuhan tata ruang. |
| Logistik | Inventaris, pengadaan, barang tersedia/pinjam/sewa/beli, kesiapan, check-out/check-in. |
| Publikasi & Dokumentasi (Pubdok) | Permintaan desain, shot-list, kalender publikasi, tautan postingan, dokumentasi, caption dan rilis pers. |
| Medis | Perencanaan perlengkapan P3K dasar, stok, penggunaan perlengkapan, panduan pertolongan pertama awal. |
| Kedisiplinan & Keamanan | Tata tertib, pelanggaran, titik penjagaan, jalur evakuasi, komunikasi darurat. |
| Ketua Pelaksana / Koorlap | Manajemen proyek dan kendali operasional lapangan. Dalam template standar, fungsi ini menjadi lapisan kepemimpinan proyek. |

## 6.3 Prinsip RBAC

RBAC (*Role-Based Access Control*) adalah pembatasan akses berdasarkan peran dan hak kerja.

- Anggota hanya dapat mengakses proyek yang diikuti.
- Data privat divisi hanya dapat dibaca oleh anggota yang memiliki hak sesuai modul.
- Catatan pelanggaran hanya terlihat oleh Keamanan, Ketua Pelaksana, dan Koorlap.
- Bukti transaksi dapat dilihat oleh pengaju, Bendahara, dan pihak yang berwenang sesuai alur persetujuan.
- Dokumen yang telah disahkan dan dinyatakan untuk seluruh panitia dapat dibaca seluruh anggota proyek.
- Asisten AI wajib menggunakan konteks data yang diizinkan bagi pengguna yang bertanya.
- Akses tidak boleh hanya disembunyikan di UI. Supabase Row-Level Security (RLS) tetap harus memvalidasi akses di backend.

## 6.4 Matriks akses ringkas

| Area | Ketua | Koorlap | Koordinator Divisi | Anggota Divisi |
|---|---|---|---|---|
| Konfigurasi proyek | Kelola penuh | Lihat/operasional sesuai izin | Tidak | Tidak |
| Template dan modul divisi | Kelola penuh | Lihat | Lihat modul divisinya | Lihat modul divisinya |
| Undangan koordinator | Buat | Tidak | Tidak | Tidak |
| Undangan anggota | Dapat mengawasi | Tidak | Buat untuk divisinya | Tidak |
| Progress semua divisi | Lihat penuh | Lihat penuh | Lihat proyek sesuai kebutuhan | Lihat ringkasan yang diizinkan |
| Rundown umum | Lihat | Kelola waktu sesuai kewenangan | Lihat | Lihat |
| Live shift rundown | Override | Kelola utama | Ajukan/lihat | Lihat |
| Surat dan tata tertib | Setujui | Lihat sesuai hak | Ajukan | Ajukan melalui form |
| RAB | Setujui RAB final | Lihat ringkasan sesuai izin | Ajukan divisi | Ajukan melalui koordinator |
| Catatan pelanggaran | Lihat | Lihat | Tidak | Tidak |
| Siaran darurat | Lihat/kirim | Lihat/kirim | Kirim | Kirim sesuai akses proyek |

Matriks ini merupakan peta umum. Saat implementasi, akses rinci harus disesuaikan dengan modul yang diaktifkan dan diterapkan melalui RLS.

---

# 7. Multi-Proyek dan Siklus Proyek

## 7.1 Multi-project dalam satu akun

Satu akun dapat bergabung atau mengelola beberapa proyek acara sekaligus. Pengguna berpindah proyek menggunakan **Project Switcher**, seperti berpindah server pada aplikasi komunitas.

Project Switcher menampilkan:
- Proyek yang sedang diikuti.
- Status proyek (aktif atau selesai/arsip).
- Nama acara, tanggal, dan peran pengguna.
- Proyek yang baru dibuka.
- Akses ke arsip proyek yang sudah selesai.

Tidak ada penguncian satu proyek aktif per akun. Keputusan final adalah mendukung beberapa proyek dalam satu akun.

## 7.2 Siklus hidup proyek

1. Pengguna login.
2. Pengguna membuat proyek baru atau menerima undangan proyek.
3. Ketua Pelaksana mengisi informasi dasar acara.
4. Ketua memilih template, mengatur divisi secara kustom, atau membuat proyek dari event sebelumnya.
5. Ketua mengundang koordinator divisi.
6. Koordinator mengundang anggota divisi masing-masing.
7. Tim menggunakan ruang kerja sesuai peran dan modul.
8. Data dan progres proyek bertumbuh dari aktivitas nyata.
9. Acara dilaksanakan dan seluruh perubahan lapangan dicatat.
10. Proyek diselesaikan setelah dokumen, keuangan, dan kebutuhan akhir dirapikan.
11. Sistem menghitung snapshot evaluasi proyek dan divisi mengisi Catatan Evaluasi.
12. Sertifikat dan arsip proyek disiapkan.
13. Anggota dapat mengunduh/mengekspor paket data yang diizinkan.
14. Proyek berpindah ke status selesai/arsip.
15. Akun tetap dapat mengelola atau bergabung ke proyek lain, termasuk membuat proyek baru dari proyek ini.

## 7.3 Pengamanan penutupan proyek

- Ketua Pelaksana tidak dapat meninggalkan proyek tanpa menyelesaikan proyek atau menyerahkan peran Ketua kepada orang lain.
- Proyek yang selesai tidak langsung dihapus. Proyek masuk arsip agar data dan dokumen tetap dapat ditinjau sesuai kebijakan akses.
- Ekspor proyek dapat mencakup dokumen, catatan, laporan, dan sertifikat sesuai hak pengguna.
- Retensi dan penghapusan data permanen perlu mengikuti kebijakan privasi yang disepakati.

## 7.4 Evaluasi proyek

Data yang terkumpul selama proyek dipakai untuk menilai pelaksanaan dan memperbaiki program acara berikutnya.

Prinsip:
- Hanya memakai **data proyek milik tim sendiri** yang pernah diikuti pengguna. Ini bukan analitik komunitas publik (lihat 5.2).
- Angka dihitung **kode Dart/SQL**, bukan AI.
- Yang diwariskan adalah **struktur dan pola**, bukan data pribadi anggota.
- Metrik ditampilkan per **fungsi divisi** (`function_tags`, lihat 8.5), bukan per nama orang. Tidak ada peringkat individu.

Metrik yang dihitung saat proyek ditutup:

| Area | Metrik | Sumber data |
|---|---|---|
| Tugas | % tugas selesai tepat waktu per fungsi divisi | Tasks + riwayat status |
| Tugas | Rata-rata keterlambatan (hari) per fungsi divisi | Tasks |
| Tugas | Tugas yang dibuat mendadak (< 3 hari sebelum deadline) | Tasks |
| Koordinasi | Jumlah permintaan antar-divisi, waktu respons rata-rata, % ditolak | Task Requests |
| Rundown | Durasi rencana vs aktual per kategori sesi | Rundown Sessions |
| Rundown | Total Event Delta dan sesi dengan overtime terbesar | Rundown + Schedule Change Log |
| Rapat | Jumlah rapat dan % action item yang selesai | Meeting Notes + Tasks |
| Anggaran (jika modul aktif) | Realisasi vs RAB per pos | Budget Items, Finance Transactions |

Hasil disimpan sekali sebagai **snapshot evaluasi** (Index-Once). Snapshot tidak berubah walaupun data mentah diarsipkan. Setiap divisi juga dapat mengisi **Catatan Evaluasi** (jenis catatan rapat, lihat 13.1) yang ditampilkan bersama metrik.

Peran AI bersifat opsional: satu pemanggilan per penutupan proyek untuk menyusun narasi rekomendasi dari snapshot metrik dan catatan evaluasi. Hasilnya wajib ditinjau Ketua sebelum disimpan. Jika AI tidak tersedia, temuan tetap dibuat dari aturan sederhana di Dart (*rule-based*).

## 7.5 Warisan event: membuat proyek dari event sebelumnya

Create Project Wizard memiliki tiga pilihan: **Template**, **Kustom**, dan **Dari Event Sebelumnya**.

Pilihan Dari Event Sebelumnya dapat menyalin:
- Struktur divisi, `function_tags`, dan modul. Nama divisi boleh langsung diubah.
- Daftar tugas sebagai **templat tugas** tanpa PIC. Deadline dihitung ulang relatif terhadap tanggal acara baru (misalnya H-14).
- Rundown dengan durasi yang disarankan dari rata-rata durasi aktual per kategori sesi. Divisi pemegang modul Rundown meninjau sebelum disimpan.
- Template catatan rapat yang dipakai.

Proyek baru menampilkan kartu **Pelajaran dari Event Sebelumnya** di Beranda, berisi 3–5 temuan dari snapshot evaluasi. Contoh:
- "Fungsi *logistik* rata-rata terlambat 4 hari pada event lalu. Pertimbangkan memajukan deadline pengadaan."
- "Sesi kategori *materi* rata-rata molor 12 menit. Rundown baru sudah disesuaikan +10 menit."

Akses: hanya Ketua (atau pengguna yang diberi hak) pada proyek lama yang dapat memakai proyek tersebut sebagai sumber proyek baru. Data pribadi, chat, nota, dan catatan insiden tidak ikut disalin.

---

# 8. Template dan Kustomisasi Divisi

Setiap acara memiliki struktur kerja yang berbeda. AIEM tidak mengunci seluruh aplikasi pada satu susunan divisi.

## 8.1 Template bawaan

| Template | Contoh penggunaan | Struktur awal |
|---|---|---|
| Acara Besar / PKKMB | PKKMB, acara fakultas, kegiatan skala besar | 9 fungsi/divisi standar |
| Seminar / Workshop | Seminar, kuliah umum, workshop | 5 divisi/fungsi yang disarankan template |
| Kompetisi / Pameran | Lomba, pameran tugas akhir, expo | 6 divisi/fungsi yang disarankan template |

Template hanya mempercepat setup. Ketua tetap dapat menyesuaikan nama divisi, menggabungkan fungsi, menambah divisi, atau menghapus fungsi yang tidak diperlukan. Ketua juga dapat memulai dari proyek kosong atau dari event sebelumnya (lihat 7.5).

## 8.2 Kustomisasi divisi

Ketua dapat:
- Menambah divisi.
- Menghapus divisi yang belum memiliki data/anggota aktif atau memindahkan tugasnya terlebih dahulu.
- Mengubah nama divisi.
- Memilih tag fungsi divisi (`function_tags`).
- Menentukan koordinator.
- Mengaktifkan satu atau beberapa modul kemampuan.
- Menentukan akses baca/tulis terhadap jenis data tertentu.
- Menggabung, memecah, dan memindahkan anggota antar-divisi (lihat 8.5).

## 8.3 Modul kemampuan

Modul adalah kumpulan fitur yang dapat diberikan kepada divisi. Contoh modul:

| Modul | Kemampuan |
|---|---|
| Task & Checklist | Membuat tugas, menetapkan PIC, checklist, progres, alarm |
| Documents & Letters | Menyimpan dokumen, permintaan surat, persetujuan |
| Finance & RAB | Mengajukan anggaran, mencatat biaya, reimbursement sesuai hak |
| Blueprint 2D | Mengisi dimensi lokasi dan membuat denah |
| Logistics & Inventory | Inventaris, status pengadaan, check-out/check-in |
| Rundown & Coordination | Menyusun jadwal dan koordinasi sesi |
| Medical / P3K | Perencanaan P3K dasar, stok, panduan non-klinis |
| Security / Emergency | Tata tertib, laporan insiden, siaran darurat |
| Publication & Documentation | Request desain, shot-list, jadwal publikasi, tautan tayang |
| Communication | Ruang komunikasi proyek/divisi sesuai akses |

Fitur dalam workspace muncul berdasarkan modul yang diberikan. Dengan demikian, kode aplikasi tidak perlu memiliki halaman yang sepenuhnya berbeda untuk setiap kombinasi nama divisi.

## 8.4 Penanganan divisi kosong dan mode simulasi

- Proyek tetap dapat berjalan meskipun belum semua divisi memiliki anggota.
- Ketua dapat mengelola fungsi yang belum terisi jika diperlukan.
- Untuk demonstrasi, Ketua dapat mengaktifkan **Mode Simulasi Peran** untuk berpindah tampilan/peran uji.
- Mode simulasi tidak mengubah identitas akun asli yang melakukan tindakan. Log aktivitas harus tetap mencatat akun sebenarnya.
- Mode simulasi hanya untuk pengujian/demo, bukan jalan pintas untuk melewati otorisasi produksi.

## 8.5 Struktur divisi yang dapat berubah

Susunan divisi sering belum tetap ketika proyek dimulai dan dapat berubah beberapa kali. Karena itu aplikasi tidak bergantung pada nama divisi.

Setiap divisi memiliki:
- `name` — bebas dan dapat diganti kapan saja (misalnya "Acara" menjadi "Acara & Kreatif").
- `function_tags` — satu atau beberapa tag fungsi dari daftar tetap: `acara`, `sekretariat`, `keuangan`, `logistik`, `pubdok`, `keamanan`, `medis`, `produksi`, `lainnya`. Tag ini dipakai untuk perbandingan antar-event (7.4), sehingga nama divisi boleh berubah tanpa memutus riwayat.
- `modules` — modul kemampuan yang aktif (8.3).

Seluruh relasi data (tugas, catatan rapat, rundown, anggaran) memakai `division_id`, bukan nama divisi.

Operasi struktur di tengah proyek:

| Operasi | Perilaku |
|---|---|
| Ganti nama | Tidak memengaruhi data karena relasi memakai `division_id`. |
| Gabung divisi | Tugas, catatan, dan anggota divisi A dipindah ke divisi B. Divisi A diarsipkan, bukan dihapus. |
| Pecah divisi | Divisi baru dibuat, lalu anggota dan tugas terpilih dipindahkan. |
| Pindah anggota | Anggota pindah divisi tanpa undangan ulang. |

Setiap operasi dicatat pada **Division Structure Log** (pelaku, waktu, dari → ke). Deliverable dan progres mengikuti modul aktif (22.2), sehingga divisi yang baru dibentuk atau digabung tetap dinilai dengan benar.

---

# 9. Undangan Berjenjang dan Deep Link

## 9.1 Jenis undangan

1. **Undangan Koordinator Divisi:** dibuat Ketua Pelaksana untuk mengundang koordinator pada divisi tertentu.
2. **Undangan Anggota Divisi:** dibuat koordinator divisi untuk mengundang anggota ke divisinya.

## 9.2 Alur tautan undangan

### Aplikasi sudah terpasang

1. Pengundang membuat tautan undangan.
2. Penerima membuka tautan dari pesan atau aplikasi lain.
3. App Links membuka AIEM.
4. Jika penerima belum login, token undangan disimpan sementara.
5. Penerima login menggunakan Google atau email.
6. AIEM menampilkan dialog konfirmasi nama proyek dan peran/divisi yang dituju.
7. Penerima menekan **Terima Join**.
8. Backend memvalidasi token, proyek, peran, masa berlaku, dan kelayakan penerima.
9. Keanggotaan proyek dibuat dan workspace menyesuaikan hak akses.

### Aplikasi belum terpasang

1. Penerima membuka tautan undangan.
2. Tautan menuju halaman informasi/unduhan aplikasi.
3. Setelah aplikasi dipasang dan pengguna login, token yang tertunda dipulihkan melalui alur undangan.
4. Penerima memeriksa detail undangan dan menekan **Terima Join**.
5. Backend memvalidasi dan menambahkan keanggotaan.

Implementasi setelah instalasi perlu menguji mekanisme deep link dan pemulihan token secara nyata. Jangan menganggap semua tautan akan otomatis pulih setelah pemasangan tanpa pengujian pada perangkat.

## 9.3 Validasi undangan

- Token harus acak dan tidak mudah ditebak.
- Token memiliki masa berlaku.
- Token dibatasi sesuai jenis undangan dan divisi tujuan.
- Tautan anggota tidak boleh menaikkan hak menjadi koordinator.
- Token yang sudah kedaluwarsa atau dicabut harus ditolak.
- Backend memeriksa bahwa penerima belum menjadi anggota dengan kondisi yang bertentangan.
- Penerima harus mengonfirmasi sebelum bergabung.

---

# 10. Navigasi dan Struktur Halaman

AIEM menggunakan lima tab utama pada navigasi bawah setelah pengguna memilih proyek aktif.

## 10.1 Alur masuk aplikasi

```text
Splash / Inisialisasi
        |
        v
Login Google / Email
        |
        v
Project Switcher
   |             |
   |             +--> Arsip Proyek
   |
   +--> Buat Proyek Baru
   |       |
   |       +--> Template / Kustomisasi Divisi
   |       +--> Setup Proyek
   |
   +--> Buka Proyek yang Diikuti
           |
           v
      Main Application (5 Tab)
```

## 10.2 Lima tab utama

| Tab | Isi utama |
|---|---|
| Beranda (Command Center) | Ringkasan proyek, countdown acara, progress divisi, tugas terlambat, permintaan antar-divisi, sesi aktif, jadwal Ketua, pelajaran dari event sebelumnya, notifikasi darurat |
| Divisi Saya (Role Workspace) | Checklist, tugas, permintaan dari divisi lain, catatan rapat, alarm, modul khusus sesuai divisi dan akses pengguna |
| Rundown dan Koordinasi | Rundown umum/inti, sesi aktif, kesiapan teknis, F1 Delta, pergeseran waktu |
| Komunikasi Terpadu | Lima ruang komunikasi terstruktur |
| Asisten AI dan Brankas Dokumen | AI kontekstual sesuai peran, dokumen proyek, ekspor, ringkasan akhir |

## 10.3 Halaman autentikasi dan proyek

- Login dengan Google.
- Login dengan email dan kata sandi.
- Project Switcher.
- Arsip Proyek.
- Create Project Wizard (Template, Kustom, Dari Event Sebelumnya).
- Template Selector.
- Custom Division & Module Setup.
- Invite Confirmation Dialog.

## 10.4 Halaman kerja divisi

Halaman Divisi Saya tidak menampilkan sembilan workspace yang kaku. Sistem membangun ruang kerja dari modul yang diberikan kepada divisi pengguna.

Contoh:
- Semua divisi melihat tugas, permintaan dari divisi lain, dan Catatan Rapat (bagian rapat umum yang relevan serta rapat internal divisi).
- Divisi dengan modul Finance melihat RAB dan pengajuan transaksi.
- Divisi dengan modul Logistics melihat inventaris.
- Divisi dengan modul Rundown melihat sesi dan kesiapan teknis.
- Divisi dengan modul Pubdok melihat permintaan desain, shot-list, dan kalender publikasi.

## 10.5 Prinsip navigasi

- Selalu tampilkan proyek aktif agar pengguna tidak keliru mengubah data proyek lain.
- Tampilkan peran/divisi pengguna pada area identitas.
- Aksi utama harus mudah dijangkau pada ponsel.
- Perubahan sensitif meminta konfirmasi.
- Status loading, kosong, gagal, dan offline harus memiliki tampilan yang jelas.

---

# 11. Fitur Bersama Seluruh Divisi

## 11.1 Checklist dan tugas dinamis

Sumber tugas:
- Dibuat manual oleh koordinator atau anggota.
- Dikonversi dari baris Action Item pada Catatan Rapat (lihat 13.3).
- Disalin dari templat tugas proyek sebelumnya (lihat 7.5).

Setiap divisi dapat:
- Melihat tugas yang berasal dari catatan rapat.
- Membuat tugas tambahan secara manual.
- Mengedit detail tugas yang menjadi haknya.
- Menetapkan penanggung jawab individu atau tim.
- Menentukan tenggat dan prioritas.
- Mengubah status: belum dikerjakan, sedang dikerjakan, menunggu, selesai, atau dibatalkan.
- Menambahkan catatan, komentar, dan lampiran jika diperlukan.
- Menandai pekerjaan selesai.

Field tugas: judul, deskripsi, divisi pemilik, PIC (satu atau beberapa orang), deadline, prioritas, status, sumber (`manual` / `catatan_rapat` / `templat`), referensi sumber, lampiran, dan komentar.

Tugas dari catatan rapat adalah titik awal. Koordinator dan anggota divisi tetap dapat menambah atau memperbaiki checklist sesuai kebutuhan operasional.

### Permintaan tugas antar-divisi

- Divisi A dapat membuat tugas **untuk** divisi B, misalnya Acara meminta Logistik menyiapkan dua mikrofon.
- Tugas berstatus **Diminta** sampai Koordinator divisi B menerima (lalu menunjuk PIC) atau menolak dengan alasan.
- Divisi peminta tetap dapat melihat status tugas tersebut.
- Permintaan yang belum direspons tampil di Beranda dan workspace divisi tujuan.

### Ketergantungan sederhana

- Tugas dapat ditandai "menunggu tugas X".
- Tugas yang ditunggu tampil di dashboard sebagai *blocker*.
- Tidak menggunakan diagram Gantt.

### Riwayat perubahan

Perubahan PIC, deadline, dan status menyimpan pengubah dan waktu. Riwayat ini juga menjadi bahan metrik ketepatan waktu pada evaluasi proyek (7.4).

## 11.2 Alarm dan pengingat

- Setiap item checklist dapat memiliki pengingat.
- Pengingat dapat ditujukan kepada satu orang PIC atau seluruh anggota divisi.
- Pengingat berjalan melalui notifikasi lokal pada perangkat.
- Izin notifikasi diminta dengan penjelasan kepada pengguna.
- Jika izin tidak diberikan, tugas tetap dapat digunakan tanpa alarm.
- Notifikasi bukan pengganti sinkronisasi status tugas di server.

## 11.3 Komponen aksi universal

`UniversalActionModal` adalah komponen reusable untuk formulir yang memiliki pola interaksi serupa.

Dapat dipanggil dari divisi untuk:
- Mengajukan surat.
- Mengajukan usulan RAB.
- Mengunggah bukti reimbursement.
- Mengajukan kebutuhan bersama yang memiliki format serupa.

Komponen universal menggunakan konfigurasi field sesuai jenis aksi. Validasi dan hak akses tetap ditentukan oleh jenis permintaan dan backend. UniversalActionModal tidak boleh membuat seluruh formulir terlihat sama jika kebutuhan datanya berbeda.

## 11.4 Berkas dan dokumen

- Semua dokumen terikat ke project_id.
- Dokumen diberi kategori, pembuat, waktu unggah, dan tingkat akses.
- Dokumen sensitif tidak otomatis dibagikan ke semua panitia.
- Supabase Storage menyimpan file; metadata file disimpan di PostgreSQL.
- Pengguna hanya dapat mengunduh dokumen jika hak aksesnya mengizinkan.

## 11.5 Penyematan lokasi

- Lokasi acara dapat diisi manual.
- GPS hanya digunakan bila pengguna menekan aksi penyematan lokasi dan memberi izin.
- Tidak ada pelacakan GPS di latar belakang.
- Lokasi bukan syarat agar semua fitur aplikasi dapat digunakan.

## 11.6 Catatan rapat divisi

Setiap divisi memiliki ruang Catatan Rapat sendiri untuk rapat internal divisi, selain menerima bagian yang relevan dari rapat umum. Rincian template dan alurnya dijelaskan pada Bagian 13.

---

# 12. Fitur Ketua Pelaksana dan Koordinator Lapangan

## 12.1 Ketua Pelaksana

Ketua Pelaksana adalah pemegang tanggung jawab administrasi dan keputusan proyek.

Fitur:
- Membuat proyek acara dan memilih template atau struktur kustom.
- Mengatur divisi dan modul, termasuk mengganti nama, menggabung, memecah, dan memindahkan anggota divisi.
- Mengundang Koordinator Divisi.
- Memantau progress seluruh divisi.
- Melihat rundown umum dan panitia inti.
- Menerima permintaan persetujuan surat.
- Menyetujui atau mengembalikan draf surat dengan catatan revisi.
- Mengesahkan tata tertib.
- Meninjau dan menyetujui RAB final.
- Melihat ringkasan transaksi dan pengajuan yang relevan.
- Menetapkan sesi rundown ketika Ketua harus hadir di lokasi.
- Menerima pengingat lokal sebelum sesi yang memerlukan kehadirannya.
- Mengambil alih kendali live rundown jika Koorlap berhalangan.
- Melihat laporan pelanggaran secara terbatas.
- Mengunggah sertifikat panitia.
- Meninjau snapshot evaluasi dan narasi rekomendasi proyek.
- Menutup proyek dan memulai arsip akhir.
- Membuat proyek baru dari event sebelumnya.

## 12.2 Koordinator Lapangan (Koorlap)

Koorlap adalah pengendali eksekusi lapangan pada hari acara.

Fitur:
- Memantau kesiapan teknis tiap sesi.
- Melihat status divisi dan kesiapan barang.
- Menjalankan panel Update Acara.
- Menggeser jadwal sesi berikutnya ketika acara terlambat.
- Menyelesaikan sesi lebih cepat dan mencatat waktu hemat.
- Melihat Total Event Delta.
- Berkoordinasi dengan Keamanan pada kondisi darurat.
- Menerima pengingat operasional jika dijadwalkan hadir pada sesi tertentu.

## 12.3 Pengingat kehadiran Ketua

Pada sesi yang membutuhkan kehadiran Ketua (contoh sambutan, pembukaan, briefing, penyerahan plakat), rundown dapat menandai Ketua perlu hadir.

Sistem menampilkan:
- Nama sesi.
- Waktu rencana.
- Lokasi.
- Hitung mundur atau pengingat.
- Status kehadiran/penugasan.

Pengingat menggunakan notifikasi lokal. Jadwal kehadiran tidak mengunci Ketua dari tugas administrasi lainnya.

---

# 13. Fitur Sekretaris

## 13.1 Catatan Rapat Bertemplate

AIEM tidak membuat notulensi otomatis dengan AI. Masalah utama panitia bukan *menulis* notulensi, tetapi **hasil rapat tidak sampai ke divisi yang tepat dan tidak berubah menjadi tugas**. Karena itu hasil rapat dicatat melalui template yang terstruktur, dilihat per divisi, dan action item-nya langsung menjadi tugas.

Jenis catatan:

| Jenis | Ditulis oleh | Dilihat oleh (default) |
|---|---|---|
| **Rapat Pleno / Umum** | Sekretaris (atau anggota yang ditunjuk) | Seluruh panitia; tiap divisi mendapat tampilan bagiannya sendiri |
| **Rapat Koordinasi** (Ketua + koordinator) | Sekretaris | Ketua, Koorlap, koordinator; bagian divisi diteruskan ke anggota divisi tersebut |
| **Rapat Internal Divisi** | Anggota/koordinator divisi tersebut | Anggota divisi dan Ketua (dapat diubah koordinator) |
| **Evaluasi** (pasca-acara/pasca-sesi) | Anggota sesuai divisi | Sesuai visibilitas; menjadi masukan evaluasi proyek (7.4) |

## 13.2 Struktur template

Template bawaan berisi blok berikut. Ketua/Sekretaris dapat menyembunyikan blok atau menambah blok teks bebas, tetapi blok bertanda * selalu ada.

1. **Informasi rapat*** — judul, jenis, tanggal, waktu, tempat/tautan daring.
2. **Kehadiran*** — dipilih dari daftar anggota proyek (hadir / izin / tidak hadir), tanpa mengetik nama.
3. **Agenda** — daftar poin.
4. **Pembahasan per divisi** — satu sub-blok untuk setiap divisi yang relevan. Divisi dipilih dari daftar divisi proyek saat ini, sehingga selalu mengikuti struktur terbaru (8.5).
5. **Keputusan*** — daftar keputusan bernomor, boleh ditandai divisi terkait.
6. **Action Item*** — tabel terstruktur:

   | Deskripsi | Divisi | PIC | Deadline | Status konversi |
   |---|---|---|---|---|
   | Booking gedung | Logistik | (pilih anggota) | 20 Des | Sudah jadi tugas |

7. **Catatan lanjutan / rapat berikutnya.**
8. **Lampiran** — file atau tautan.

## 13.3 Alur publikasi dan tugas dari rapat

```text
Penulis memilih template
        |
        v
Mengisi catatan (saat rapat atau setelahnya)
        |
        v
Simpan sebagai Draf  ---> dapat diedit bertahap, autosave lokal
        |
        v
Publikasikan
        |
        +--> Setiap divisi melihat bagian Pembahasan, Keputusan, dan Action Item miliknya
        |    di Divisi Saya > Catatan Rapat
        |
        +--> Baris Action Item dikonversi menjadi Tugas
             (otomatis saat publish atau per baris dengan tombol "Jadikan Tugas")
             Tugas menyimpan referensi ke catatan asal.
```

Aturan:
- Catatan yang sudah dipublikasikan tetap dapat direvisi; setiap revisi menyimpan versi dan pengubahnya.
- Mengubah Action Item setelah dikonversi **tidak** menimpa tugas yang sudah dikerjakan divisi; sistem hanya menandai perbedaan untuk ditinjau.
- Satu catatan dapat menghasilkan tugas untuk beberapa divisi sekaligus.
- Setelah terbit, koordinator divisi dapat menambah atau mengubah checklist divisinya.
- Perubahan tugas menyimpan pencatat, waktu, dan status perubahan.
- Alur ini tidak memanggil AI.

## 13.4 Tampilan per divisi dan arsip

- **Divisi Saya → Catatan Rapat** berisi dua daftar: *Dari rapat umum* (bagian yang relevan untuk divisi tersebut) dan *Rapat internal divisi*.
- **Arsip Catatan** (Ketua/Sekretaris) menampilkan semua catatan dengan filter jenis, tanggal, dan divisi.
- Pencarian teks sederhana pada judul, keputusan, dan action item.

## 13.5 Persuratan

Divisi pemohon mengisi permintaan melalui UniversalActionModal. Sekretaris:
- Melihat antrean seluruh permintaan surat.
- Mengklarifikasi informasi yang kurang.
- Menyiapkan atau mengunggah draf surat PDF.
- Mengajukan draf ke Ketua untuk persetujuan.
- Memperbaiki surat jika dikembalikan.
- Menyerahkan berkas final kepada pemohon.

## 13.6 Persetujuan digital internal

Jika Ketua menyetujui, sistem menambahkan stempel validasi internal berisi:
- Nama penyetuju.
- Waktu persetujuan.
- Identitas proyek.
- Kode verifikasi internal.

Stempel ini adalah bukti alur persetujuan internal, bukan tanda tangan elektronik tersertifikasi.

---

# 14. Fitur Bendahara

## 14.1 Konsolidasi RAB

Bendahara mengelola satu tabel anggaran proyek yang dapat memuat usulan dari seluruh divisi.

Sumber data:
- Usulan anggaran tiap divisi.
- Barang berbiaya Logistik (Beli dan Sewa).
- Kebutuhan obat/perlengkapan P3K yang dikelola langsung oleh Medis.
- Penyesuaian dan keputusan Bendahara.

## 14.2 Analisis efisiensi AI

AI dapat membantu:
- Menandai pos yang tampak berlebihan.
- Membandingkan alternatif biaya yang diberikan pengguna.
- Menyarankan penghematan tanpa menghilangkan fungsi penting acara.
- Menjelaskan alasan dan risiko dari setiap rekomendasi.

Keputusan pemangkasan tetap dibuat Bendahara. AI tidak mengubah RAB secara otomatis.

## 14.3 Perhitungan deterministik

Kode Dart menghitung:
- Total RAB.
- Subtotal per divisi.
- Selisih terhadap pagu anggaran.
- Total pemasukan.
- Total pengeluaran.
- Saldo kas.
- Realisasi anggaran.

AI tidak boleh menjadi sumber angka final untuk total dan saldo.

## 14.4 Reimbursement seluruh panitia

Semua anggota panitia dapat mengajukan reimbursement, tidak hanya Bendahara atau Koordinator.

Alur:
1. Pengaju memilih proyek dan jenis biaya.
2. Sistem otomatis mencatat akun dan divisi pengaju.
3. Pengaju mengisi nominal, tanggal, tujuan, dan mengunggah foto nota melalui System Photo Picker.
4. Jika pengeluaran sesuai pos RAB dan tidak melampaui batas yang disetujui, pengajuan langsung masuk antrean Bendahara.
5. Jika di luar RAB atau melebihi pagu, pengajuan harus mendapat persetujuan Koordinator Divisi terlebih dahulu.
6. Setelah itu Bendahara memverifikasi bukti dan mencatat transaksi.
7. Status pengajuan diperbarui dan dapat dilihat pengaju.

## 14.5 Import dan export spreadsheet

Bendahara dapat:
- Mengimpor `.xlsx` atau `.csv` untuk membantu mengisi tabel RAB.
- Memetakan kolom spreadsheet ke kolom aplikasi.
- Meninjau hasil parsing sebelum disimpan.
- Mengekspor RAB, realisasi pengeluaran, dan buku kas ke `.xlsx`.

Impor tidak langsung menimpa data final tanpa konfirmasi. Aplikasi perlu menampilkan pratinjau data dan kesalahan parsing jika ada.

---

# 15. Fitur Production dan Stage Management

## 15.1 Input denah

Production mengisi:
- Panjang lokasi.
- Lebar lokasi.
- Bentuk dasar ruangan.
- Posisi pintu/akses masuk jika diketahui.
- Zona dan elemen yang dibutuhkan, misalnya panggung, booth, meja registrasi, kursi, pos medis, area operator, atau area teknis.
- Jumlah dan ukuran elemen yang relevan.

## 15.2 Pembuatan blueprint 2D

1. Production memasukkan dimensi dan kebutuhan ruang.
2. Production berdiskusi dengan AI untuk menyusun tata letak.
3. Jev AI membuat rancangan koordinat terstruktur dalam JSON.
4. Jika Jev AI gagal, gateway mencoba OpenRouter dengan output terstruktur.
5. Kode Dart memvalidasi skema JSON, dimensi, batas ruangan, dan aturan geometri.
6. `flutter_svg` merender koordinat menjadi blueprint 2D hitam-putih.
7. Production melihat pratinjau dan memberikan instruksi revisi melalui chat AI.
8. Sistem menghasilkan versi koordinat baru.
9. Production memeriksa dan mengonfirmasi blueprint final.

**AIEM tidak membuat editor drag-and-drop bebas seperti Figma atau Canva.** Perubahan tata letak dilakukan melalui instruksi teks kepada AI dan konfirmasi ulang. Jika AI tidak tersedia, aplikasi dapat menyediakan kanvas grid sederhana sebagai jalur manual terbatas untuk menempatkan elemen dasar.

## 15.3 Format output

AI mengembalikan koordinat, bukan gambar raster sebagai sumber kebenaran. Data koordinat JSON menjadi acuan untuk:
- Menggambar blueprint menggunakan SVG.
- Menghitung jumlah elemen.
- Menghasilkan daftar kebutuhan awal.
- Mengirim daftar elemen ke Logistik.

Contoh struktur konseptual:

```json
{
  "room": {
    "width": 20,
    "height": 12,
    "unit": "meter"
  },
  "elements": [
    {
      "element_id": "stage-main-001",
      "type": "stage",
      "label": "Panggung Utama",
      "x": 2,
      "y": 1,
      "width": 8,
      "height": 3,
      "quantity": 1
    }
  ]
}
```

Contoh ini menjelaskan bentuk data, bukan ukuran wajib atau layout final.

## 15.4 Validasi

- Elemen tidak boleh melewati dimensi ruangan.
- Koordinat harus bernilai numerik dan berada dalam rentang yang diizinkan.
- Elemen wajib memiliki ID unik.
- Jumlah elemen tidak boleh negatif atau tidak valid.
- Tumpang tindih harus diperiksa sesuai jenis objek dan aturan yang disepakati.
- Data yang gagal validasi tidak boleh langsung dikirim ke Logistik.

---

# 16. Fitur Logistik

Logistik memiliki dua tabel terpisah agar inventaris berbiaya tidak bercampur dengan aset tanpa biaya.

## 16.1 Tabel Pengadaan Berbiaya

Kategori:
- **Beli:** barang menjadi aset yang dibeli.
- **Sewa:** barang atau jasa diperoleh dengan biaya sewa.

Informasi minimum:
- Nama barang.
- Jumlah.
- Satuan.
- Status.
- Estimasi harga satuan.
- Estimasi total.
- Sumber/vendor jika ada.
- Catatan.

Barang Beli dan Sewa otomatis menjadi draft item RAB Bendahara. Jika suatu barang pinjaman memiliki biaya, perlakuannya adalah **Sewa**, bukan kategori Pinjam.

## 16.2 Tabel Aset Tanpa Biaya

Kategori:
- **Tersedia:** aset milik sendiri atau sudah tersedia.
- **Pinjam:** barang dipinjam tanpa biaya.

Untuk barang Pinjam, sumber dapat dicatat sebagai:
- Organisasi.
- Program Studi.
- Fakultas.
- Institut.
- Luar Kampus.

Barang tanpa biaya tidak masuk ke RAB, tetapi tetap dihitung sebagai kebutuhan kesiapan dan tetap perlu dicatat keluar-masuknya.

## 16.3 Check-Out dan Check-In

- **Check-Out:** mencatat barang keluar dari tempat penyimpanan menuju lokasi acara/pengguna.
- **Check-In:** mencatat barang kembali setelah digunakan.

Catatan minimal: barang, jumlah, waktu, penanggung jawab, kondisi, dan keterangan.

## 16.4 Kesiapan barang

Setiap barang memiliki status yang dapat dipantau, misalnya:
- Belum diperiksa.
- Sedang disiapkan.
- Siap digunakan.
- Sedang digunakan.
- Sudah dikembalikan.
- Bermasalah/hilang/rusak.

Status tersebut perlu diterapkan secara konsisten dan dapat disesuaikan pada detail implementasi.

## 16.5 Smart upsert dari blueprint

Setiap elemen blueprint memiliki `element_id` unik.

Ketika Production mengirim blueprint ke Logistik atau mengirim pembaruan:
- Elemen baru ditambahkan.
- Elemen yang sudah ada dicocokkan berdasarkan ID.
- Jumlah (`quantity`) dan informasi desain yang memang berasal dari blueprint dapat diperbarui.
- Status pengadaan, asal pinjaman, harga, vendor, catatan Logistik, dan riwayat check-out/check-in tidak boleh ditimpa oleh sinkronisasi blueprint.
- Data yang tidak lagi muncul pada blueprint tidak dihapus otomatis dari Logistik. Sistem dapat memberi tanda untuk ditinjau manual.

---

# 17. Fitur Acara

Divisi Acara mengelola konsep acara dan jadwal.

## 17.1 Konsep dan tema

- Mengunggah dokumen konsep.
- Menyimpan tema dan deskripsi acara.
- Membagikan dokumen kepada panitia sesuai izin.
- Menyampaikan kebutuhan teknis per sesi kepada divisi terkait.

## 17.2 Rundown dua lapis

- **Rundown Umum:** informasi yang relevan untuk publik/peserta.
- **Rundown Panitia Inti:** catatan teknis, pembagian tanggung jawab, operator, kebutuhan, dan koordinasi internal.

Setiap sesi memiliki **kategori** (`pembukaan`, `materi`, `ishoma`, `hiburan`, `penutupan`, `lainnya`) agar durasi aktual dapat dibandingkan antar-event (7.4). Rundown dapat disalin dari event sebelumnya dengan durasi yang disesuaikan ke rata-rata durasi aktual kategori sesi tersebut (7.5).

## 17.3 Penanda kesiapan teknis

Setiap sesi dapat memiliki divisi penanggung jawab untuk kebutuhan seperti:
- Proyektor.
- Tata suara.
- Operator presentasi.
- Pendamping pemateri.
- Dokumentasi.
- Kesiapan panggung.
- Keamanan area.

Divisi yang bertanggung jawab dapat menandai status siap dan menambahkan catatan.

---

# 18. Fitur Publikasi dan Dokumentasi

Pubdok memiliki empat kelompok fungsi utama agar alur kerja cukup lengkap tanpa menambahkan fitur AI image generation yang tidak diperlukan.

## 18.1 Creative Asset Tracker

Divisi lain dapat mengajukan kebutuhan materi visual, misalnya:
- Poster.
- Twibbon.
- Nametag.
- Sertifikat.
- Backdrop.
- Materi visual lain sesuai kebutuhan acara.

Setiap request memiliki:
- Pemohon dan divisi.
- Jenis materi.
- Deskripsi/kebutuhan.
- Tenggat.
- Status antrean: Antre, Dikerjakan, Menunggu Revisi, Selesai.
- Tautan file hasil.

## 18.2 Live Shot-List

- Daftar momen foto/video dibuat berdasarkan sesi rundown.
- Pubdok dapat mengedit daftar shot yang diperlukan.
- Tim dokumentasi mencentang momen yang sudah diambil.
- Status shot-list dapat dipantau sesuai hak akses.

## 18.3 Kalender publikasi dan tautan

Pubdok mencatat:
- Jadwal unggahan teaser.
- Open registration.
- Pengingat H-1.
- Live report.
- Publikasi pasca-acara.
- Tautan postingan Instagram, TikTok, YouTube, atau publikasi media.
- Tautan folder Google Drive atau penyimpanan awan untuk dokumentasi mentah.

## 18.4 Asisten AI caption dan rilis pers

AI dapat membantu membuat draf caption dan teks pengumuman berdasarkan data proyek seperti nama acara, tanggal, lokasi, pembicara, dan tema.

Pubdok tetap memeriksa, menyunting, dan menyetujui teks sebelum dipublikasikan. AI tidak mengunggah konten secara otomatis ke media sosial.

---

# 19. Fitur Medis

## 19.1 Perencanaan P3K dasar

Medis memasukkan parameter yang diperlukan, seperti:
- Perkiraan jumlah peserta.
- Durasi acara.
- Jenis lokasi (dalam/luar ruangan atau kondisi umum lokasi).
- Kebutuhan perlengkapan dan informasi yang tersedia.

AI memberi rekomendasi umum jenis dan jumlah perlengkapan P3K dasar. Medis memeriksa dan menyetujui daftar tersebut.

## 19.2 Kepemilikan pembelian

- Obat bebas dan isi kotak P3K dasar dikelola dan dibeli langsung oleh Divisi Medis.
- Estimasi pengeluaran Medis diteruskan ke RAB Bendahara.
- Perlengkapan fisik pos medis seperti tenda, meja, kursi, atau fasilitas umum dapat diajukan ke Logistik.
- Pemisahan ini mencegah obat dan kebutuhan medis kecil tercampur dengan inventaris umum Logistik.

## 19.3 Monitoring stok

Medis dapat mencatat:
- Stok awal.
- Barang/obat digunakan.
- Jumlah tersisa.
- Waktu penggunaan.
- Catatan kebutuhan pengadaan ulang.

## 19.4 Panduan pertolongan pertama non-klinis

AI dapat menyajikan panduan pertolongan pertama awal yang umum dan aman, termasuk kapan harus menghentikan penanganan mandiri dan merujuk ke klinik atau IGD.

Aplikasi bukan alat diagnosis dan tidak memberikan resep. Untuk gejala berat atau kondisi darurat, pengguna harus segera menghubungi layanan darurat/tenaga medis.

## 19.5 Rujukan

- Tombol akses cepat ke kontak darurat.
- Informasi klinik atau IGD terdekat dapat dicari bila lokasi dibutuhkan dan pengguna meminta penyematan lokasi.
- AI tidak menggantikan penilaian tenaga kesehatan.

---

# 20. Fitur Kedisiplinan dan Keamanan

## 20.1 Tata tertib

- Divisi Keamanan mengunggah dokumen tata tertib.
- Dokumen diajukan kepada Ketua Pelaksana untuk persetujuan.
- Jika disetujui, dokumen tersedia bagi seluruh panitia sesuai pengaturan akses.
- Jika dikembalikan, catatan revisi disampaikan kepada Keamanan.

## 20.2 Catatan pelanggaran

Data yang disimpan dibatasi pada informasi yang diperlukan untuk evaluasi, misalnya:
- Kategori pelanggaran.
- Waktu dan lokasi.
- Ringkasan kejadian.
- Tindakan penanganan.
- Status tindak lanjut.

Catatan ini tidak boleh memuat data pribadi sensitif yang tidak diperlukan. Visibilitas dibatasi kepada Keamanan, Ketua Pelaksana, dan Koorlap.

## 20.3 Saluran prosedural darurat

- Semua panitia yang memiliki akses dapat mengirim laporan darurat.
- Keamanan dan Koorlap dapat mengirim instruksi.
- Beranda menampilkan banner merah ketika ada siaran darurat aktif.
- Pesan darurat perlu memiliki waktu, pengirim, cakupan, dan status tindak lanjut.
- Saluran darurat bukan pengganti layanan darurat resmi.

---

# 21. Otomatisasi Lintas Divisi

AIEM dibangun dengan alur data yang mengurangi input berulang. Otomatisasi harus tetap dapat ditelusuri dan tidak boleh menimpa data yang sudah dikelola divisi penerima.

| Sumber | Data/aktivitas | Tujuan | Aturan sinkronisasi |
|---|---|---|---|
| Sekretaris / semua divisi | Action item Catatan Rapat | Checklist divisi | Dikonversi saat catatan dipublikasikan. Divisi dapat menambah/edit tugasnya. |
| Semua divisi | Permintaan tugas | Divisi tujuan | Berstatus Diminta sampai diterima atau ditolak koordinator tujuan. |
| Acara | Rundown dan sesi | Divisi teknis, Pubdok, Koorlap | Perubahan jadwal dikirim realtime sesuai hak akses. |
| Production | Blueprint dan elemen | Logistik | Smart upsert berdasarkan ID elemen, tanpa menimpa data logistik. |
| Logistik | Item Beli/Sewa | Bendahara | Estimasi biaya masuk ke draft RAB otomatis. |
| Medis | Kebutuhan P3K berbiaya | Bendahara | Estimasi pengeluaran Medis masuk ke RAB tanpa melalui inventaris logistik umum. |
| Acara | Sesi rundown | Pubdok | Sesi dapat menurunkan daftar momen foto/video. |
| Semua divisi | Pengajuan surat | Sekretaris dan Ketua | Status dan draf dapat ditelusuri. |
| Semua anggota | Reimbursement | Bendahara | Validasi RAB dan persetujuan koordinator jika di luar/melebihi anggaran. |
| Keamanan | Insiden darurat | Panitia yang relevan | Informasi disiarkan sesuai tingkat akses dan kebutuhan respons. |
| Seluruh proyek | Data akhir | AI ringkasan dan Brankas Dokumen | Angka dihitung sistem; AI menyusun narasi ringkasan untuk ditinjau. |
| Proyek selesai | Snapshot evaluasi | Proyek baru | Struktur, templat tugas, rundown, dan template catatan disalin tanpa data pribadi; Ketua meninjau sebelum disimpan. |

## 21.1 Prinsip pembaruan data

1. Sumber data asli harus jelas.
2. Setiap data turunan menyimpan referensi ke sumber.
3. Perubahan penting memiliki timestamp dan identitas pengubah.
4. Sinkronisasi tidak boleh menghapus catatan penerima tanpa persetujuan.
5. Operasi yang dapat memicu duplikasi harus memiliki identitas unik/idempotency key.

---

# 22. Progress Divisi dan Deliverable

## 22.1 Rumus progress

Progress divisi dihitung oleh kode Dart dari dua komponen:

```text
Progress Divisi (%) =
((Checklist Tugas Selesai + Deliverable Kunci Terpenuhi)
 / (Total Checklist Tugas + Total Deliverable Kunci)) × 100%
```

- **Checklist tugas:** tugas yang berasal dari catatan rapat, templat, dan tugas manual divisi. Tugas berstatus Dibatalkan tidak dihitung.
- **Deliverable kunci:** hasil kerja yang wajib untuk modul aktif divisi dan dapat diverifikasi oleh aplikasi.
- Perhitungan angka dilakukan oleh Dart, bukan AI.
- Jika total item bernilai nol, sistem harus menangani pembagian nol dan menampilkan status yang sesuai, bukan menghasilkan angka tidak valid.

## 22.2 Deliverable awal per fungsi standar

Deliverable kunci melekat ke **modul aktif**, bukan ke nama divisi. Contoh: deliverable "Rundown tersedia" melekat ke modul Rundown, sehingga divisi mana pun yang memegang modul tersebut yang dinilai. Dengan begitu progres tetap benar ketika divisi diganti nama, digabung, atau dipecah (8.5).

| Peran/fungsi | Contoh deliverable kunci |
|---|---|
| Ketua Pelaksana | Tata tertib diproses dan sekurang-kurangnya satu dokumen/jadwal penting disahkan sesuai kebutuhan proyek. |
| Sekretaris | Catatan rapat pleno terakhir sudah dipublikasikan dan action item-nya sudah dikonversi menjadi tugas. |
| Bendahara | RAB terkonsolidasi dan status kas diperbarui sesuai fase proyek. |
| Production | Blueprint dikonfirmasi dan dikirim ke Logistik jika denah dibutuhkan. |
| Logistik | Proporsi barang yang statusnya siap digunakan. |
| Acara | Konsep dan rundown tersedia. |
| Pubdok | Jadwal publikasi atau tautan dokumentasi sudah diunggah sesuai fase acara. |
| Medis | Daftar kebutuhan P3K dasar diverifikasi jika modul Medis aktif. |
| Keamanan | Dokumen tata tertib diunggah dan diproses sesuai alur persetujuan. |

Deliverable harus disesuaikan dengan template dan modul aktif. Divisi yang tidak menggunakan suatu modul tidak boleh dirugikan karena deliverable modul tersebut tidak relevan.

## 22.3 Dashboard progress

Beranda (Ketua/Koorlap) menampilkan:
- Progres keseluruhan event dan persentase progress setiap divisi.
- Jumlah tugas selesai dan belum selesai.
- Tugas terlambat dan tugas mendekati deadline (≤ 3 hari).
- Permintaan tugas antar-divisi yang belum direspons.
- Tugas *blocker* (ditunggu tugas lain).
- Deliverable kunci yang belum terpenuhi.
- Countdown hari-H dan kesiapan barang/teknis.
- Sesi rundown yang sedang berlangsung.
- Kartu Pelajaran dari Event Sebelumnya (jika proyek dibuat dari event sebelumnya).
- Peringatan dan pesan darurat.

Dashboard divisi menampilkan tugas saya, tugas divisi, permintaan dari divisi lain, dan catatan rapat terbaru yang menyebut divisi tersebut.

---

# 23. Rundown dan F1 Delta Timing

## 23.1 Informasi setiap sesi

Setiap sesi rundown dapat memiliki:
- Nama sesi.
- Kategori sesi.
- Waktu mulai rencana.
- Durasi rencana.
- Waktu selesai rencana.
- Catatan umum.
- Catatan panitia inti.
- Divisi dan PIC teknis.
- Status kesiapan.
- Waktu mulai aktual.
- Waktu selesai aktual.
- Selisih waktu.

## 23.2 Timer sesi

- Saat sesi dimulai, sistem menampilkan status **SEDANG BERLANGSUNG**.
- Timer menghitung mundur durasi rencana.
- Jika waktu habis tetapi sesi belum dinyatakan selesai, timer berubah menjadi hitung naik untuk menunjukkan overtime.
- Ketika sesi dinyatakan selesai, sistem mencatat selisih aktual terhadap durasi rencana.

## 23.3 Selesai lebih cepat

Jika sesi selesai sebelum durasi rencana:
- Selisih ditampilkan negatif dan diberi penanda visual hijau.
- Koorlap dapat memilih memajukan jadwal berikutnya atau menyimpan waktu sebagai buffer/toleransi.
- Keputusan tidak boleh menggeser jadwal tanpa konfirmasi.

## 23.4 Sesi terlambat

Jika sesi melewati durasi rencana:
- Timer menunjukkan overtime positif dan diberi penanda visual merah.
- Koorlap dapat menggeser waktu sesi berikutnya atau seluruh sisa jadwal.
- Pengguna memilih durasi pergeseran yang diterapkan.
- Semua perangkat menerima pembaruan melalui Supabase Realtime.

## 23.5 Total Event Delta

Bagian atas halaman Rundown menampilkan akumulasi selisih keseluruhan acara:
- Nilai negatif berarti acara berjalan lebih cepat dari rencana.
- Nilai positif berarti acara tertinggal dari rencana.

Perhitungan selisih dan pergeseran dilakukan oleh kode Dart. Sistem menyimpan perubahan jadwal agar dapat ditelusuri, bukan hanya mengubah tampilan timer.

## 23.6 Log perubahan jadwal

Setiap perubahan jadwal, baik saat perencanaan maupun saat live, disimpan pada **Schedule Change Log**: sesi, waktu lama, waktu baru, alasan, dan pengubah. Log ditampilkan di tab Rundown dan menjadi bahan evaluasi proyek (7.4).

---

# 24. Arsitektur Kecerdasan Buatan

AIEM memakai pendekatan **Multi-Model Cloud AI**. Tim tidak melatih model sendiri dari nol. Setiap penyedia dipilih berdasarkan jenis pekerjaan yang sesuai.

## 24.1 Lapisan AI

| Lapisan | Model utama | Cadangan | Fungsi |
|---|---|---|---|
| Persepsi dan Bahasa | Groq API (Llama) | Gemini API | Pemahaman teks, contextual Q&A, narasi evaluasi, caption dan penjelasan bahasa alami. |
| Pengambil Keputusan (SPK) | Jev AI | OpenRouter dengan LLM terstruktur | Menghasilkan JSON untuk blueprint, saran efisiensi RAB, dan rekomendasi kebutuhan P3K. |
| Penyimpanan dan Pencocokan | PostgreSQL melalui Supabase | Jalur input lokal/sementara saat jaringan tidak tersedia | Menyimpan data proyek, hasil tervalidasi, profil akses, dan transaksi. |

## 24.2 Penggunaan AI per modul

| Modul | Pemakaian AI | Output | Validasi manusia/sistem |
|---|---|---|---|
| Production | Penyusunan tata ruang dari dimensi dan kebutuhan | Koordinat blueprint JSON | Dart validasi geometri; Production meninjau dan mengonfirmasi. |
| Bendahara | Analisis efisiensi dan alternatif pemangkasan | Saran anggaran dan alasannya | Bendahara memilih perubahan; Dart menghitung total. |
| Medis | Rekomendasi stok P3K dasar dan panduan awal non-klinis | Daftar perlengkapan dan langkah umum | Medis memeriksa daftar; disclaimer tetap tampil. |
| Pubdok | Caption, pengumuman, dan draf rilis pers | Teks draf | Pubdok menyunting dan menyetujui sebelum digunakan. |
| Seluruh anggota | Tanya jawab atas data proyek sesuai peran | Jawaban kontekstual | Konteks dibatasi hak akses; data sumber dapat ditampilkan. |
| Penutupan proyek | Ringkasan naratif dan rekomendasi dari snapshot evaluasi serta catatan evaluasi (opsional, 1× per proyek) | Draf laporan kesuksesan acara dan rekomendasi event berikutnya | Angka dihitung sistem; Ketua/tim meninjau narasi. |

Catatan Rapat Bertemplate tidak menggunakan AI. Fitur core (4 fitur pada 3.2) tetap berfungsi penuh tanpa AI.

## 24.3 Batas penggunaan AI

AI tidak boleh:
- Mengubah RAB final tanpa persetujuan Bendahara.
- Menyimpan narasi evaluasi tanpa tinjauan Ketua.
- Mengirim blueprint ke Logistik sebelum dikonfirmasi Production.
- Memberi keputusan medis klinis atau resep.
- Mengakses dokumen di luar izin pengguna.
- Menjadi sumber perhitungan total, saldo, progress, atau waktu final.
- Menjawab pertanyaan umum yang tidak berkaitan dengan data proyek aktif.
- Menjadi syarat berjalannya fitur core.

## 24.4 Kuota penggunaan AI

Karena token layanan AI terbatas, AI Gateway menerapkan kuota:
- Kuota per proyek dan per pengguna, dengan pesan yang jelas saat kuota habis.
- Asisten AI kontekstual dibatasi jumlah pertanyaan per pengguna per hari (nilai final ditentukan saat implementasi, contoh 20 pertanyaan) dan konteks dibatasi ke data ringkas.
- Narasi evaluasi proyek maksimal satu kali per penutupan proyek, ditambah regenerasi terbatas.
- Fitur AI pada modul tambahan (blueprint, saran RAB, rekomendasi P3K, caption) hanya dipanggil manual oleh pengguna, tidak otomatis.
- AI image generation tetap di luar scope (5.2).

---

# 25. Protokol Operasional AI

## 25.1 Index-Once

Index-Once berarti proses AI untuk membuat atau memperbarui suatu data induk dilakukan ketika data tersebut dibuat atau diubah, lalu hasil yang sudah divalidasi disimpan untuk digunakan kembali.

Contoh pada AIEM:
- Snapshot evaluasi dan narasi rekomendasi dibuat saat proyek ditutup lalu disimpan.
- Blueprint 2D dibuat dari dimensi dan kebutuhan lokasi lalu disimpan.
- Daftar kebutuhan P3K dasar dihitung saat data input dibuat/diubah lalu disimpan.

Ketika divisi lain membuka data tersebut, aplikasi membaca data tersimpan dari PostgreSQL tanpa meminta AI menghasilkan ulang.

Index-Once bukan berarti seluruh aktivitas proyek dibekukan. Data dinamis seperti perubahan rundown, check-out/check-in, transaksi, reimbursement, dan laporan insiden tetap disimpan sebagai transaksi/riwayat terpisah.

## 25.2 Human-in-the-Loop

Hasil AI harus melalui peninjauan manusia sebelum menjadi data final.

| Keluaran AI | Pihak yang meninjau |
|---|---|
| Blueprint 2D | Production |
| Saran pemangkasan RAB | Bendahara |
| Rekomendasi P3K | Medis |
| Caption dan rilis pers | Pubdok |
| Ringkasan laporan akhir dan narasi evaluasi | Ketua/tim yang berwenang |

## 25.3 Contextual AI dan pembatasan konteks

Sistem membangun konteks dari data proyek yang relevan, kemudian menyaringnya berdasarkan:
- Project ID aktif.
- User ID.
- Peran dan divisi.
- Modul yang diaktifkan.
- Hak baca terhadap dokumen dan data sensitif.

AI tidak diberi seluruh database tanpa filter. Data yang dimasukkan ke prompt hanya data yang boleh diakses pengguna tersebut.

## 25.4 Penghapusan confidence score buatan

AIEM **tidak menggunakan confidence score gabungan 0.00–1.00 atau ambang 0.70** sebagai mekanisme kualitas utama. Mekanisme tersebut tidak diperlukan untuk rancangan AIEM.

Kualitas keluaran dijaga melalui:
1. Validasi skema JSON.
2. Validasi nilai dan batas domain di kode Dart.
3. Perhitungan matematis deterministik.
4. Human-in-the-loop.
5. Fallback model dan input manual.

## 25.5 Tidak melatih model dari nol

Seluruh model digunakan melalui layanan API. Tim berfokus pada prompt, skema output, aturan validasi, pengelolaan konteks, dan integrasi hasil ke alur kerja aplikasi.

---

# 26. AI Gateway dan Penanganan Kegagalan

## 26.1 Satu gateway backend

Flutter hanya memanggil satu endpoint AI, yaitu Supabase Edge Function `/ai-gateway`.

Tugas gateway:
- Memvalidasi sesi dan identitas pengguna.
- Memeriksa akses proyek dan modul pengguna.
- Memvalidasi jenis permintaan dan ukuran input.
- Mengambil konteks proyek yang diizinkan.
- Memilih model utama sesuai tugas.
- Menjalankan fallback bila model utama gagal.
- Memastikan respons mengikuti format yang diharapkan.
- Menyimpan hasil yang perlu disimpan melalui alur server yang aman.

API key Groq, Gemini, Jev AI, dan OpenRouter disimpan sebagai secret di backend. API key tidak ditanam di kode Flutter atau repository.

## 26.2 Fallback lapisan Persepsi dan Bahasa

```text
Flutter
  |
  v
Supabase Edge Function /ai-gateway
  |
  v
Groq (utama)
  |
  +-- berhasil --> validasi respons --> Flutter
  |
  +-- gagal / timeout / rate limit
          |
          v
      Gemini API (cadangan)
          |
          +-- berhasil --> validasi respons --> Flutter
          |
          +-- gagal --> pesan yang jelas / input manual
```

## 26.3 Fallback lapisan Pengambil Keputusan

```text
Flutter
  |
  v
Supabase Edge Function /ai-gateway
  |
  v
Jev AI (utama)
  |
  +-- berhasil dan JSON valid --> validasi Dart/backend --> Flutter
  |
  +-- gagal / timeout / JSON tidak sesuai
          |
          v
      OpenRouter (LLM terstruktur)
          |
          +-- berhasil dan JSON valid --> validasi --> Flutter
          |
          +-- gagal --> mode manual / template dasar
```

## 26.4 Gangguan jaringan

Jika jaringan terputus:
- Aplikasi menampilkan pesan yang dapat dipahami pengguna.
- Input yang aman dapat disimpan sementara sebagai draft lokal jika fungsi tersebut mendukungnya.
- Pengguna dapat memakai formulir manual untuk proses yang dapat dilanjutkan tanpa AI.
- Sinkronisasi dilakukan kembali ketika koneksi tersedia.
- Aplikasi tidak boleh crash hanya karena request AI gagal.

Mode offline bukan berarti seluruh fitur kolaborasi realtime berfungsi tanpa internet. Pengguna harus diberi tahu fitur mana yang membutuhkan koneksi.

---

# 27. Validasi Data dan Human-in-the-Loop

## 27.1 Validasi JSON

Setiap respons AI terstruktur diperiksa sebelum digunakan:
- Properti wajib tersedia.
- Tipe data sesuai.
- Nilai numerik berada dalam rentang yang sah.
- Identitas proyek dan referensi entitas valid.
- Koordinat blueprint berada di dalam dimensi ruangan.
- Jumlah barang tidak negatif.
- Action items memiliki divisi atau tujuan yang dapat dipetakan.

## 27.2 Perhitungan oleh kode Dart

Perhitungan berikut tidak dilakukan oleh AI:
- Total RAB dan subtotal.
- Pagu dan selisih anggaran.
- Saldo kas.
- Jumlah barang dan total kuantitas.
- Progress divisi.
- Timer sesi dan selisih rundown.
- Pergeseran jadwal.
- Perhitungan stok masuk/keluar.

AI dapat memberikan saran, tetapi angka final dihitung kode.

## 27.3 Versi dan audit perubahan

Untuk data penting, catat:
- Siapa yang membuat.
- Siapa yang mengubah.
- Waktu pembuatan/perubahan.
- Versi data jika keluaran AI digenerate ulang.
- Status draf, ditinjau, disetujui, atau dipublikasikan.

---

# 28. Keamanan, Privasi, dan Batasan

## 28.1 Autentikasi dan otorisasi

- Supabase Auth mendukung login Google dan email.
- Semua tabel proyek harus memiliki relasi project_id yang dapat diperiksa.
- RLS harus membatasi setiap query dan mutation.
- AI Gateway harus memeriksa identitas serta akses pengguna sebelum mengambil konteks.
- Service-role key tidak boleh dikirim ke aplikasi.

## 28.2 Privasi catatan rapat

- Aplikasi tidak merekam suara rapat dan tidak menerima unggahan audio rapat.
- Catatan rapat internal divisi hanya dapat dibaca anggota divisi tersebut dan pihak yang diizinkan (default: Ketua).
- Catatan Rapat Koordinasi hanya dapat dibaca Ketua, Koorlap, dan koordinator; bagian divisi diteruskan sesuai izin.
- Lampiran catatan rapat mengikuti kebijakan akses file (28.5).
- Data pribadi anggota (kehadiran, nama PIC) tidak ikut disalin ketika proyek dijadikan sumber proyek baru.

## 28.3 Data keuangan dan insiden

- Bukti nota dan data reimbursement dibatasi ke pengaju, Bendahara, dan pihak berwenang.
- Laporan pelanggaran dibatasi ke Keamanan, Ketua, dan Koorlap.
- Jangan menyimpan identitas sensitif yang tidak diperlukan.
- Retensi data setelah proyek selesai perlu ditetapkan.

## 28.4 Akses media dan lokasi

- Gunakan System Photo Picker atau mekanisme pemilih media yang sesuai.
- Hindari izin akses penyimpanan yang luas jika tidak diperlukan.
- Kamera/media hanya digunakan ketika pengguna memulai tindakan yang relevan.
- GPS hanya digunakan berdasarkan permintaan pengguna, bukan tracking latar belakang.

## 28.5 Keamanan file

- File disimpan pada bucket dan path yang terstruktur berdasarkan project_id.
- Akses file harus diperiksa melalui kebijakan backend.
- Nama file dan tipe MIME divalidasi.
- Batas ukuran file diterapkan sebelum upload.
- URL file sensitif tidak dibagikan secara publik tanpa keputusan yang jelas.

## 28.6 Perlindungan data pribadi

Tim perlu menyediakan pemberitahuan privasi yang menjelaskan jenis data yang dikumpulkan, tujuan, akses, penyimpanan, retensi, dan cara menghubungi pengelola aplikasi. Kebijakan harus disesuaikan dengan ketentuan pelindungan data yang berlaku.

---

# 29. Teknologi dan Dependensi

## 29.1 Stack utama

| Lapisan | Teknologi | Fungsi |
|---|---|---|
| Mobile UI | Flutter | Antarmuka aplikasi Android |
| Bahasa | Dart | Model, validasi, state, dan logika aplikasi |
| Auth | Supabase Auth | Login Google/email dan sesi pengguna |
| Database | PostgreSQL melalui Supabase | Data proyek, divisi, tugas, jadwal, dan transaksi |
| File storage | Supabase Storage | Lampiran catatan rapat, dokumen, nota, sertifikat, dan file proyek |
| Realtime | Supabase Realtime | Pembaruan rundown, chat, status, dan data bersama |
| Backend AI | Supabase Edge Functions | Gateway AI dan pengelolaan secret API |
| Blueprint | `flutter_svg` | Render koordinat JSON menjadi denah SVG |
| Deep link | `app_links` | Memproses undangan proyek |
| Spreadsheet | `excel` | Impor dan ekspor `.xlsx`/`.csv` sesuai kemampuan paket |
| Media | `image_picker` | Memilih foto nota dan media |
| Local notifications | `flutter_local_notifications` | Alarm tugas dan pengingat lokal |

## 29.2 Layanan AI

| Layanan | Peran |
|---|---|
| Groq Llama | Pemahaman bahasa, contextual Q&A, narasi evaluasi, draf teks |
| Gemini API | Cadangan lapisan Persepsi dan Bahasa |
| Jev AI | Lapisan Pengambil Keputusan utama |
| OpenRouter | Cadangan LLM terstruktur |

Ketersediaan, endpoint, model ID, batas kuota, dan ketentuan setiap penyedia harus diuji saat implementasi. Jangan menanam nama model/endpoint yang belum diverifikasi sebagai nilai permanen.

## 29.3 Perangkat pengembangan

- Komputer/laptop untuk Flutter SDK, Android SDK, IDE, dan Git.
- Minimal satu perangkat Android fisik; lebih baik menguji pada beberapa perangkat dengan akun berbeda.
- Koneksi internet untuk Supabase dan layanan AI.
- Repository Git untuk kolaborasi.
- Akun Supabase dan akun penyedia AI.
- Akun Google Play Console untuk tahap distribusi jika diperlukan.

---

# 30. Arsitektur Aplikasi Flutter dengan MVC

AIEM menggunakan MVC untuk memisahkan data, logika alur, dan tampilan.

## 30.1 Model

Model merepresentasikan data dan aturan validasi dasar:
- User dan profil.
- Project dan membership.
- Division dan capability modules.
- Task dan reminder.
- Blueprint.
- Logistics.
- Finance.
- Rundown.
- Pubdok.
- Documents, communications, and records.

## 30.2 View

View bertanggung jawab menampilkan:
- Halaman autentikasi.
- Project Switcher.
- Create Project Wizard.
- Lima tab utama.
- Workspace divisi dinamis.
- Form dan modal universal.
- Komponen blueprint, progress, dan status.

View tidak boleh menyimpan rahasia API atau menghitung total keuangan sendiri.

## 30.3 Controller

Controller mengatur alur dan menghubungkan View dengan Model/Repository/backend:
- Auth dan project membership.
- AI Gateway request.
- Pipeline sinkronisasi lintas divisi.
- Rundown dan timer.
- Excel import/export.
- Notification scheduling.

## 30.4 Alur MVC sederhana

```text
User Action
    |
    v
View (Flutter Widget)
    |
    v
Controller
    |
    +----> Model / Validation
    |
    +----> Supabase / AI Gateway
    |
    v
Updated State / Result
    |
    v
View Rebuild
```

---

# 31. Struktur Folder Flutter

Struktur awal yang digunakan:

```text
aiem_app/
├── pubspec.yaml
└── lib/
    ├── main.dart
    ├── config/
    │   └── app_constants.dart
    ├── models/
    │   ├── user_project_model.dart
    │   ├── task_timer_model.dart
    │   ├── meeting_note_model.dart
    │   ├── project_evaluation_model.dart
    │   ├── blueprint_model.dart
    │   ├── logistics_model.dart
    │   ├── finance_model.dart
    │   ├── rundown_model.dart
    │   ├── pubdok_model.dart
    │   └── comms_docs_model.dart
    ├── controllers/
    │   ├── auth_project_controller.dart
    │   ├── ai_gateway_controller.dart
    │   ├── meeting_note_controller.dart
    │   ├── project_evaluation_controller.dart
    │   ├── pipeline_sync_controller.dart
    │   ├── rundown_timer_controller.dart
    │   ├── finance_excel_controller.dart
    │   └── notification_controller.dart
    └── views/
        ├── auth/
        │   ├── login_view.dart
        │   ├── project_switcher_view.dart
        │   ├── create_project_wizard.dart
        │   └── invite_confirm_dialog.dart
        ├── tabs/
        │   ├── home_command_view.dart
        │   ├── division_workspace_view.dart
        │   ├── rundown_live_view.dart
        │   ├── chat_hub_view.dart
        │   └── ai_docs_vault_view.dart
        └── widgets/
            ├── blueprint_svg_canvas.dart
            ├── universal_action_modal.dart
            └── division_progress_card.dart
```

Struktur dapat memiliki file pendukung kecil (misalnya validator atau helper) bila dibutuhkan, tetapi pembagian Model–View–Controller tetap dipertahankan. Jangan membuat banyak lapisan baru hanya untuk memecah file tanpa kebutuhan.

---

# 32. Model Data dan Rancangan Database

Bagian ini merupakan **peta entitas logis** untuk menyusun ERD dan tabel PostgreSQL. Nama tabel dan kolom final harus dikunci saat membuat ERD/SQL, tetapi hubungan data berikut harus dipertahankan.

## 32.1 Entitas inti

| Entitas logis | Isi utama |
|---|---|
| Profiles | Profil akun, username, nama, foto, preferensi dasar |
| Projects | Nama acara, deskripsi, tanggal, lokasi opsional, status, pembuat |
| Project Members | Hubungan user-project, peran, divisi, koordinator, status anggota |
| Divisions | Nama divisi, project_id, koordinator, `function_tags`, status, `archived_at` |
| Division Modules | Daftar modul yang diaktifkan untuk divisi |
| Division Structure Log | Operasi ganti nama/gabung/pecah/pindah anggota, pelaku, waktu, dari → ke |
| Invite Tokens | Token undangan koordinator/anggota, divisi tujuan, masa berlaku, status |
| Tasks | Judul, detail, divisi, status, prioritas, tenggat, `relative_deadline` (untuk templat), pembuat, `source_type`, `source_id` |
| Task Assignments | Pengguna/PIC yang ditugaskan pada task |
| Task Reminders | Waktu alarm, penerima, status penjadwalan |
| Task Requests | Divisi peminta, divisi tujuan, task terkait, status (`diminta`/`diterima`/`ditolak`), alasan |
| Task Dependencies | `task_id`, `depends_on_task_id` |
| Note Templates | Nama, jenis catatan, definisi blok (JSON), bawaan sistem atau buatan proyek |
| Meeting Notes | Judul, jenis, project_id, `division_id` (null untuk rapat umum/koordinasi), `template_id`, tanggal, tempat, visibilitas, status (`draft`/`published`), versi, penulis |
| Meeting Note Sections | `note_id`, jenis blok, `division_id` (untuk pembahasan per divisi), isi |
| Meeting Attendees | `note_id`, `user_id`, status hadir |
| Meeting Decisions | `note_id`, nomor, isi, `division_id` terkait (opsional) |
| Meeting Action Items | `note_id`, deskripsi, `division_id`, `pic_user_id`, deadline, `task_id` setelah dikonversi |
| Document Requests | Jenis surat, pemohon, status, draf, approval |
| Project Documents | File proyek, kategori, visibility, pemilik, versi |
| Blueprint Layouts | Dimensi ruang, shape, koordinat JSON, status konfirmasi, versi |
| Blueprint Elements | ID elemen, tipe, ukuran, posisi, quantity |
| Logistics Items | Item, kategori biaya, sumber, harga, status, quantity, ID sumber blueprint |
| Budget Items | Pos RAB, divisi, estimasi, realisasi, status persetujuan |
| Finance Transactions | Pemasukan, pengeluaran, saldo referensi, kategori, bukti |
| Reimbursements | Pengaju, divisi, nota, nominal, approval, status bendahara |
| Rundown Sessions | Jadwal umum/inti, kategori sesi, durasi, waktu aktual, delta, status |
| Schedule Change Log | Sesi, waktu lama, waktu baru, alasan, pengubah |
| Session Responsibilities | Divisi/PIC teknis per sesi |
| Session Readiness | Checklist kesiapan per divisi/sesi |
| Pubdok Requests | Request desain/materi visual, tenggat, status, tautan hasil |
| Shot List Items | Momen foto/video per sesi rundown dan status pengambilan |
| Publication Links | Jadwal publikasi, platform, URL posting, URL folder dokumentasi |
| Medical Supplies | Daftar perlengkapan P3K, rekomendasi, stok, penggunaan |
| Incident Reports | Kategori, waktu/lokasi, ringkasan, tindakan, visibility |
| Chat Rooms | Jenis room, project_id, divisi/anggota yang terikat |
| Chat Messages | Isi pesan, pengirim, room, waktu |
| Certificates | File sertifikat, penerima, status distribusi |
| Project Exports | Metadata arsip/ekspor proyek |
| Project Evaluations | Snapshot metrik (JSON), narasi AI opsional, status tinjau, peninjau |
| Project Lineage | `project_id` baru, `source_project_id`, daftar hal yang disalin |

Entitas dapat digabung atau dipisah melalui normalisasi database, tetapi jangan menghilangkan hubungan dan batas akses yang dijelaskan. Jumlah tabel final ditentukan melalui ERD; tidak perlu mengejar jumlah tertentu.

## 32.2 Relasi utama

- Satu user dapat tergabung pada banyak project melalui Project Members.
- Satu project memiliki banyak divisions.
- Satu division memiliki banyak anggota, modules, tasks, dan operational records.
- Task dapat berasal dari action item catatan rapat, templat proyek sebelumnya, atau dibuat manual.
- Satu Meeting Note memiliki banyak Sections, Attendees, Decisions, dan Action Items.
- Meeting Action Item dapat menautkan satu Task setelah dikonversi.
- Task dapat memiliki Task Request (antar-divisi) dan banyak Task Dependencies.
- Rundown Session memiliki banyak Schedule Change Log.
- Satu project memiliki paling banyak satu Project Evaluation final dan dapat menjadi sumber banyak project baru melalui Project Lineage.
- Blueprint memiliki banyak Blueprint Elements.
- Blueprint Element dapat menghasilkan/menautkan Logistics Item.
- Logistics Item berbiaya dapat ditautkan ke Budget Item.
- Medical Supplies dapat memiliki transaksi/biaya sendiri yang masuk ke RAB.
- Rundown Session dapat memiliki banyak Session Responsibilities dan Session Readiness.
- Satu Chat Room memiliki banyak Chat Messages.
- Project Documents, meeting notes, receipt, certificates, dan reports memiliki project_id dan metadata akses.

## 32.3 Supabase Storage

Bucket dan folder perlu dikelompokkan berdasarkan fungsi dan hak akses, misalnya:
- `meeting-attachments`
- `project-documents`
- `reimbursement-receipts`
- `certificates`
- `pubdok-assets`
- `event-documentation-links` (metadata tautan; file mentah dapat berada di penyimpanan eksternal)

Nama bucket final dapat disederhanakan, tetapi izin akses dan pemisahan file sensitif harus dipertahankan.

## 32.4 Row-Level Security

RLS wajib diterapkan untuk:
- Memastikan user hanya membaca data proyek tempat ia menjadi anggota.
- Membatasi pengelolaan divisi kepada koordinator/role yang berwenang.
- Membatasi dokumen keuangan dan nota.
- Membatasi catatan pelanggaran.
- Membatasi data medis bila memuat informasi yang sensitif.
- Membatasi ruang chat berdasarkan membership.
- Membatasi catatan rapat internal divisi dan rapat koordinasi sesuai visibilitasnya.
- Membatasi penggunaan proyek lama sebagai sumber proyek baru kepada Ketua/pengguna yang berwenang.
- Menegakkan akses AI Gateway pada data proyek yang boleh dilihat peminta.

---

# 33. Alur Data dan Integrasi

## 33.1 Rapat ke tugas

```text
Pilih Template Catatan Rapat
       |
       v
Isi Kehadiran, Pembahasan per Divisi, Keputusan, Action Item
       |
       v
Simpan Draf
       |
       v
Publikasikan Catatan
       |
       +--> Tampilan per Divisi (Divisi Saya > Catatan Rapat)
       |
       v
Action Item --> Task per Divisi (referensi ke catatan asal)
       |
       v
Koordinator/Anggota Menyesuaikan Checklist
```

## 33.2 Blueprint ke Logistik ke RAB

```text
Dimensi + Kebutuhan Ruang
       |
       v
Jev AI: Blueprint JSON
       |
       v
Validasi Dart
       |
       v
SVG Preview
       |
       v
Production Confirm
       |
       v
Smart Upsert ke Logistik
       |
       +--> Pengadaan Beli/Sewa --> Draft RAB Bendahara
       |
       +--> Aset Pinjam/Tersedia --> Checklist & Check-Out/Check-In
```

## 33.3 Kebutuhan Medis ke RAB

```text
Jumlah Peserta + Durasi + Kondisi Lokasi
       |
       v
Jev AI: Rekomendasi P3K Dasar
       |
       v
Medis Review & Confirm
       |
       v
Daftar Pembelian/Stock Medis
       |
       v
Estimasi Biaya ke RAB Bendahara
       |
       v
Monitoring Stok saat Acara
```

Obat dan isi P3K dibeli/dikelola oleh Medis. Perlengkapan fasilitas fisik pos medis dapat diajukan kepada Logistik.

## 33.4 Rundown ke live update

```text
Acara Menyusun Rundown
       |
       v
Divisi Teknis Menandai Kesiapan
       |
       v
Koorlap Memulai Sesi
       |
       v
Timer + Status Sesi Aktif
       |
       +--> Selesai Lebih Cepat: Negative Delta / Buffer
       |
       +--> Overtime: Positive Delta / Delay Shift
       |
       v
Supabase Realtime
       |
       v
Pembaruan ke Perangkat Seluruh Panitia
```

## 33.5 Rundown ke Pubdok

Setiap sesi dapat menjadi sumber daftar momen dokumentasi. Pubdok memeriksa dan melengkapi daftar shot sebelum digunakan.

## 33.6 Reimbursement

Pengajuan dari anggota → validasi apakah sesuai pos RAB → jika di luar/melebihi anggaran, minta persetujuan koordinator → Bendahara memeriksa bukti → transaksi dicatat.

## 33.7 Permintaan tugas antar-divisi

Divisi peminta membuat tugas untuk divisi tujuan → status Diminta → koordinator tujuan menerima (menunjuk PIC) atau menolak dengan alasan → status terlihat oleh divisi peminta → waktu respons tercatat untuk evaluasi.

## 33.8 Evaluasi ke proyek berikutnya

```text
Proyek Ditutup
       |
       v
Dart/SQL Menghitung Snapshot Evaluasi
       |
       +--> Catatan Evaluasi dari Divisi
       |
       v
(Opsional) AI Menyusun Narasi Rekomendasi --> Ketua Meninjau
       |
       v
Snapshot Disimpan (Index-Once)
       |
       v
Create Project Wizard: Dari Event Sebelumnya
       |
       +--> Struktur divisi + function_tags + modul
       +--> Templat tugas dengan deadline relatif
       +--> Rundown dengan durasi yang disesuaikan
       +--> Template catatan rapat
       |
       v
Kartu "Pelajaran dari Event Sebelumnya" di Beranda proyek baru
```

---

# 34. Use Case Sistem

Use case berikut mendeskripsikan tujuan fungsi sistem. Daftar ini menjadi acuan untuk use case diagram, pengujian, dan pembagian modul. Satu use case dapat melibatkan beberapa aktor/peran.

## UC-01 — Autentikasi dan Pengelolaan Project Switcher

**Aktor:** Pengguna.  
**Tujuan:** Masuk ke aplikasi dan memilih proyek yang dapat diakses.

**Prakondisi:** Pengguna memiliki akun atau dapat mendaftar.

**Alur utama:**
1. Pengguna membuka aplikasi.
2. Pengguna login dengan Google atau email.
3. Sistem memvalidasi sesi melalui Supabase Auth.
4. Sistem memuat daftar proyek aktif dan arsip milik pengguna.
5. Pengguna memilih proyek atau memulai pembuatan proyek baru.

**Alur alternatif:** Jika jaringan bermasalah, sistem menampilkan pesan yang jelas dan tidak membuka data proyek yang belum berhasil diverifikasi.

**Pascakondisi:** Pengguna berada pada Project Switcher atau proyek yang dipilih.

## UC-02 — Membuat Proyek dan Menentukan Struktur Divisi

**Aktor:** Ketua Pelaksana.  
**Tujuan:** Membuat ruang kerja acara dari template atau struktur kustom.

**Prakondisi:** Pengguna login dan memilih Buat Proyek Baru.

**Alur utama:**
1. Ketua mengisi nama acara, deskripsi, tanggal, dan lokasi opsional.
2. Ketua memilih template Acara Besar/PKKMB, Seminar/Workshop, Kompetisi/Pameran, Kustom, atau Dari Event Sebelumnya (UC-17).
3. Sistem menampilkan divisi dan modul awal.
4. Ketua menambah, menghapus, atau mengganti nama divisi jika diperlukan.
5. Ketua memilih tag fungsi dan modul kemampuan tiap divisi.
6. Sistem membuat proyek dan menetapkan pembuat sebagai Ketua Pelaksana.
7. Sistem menampilkan workspace proyek yang baru dibuat.

**Alur alternatif:**
- Divisi yang belum memiliki anggota tetap dapat digunakan atau diuji melalui Mode Simulasi Peran.
- Jika struktur divisi berubah di tengah proyek, Ketua mengganti nama, menggabung, memecah, atau memindahkan anggota divisi; sistem memindahkan data berdasarkan `division_id` dan mencatat Division Structure Log.

**Pascakondisi:** Proyek siap digunakan tanpa membutuhkan data eksternal komunitas.

## UC-03 — Undangan Koordinator dan Anggota melalui Deep Link

**Aktor:** Ketua Pelaksana, Koordinator Divisi, calon anggota.  
**Tujuan:** Mengundang orang ke proyek dengan akses sesuai peran.

**Alur utama:**
1. Ketua membuat tautan undangan koordinator dan memilih divisi.
2. Koordinator menerima dan mengonfirmasi undangan.
3. Koordinator membuat tautan undangan untuk anggota divisinya.
4. Penerima membuka tautan, memasang aplikasi bila perlu, login, dan melihat dialog konfirmasi.
5. Penerima menekan Terima Join.
6. Sistem memvalidasi token dan membuat membership.

**Alur alternatif:** Token kedaluwarsa, dicabut, atau tidak sesuai peran ditolak dengan pesan yang sesuai.

**Pascakondisi:** Pengguna tergabung dengan hak akses yang tepat.

## UC-04 — Mode Simulasi Peran

**Aktor:** Ketua Pelaksana.  
**Tujuan:** Menguji workspace divisi yang belum memiliki anggota.

**Alur utama:** Ketua mengaktifkan mode simulasi, memilih peran uji, lalu meninjau tampilan fitur sesuai peran tersebut.

**Ketentuan:** Audit log tetap mencatat akun asli yang melakukan tindakan. Mode simulasi bukan mekanisme untuk melewati keamanan data.

## UC-05 — Membuat Catatan Rapat dan Tugas dari Rapat

**Aktor:** Sekretaris; anggota/koordinator divisi untuk rapat internal.  
**Tujuan:** Mencatat hasil rapat dengan template dan membagikan action item sebagai tugas divisi.

**Prakondisi:** Pengguna memiliki hak menulis catatan untuk jenis rapat tersebut.

**Alur utama:**
1. Penulis memilih jenis catatan (Pleno/Umum, Koordinasi, Internal Divisi, atau Evaluasi) dan template.
2. Penulis mengisi informasi rapat dan memilih kehadiran dari daftar anggota.
3. Penulis mengisi agenda, pembahasan per divisi, dan keputusan.
4. Penulis mengisi Action Item: deskripsi, divisi, PIC, dan deadline.
5. Catatan disimpan sebagai draf.
6. Penulis memublikasikan catatan.
7. Setiap divisi melihat bagian yang relevan di Divisi Saya > Catatan Rapat.
8. Action Item dikonversi menjadi tugas di workspace divisi terkait.

**Alur alternatif:**
- Jika koneksi terputus, draf disimpan lokal dan disinkronkan ketika koneksi tersedia.
- Jika Action Item diubah setelah dikonversi, sistem menandai perbedaan untuk ditinjau tanpa menimpa tugas.

**Pascakondisi:** Catatan rapat tersimpan dengan versi, dan tugas terdistribusi ke divisi tujuan.

## UC-06 — Permintaan Surat dan Persetujuan Internal

**Aktor:** Divisi pemohon, Sekretaris, Ketua Pelaksana.  
**Tujuan:** Memproses surat resmi melalui satu antrean.

**Alur utama:**
1. Divisi mengirim permintaan melalui UniversalActionModal.
2. Sekretaris menerima permintaan dan menyiapkan berkas draf.
3. Sekretaris mengajukan draf ke Ketua.
4. Ketua menyetujui atau mengembalikan untuk revisi.
5. Jika disetujui, sistem memberi stempel validasi digital internal.
6. Surat final tersedia bagi pemohon sesuai hak akses.

**Pascakondisi:** Surat dan status persetujuan tersimpan di Brankas Dokumen.

## UC-07 — Membuat Blueprint Denah 2D dan Mengirim Kebutuhan ke Logistik

**Aktor:** Production.  
**Tujuan:** Menyusun denah dan menghasilkan daftar elemen kebutuhan.

**Alur utama:**
1. Production mengisi dimensi, bentuk lokasi, dan kebutuhan zona.
2. Production berkonsultasi dengan AI.
3. Jev AI menghasilkan koordinat JSON.
4. Sistem memvalidasi skema dan batas koordinat.
5. SVG merender blueprint.
6. Production memberi instruksi revisi melalui chat AI bila perlu.
7. Production mengonfirmasi denah.
8. Daftar elemen dikirim ke Logistik melalui smart upsert.

**Alur alternatif:** Jika AI gagal, Production dapat memakai kanvas grid sederhana untuk menyusun elemen dasar secara manual.

**Pascakondisi:** Blueprint final tersedia dan elemen kebutuhan masuk ke Logistik tanpa menimpa data yang telah diisi.

## UC-08 — Mengelola Inventaris dan Pengadaan Logistik

**Aktor:** Logistik.  
**Tujuan:** Mencatat kebutuhan, sumber barang, biaya, dan kesiapan.

**Alur utama:**
1. Logistik membuka daftar kebutuhan dari blueprint/divisi lain.
2. Logistik menentukan kategori Beli, Sewa, Pinjam, atau Tersedia.
3. Barang Beli/Sewa diberi estimasi biaya dan masuk draft RAB.
4. Barang Pinjam mencatat asal sumber dan tidak masuk RAB jika tanpa biaya.
5. Logistik memperbarui status kesiapan.
6. Logistik mencatat Check-Out dan Check-In aset pinjaman.

**Pascakondisi:** Kesiapan barang dapat dipantau dan biaya pengadaan tercatat pada RAB.

## UC-09 — Mengelola RAB, Kas, Reimbursement, dan Spreadsheet

**Aktor:** Bendahara, semua anggota sebagai pengaju.  
**Tujuan:** Mengonsolidasikan anggaran dan mencatat transaksi.

**Alur utama:**
1. Bendahara meninjau pengajuan dan sinkronisasi dari Logistik/Medis.
2. Bendahara meminta saran efisiensi AI bila diperlukan.
3. Bendahara memilih perubahan secara manual.
4. Dart menghitung ulang total, selisih, dan saldo.
5. Anggota mengajukan nota reimbursement.
6. Jika pengajuan di luar/melebihi RAB, koordinator menyetujui dahulu.
7. Bendahara memverifikasi nota dan mencatat transaksi.
8. Bendahara dapat mengimpor/mengekspor spreadsheet.

**Pascakondisi:** RAB dan buku kas memiliki catatan yang dapat ditelusuri.

## UC-10 — Menyusun Rundown dan Checklist Kesiapan

**Aktor:** Divisi Acara, seluruh divisi teknis.  
**Tujuan:** Menyediakan jadwal umum dan teknis yang sama bagi semua panitia.

**Alur utama:**
1. Acara mengunggah konsep dan membuat sesi.
2. Sistem menyediakan tampilan Umum dan Panitia Inti.
3. Acara memberi penanggung jawab teknis untuk setiap sesi.
4. Divisi terkait mengisi status kesiapan.
5. Sistem menampilkan ringkasan kesiapan.

**Pascakondisi:** Seluruh panitia memiliki acuan jadwal dan tanggung jawab teknis.

## UC-11 — Mengendalikan Live Rundown dan Pergeseran Jadwal

**Aktor:** Koorlap; Ketua sebagai pengambil alih.  
**Tujuan:** Menangani sesi yang lebih cepat atau terlambat.

**Alur utama:**
1. Koorlap memulai sesi.
2. Sistem menyorot sesi aktif dan menjalankan timer.
3. Jika sesi lebih cepat, sistem mencatat delta negatif dan menawarkan maju jadwal atau simpan buffer.
4. Jika sesi melewati waktu rencana, sistem menampilkan overtime positif.
5. Koorlap menentukan durasi pergeseran sisa jadwal.
6. Supabase Realtime mengirim perubahan ke perangkat panitia.

**Pascakondisi:** Semua perangkat memiliki rundown terkini dan histori pergeseran tersimpan.

## UC-12 — Mengelola Permintaan Desain, Shot-List, dan Publikasi

**Aktor:** Pubdok dan divisi pemohon.  
**Tujuan:** Mengatur bahan visual dan dokumentasi acara.

**Alur utama:**
1. Divisi mengajukan permintaan desain.
2. Pubdok mengelola antrean dan tenggat.
3. Pubdok mengelola shot-list yang diturunkan dari rundown.
4. Pubdok mencatat kalender publikasi.
5. Pubdok menyimpan tautan postingan dan folder dokumentasi.
6. AI membantu menyusun draf caption/rilis pers.
7. Pubdok meninjau dan memublikasikan konten di platform terkait secara manual.

**Pascakondisi:** Permintaan, progres, tautan publikasi, dan dokumentasi tercatat.

## UC-13 — Merencanakan P3K dan Mengelola Penanganan Awal

**Aktor:** Medis.  
**Tujuan:** Merencanakan perlengkapan P3K dasar dan memantau stok.

**Alur utama:**
1. Medis mengisi estimasi peserta, durasi, dan tipe lokasi.
2. AI menyarankan daftar P3K dasar.
3. Medis meninjau dan mengonfirmasi kebutuhan.
4. Medis mengelola pembelian dan stok obat/perlengkapan P3K.
5. Estimasi pengeluaran dikirim ke RAB.
6. Saat acara, Medis mencatat penggunaan dan melihat stok tersisa.
7. AI menyediakan panduan pertolongan pertama non-klinis dan jalur rujukan.

**Pascakondisi:** Kebutuhan P3K terencana dan penggunaan stok tercatat.

## UC-14 — Tata Tertib, Pelanggaran, dan Siaran Darurat

**Aktor:** Keamanan, Ketua, Koorlap, seluruh panitia sebagai pelapor.  
**Tujuan:** Mengelola tata tertib dan komunikasi prosedural darurat.

**Alur utama:**
1. Keamanan mengunggah tata tertib.
2. Ketua menyetujui atau mengembalikan untuk revisi.
3. Dokumen yang disetujui tersedia bagi panitia.
4. Keamanan mencatat insiden/pelanggaran secara terbatas.
5. Panitia melaporkan kondisi darurat melalui saluran khusus.
6. Beranda menampilkan banner darurat.

**Pascakondisi:** Tata tertib, catatan insiden, dan instruksi darurat terdokumentasi.

## UC-15 — AI Kontekstual, Brankas Dokumen, dan Penutupan Proyek

**Aktor:** seluruh anggota; Ketua untuk penutupan.  
**Tujuan:** Mendapat bantuan operasional, mengakses dokumen, dan menyelesaikan proyek.

**Alur utama:**
1. Pengguna membuka Asisten AI.
2. Sistem menyusun konteks proyek yang boleh diakses pengguna.
3. AI menjawab pertanyaan sesuai peran dan menolak konteks di luar proyek.
4. Pengguna membuka dokumen sesuai hak akses.
5. Setelah acara selesai, sistem menghitung metrik proyek dan snapshot evaluasi.
6. AI menyusun draf ringkasan laporan akhir (opsional, sesuai kuota).
7. Ketua meninjau hasil, mengunggah sertifikat, dan menandai proyek selesai.
8. Anggota mengekspor arsip yang diizinkan.
9. Proyek masuk arsip.

**Pascakondisi:** Dokumen dan data akhir tersimpan, serta proyek dapat diarsipkan.

## UC-16 — Permintaan Tugas Antar-Divisi

**Aktor:** Anggota/koordinator divisi peminta, Koordinator divisi tujuan.  
**Tujuan:** Meminta pekerjaan kepada divisi lain secara tercatat.

**Alur utama:**
1. Divisi peminta membuat tugas dan memilih divisi tujuan.
2. Tugas berstatus Diminta dan muncul di workspace divisi tujuan serta di Beranda.
3. Koordinator divisi tujuan menerima dan menunjuk PIC, atau menolak dengan alasan.
4. Divisi peminta melihat status tugas sampai selesai.

**Alur alternatif:** Jika tugas menunggu tugas lain, pengguna menandai ketergantungan dan tugas tersebut tampil sebagai blocker.

**Pascakondisi:** Permintaan, respons, dan waktu respons tercatat.

## UC-17 — Evaluasi Proyek dan Membuat Proyek dari Event Sebelumnya

**Aktor:** Ketua Pelaksana; koordinator divisi untuk Catatan Evaluasi.  
**Tujuan:** Memakai data event yang selesai untuk memperbaiki event berikutnya.

**Alur utama:**
1. Saat proyek ditutup, Dart/SQL menghitung snapshot evaluasi (tugas, koordinasi, rundown, rapat, anggaran jika aktif).
2. Divisi mengisi Catatan Evaluasi.
3. AI menyusun narasi rekomendasi (opsional) dan Ketua meninjau.
4. Snapshot disimpan sebagai Project Evaluation.
5. Pada proyek baru, Ketua memilih Dari Event Sebelumnya.
6. Ketua memilih hal yang disalin: struktur divisi, templat tugas, rundown, template catatan.
7. Sistem menghitung deadline relatif dan durasi rundown yang disarankan.
8. Ketua meninjau lalu membuat proyek.
9. Beranda proyek baru menampilkan kartu Pelajaran dari Event Sebelumnya.

**Alur alternatif:** Jika AI tidak tersedia, temuan dibuat dari aturan sederhana di Dart.

**Pascakondisi:** Proyek baru terbentuk dengan Project Lineage ke proyek sumber, tanpa menyalin data pribadi.

---

# 35. User Scenario dari Awal hingga Akhir

Bagian ini menggambarkan perjalanan nyata pengguna. Nama tokoh berikut adalah contoh untuk membantu memahami alur, bukan akun atau data yang wajib dipakai.

## Fase 0 — Inisiasi dan Struktur Kepanitiaan

### US-01 — Ketua Membuat Proyek

Raka login menggunakan akun Google, membuka Project Switcher, lalu memilih Buat Proyek Acara Baru. Ia mengisi nama acara Seminar Nasional Ilmu Komputer, tanggal, deskripsi, dan lokasi. Raka memilih template Seminar/Workshop, kemudian memeriksa daftar divisi dan modul yang disiapkan. Setelah menekan Buat Proyek, sistem membuat proyek baru dan menetapkan Raka sebagai Ketua Pelaksana.

### US-02 — Ketua Menentukan Struktur dan Mengundang Koordinator

Raka memeriksa struktur divisi. Ia dapat mengganti nama, menambah, menghapus, atau mengaktifkan modul yang dibutuhkan. Setelah struktur disetujui, ia membuat tautan undangan untuk Koordinator Divisi. Divisi yang belum memiliki anggota tetap tersedia dan dapat dikelola sementara melalui mode simulasi bila diperlukan.

### US-03 — Koordinator Menerima Undangan dan Mengundang Anggota

Nabila menerima tautan undangan Sekretaris. Jika AIEM belum terpasang, tautan mengarahkan Nabila ke halaman unduh. Setelah memasang aplikasi dan login, token undangan dipulihkan dan dialog konfirmasi menampilkan nama proyek serta peran. Setelah diterima, Nabila masuk ke workspace Sekretaris dan dapat mengundang anggota divisinya.

## Fase 1 — Perencanaan dan Otomatisasi Pra-Acara

### US-04 — Sekretaris Mencatat Rapat dan Membagikan Tugas

Saat rapat perdana, Nabila membuka template Rapat Pleno. Ia mencentang kehadiran dari daftar anggota, mengisi pembahasan untuk divisi Acara, Logistik, dan Pubdok, lalu menuliskan tiga keputusan. Di tabel Action Item ia menambahkan "Booking aula" untuk Logistik dengan PIC Sari dan deadline H-21. Setelah rapat, Nabila memublikasikan catatan. Setiap divisi melihat bagiannya sendiri di Divisi Saya > Catatan Rapat, dan action item langsung muncul sebagai tugas. Minggu berikutnya, Divisi Logistik mengadakan rapat internal dan mencatatnya di ruang catatan divisinya sendiri.

### US-04b — Struktur Divisi Berubah

Dua minggu berjalan, panitia memutuskan menggabungkan Production ke dalam Divisi Acara. Raka memilih Gabung Divisi. Tugas, catatan, dan anggota Production pindah ke Acara, Production diarsipkan, dan progres Acara dihitung ulang dari modul yang kini dipegangnya.

### US-05 — Acara Menyusun Konsep dan Rundown

Dimas dari Divisi Acara mengunggah konsep dan tema. Ia menyusun rundown umum dari pukul 08.00 sampai 15.00 dan mengisi catatan teknis untuk panitia inti. Ia menetapkan divisi yang bertanggung jawab atas proyektor, audio, pendamping pemateri, dan dokumentasi pada setiap sesi.

### US-06 — Production Membuat Blueprint 2D

Fajar memasukkan ukuran aula kampus 20 m × 12 m, bentuk ruangan, panggung, booth, meja registrasi, area kursi, dan pos medis. Ia berdiskusi dengan AI untuk menyusun posisi elemen. Sistem menghasilkan koordinat JSON, memvalidasi ukuran, lalu merender denah hitam-putih. Jika layout perlu diubah, Fajar memberi instruksi lewat chat dan meminta versi baru. Setelah puas, Fajar mengonfirmasi denah dan mengirim daftar elemennya ke Logistik.

### US-07 — Logistik Mengelola Barang dan Status Pengadaan

Sari membuka daftar barang yang masuk dari Production dan permintaan divisi lain. Ia menandai kursi dan proyektor sebagai Pinjam dari Fakultas, papan nama sebagai Tersedia, serta tata suara sebagai Sewa. Barang Beli dan Sewa masuk ke draft RAB. Barang Pinjam dan Tersedia masuk ke tabel aset tanpa biaya. Sari menyiapkan checklist kesiapan dan pencatatan keluar-masuk.

### US-08 — Divisi Mengajukan Surat

Sari dari Logistik dan Fajar dari Production mengisi permintaan surat peminjaman aula dan alat. Permintaan masuk ke antrean Sekretaris. Nabila menyiapkan draf surat PDF dan mengajukannya kepada Raka. Raka menyetujui, sistem memberi stempel validasi internal, dan berkas final tersedia untuk pemohon.

### US-09 — Bendahara Mengonsolidasikan RAB

Tari membuka RAB yang memuat usulan seluruh divisi dan estimasi biaya Beli/Sewa dari Logistik serta kebutuhan Medis. Karena anggaran melebihi pagu, Tari meminta AI menganalisis alternatif penghematan. Ia memilih perubahan yang relevan. Dart menghitung ulang total dan selisih secara akurat.

### US-10 — Medis, Pubdok, dan Keamanan Melengkapi Kesiapan

Rina dari Medis memasukkan estimasi 150 peserta dalam ruangan. AI menyarankan daftar P3K dasar dan Rina memeriksa serta mengonfirmasi. Medis mengelola pembelian obat dan stoknya sendiri. Bagas dari Pubdok menyusun jadwal unggahan dan shot-list berdasarkan rundown. Gilang dari Keamanan mengunggah tata tertib dan mengajukannya ke Ketua untuk disahkan.

## Fase 2 — Validasi Menjelang Hari-H

### US-11 — Ketua Memantau Progress

Pada H-1, Raka membuka Beranda dan memeriksa progress setiap divisi. Ia melihat Logistik masih memiliki dua item yang belum siap dan menghubungi koordinator terkait melalui ruang komunikasi yang tepat.

### US-12 — Divisi Memastikan Kesiapan Teknis

Sari mengambil barang pinjaman dari Fakultas, mencatat Check-Out, dan memperbarui status barang. Di halaman Rundown, setiap divisi menandai kesiapan audio, proyektor, pendamping pemateri, panggung, dan dokumentasi. Beranda menampilkan ringkasan kesiapan.

## Fase 3 — Eksekusi Hari-H

### US-13 — Koorlap Mengatasi Keterlambatan Rundown

Pembicara sesi pertama terlambat 15 menit. Koorlap membuka panel Update Acara dan menerapkan pergeseran +15 menit pada sisa jadwal. Sistem menghitung waktu mulai/selesai yang baru dan mengirim pembaruan realtime ke perangkat panitia. Sesi aktif tetap disorot.

### US-14 — Medis Menangani Kebutuhan P3K Awal

Seorang peserta merasa pusing dan lemas. Petugas Medis membuka panduan pertolongan pertama awal, mengikuti prosedur umum yang aman, mencatat penggunaan perlengkapan, dan melakukan rujukan bila kondisi memerlukan tenaga kesehatan. Aplikasi menampilkan disclaimer dan akses ke klinik/IGD.

### US-15 — Keamanan Mencatat Insiden dan Mengirim Siaran Darurat

Gilang mencatat pelanggaran tata tertib dengan kategori, waktu, lokasi, dan tindakan. Catatan hanya dapat dilihat pihak yang berwenang. Ketika hujan deras mengharuskan perubahan jalur, ia mengirim siaran darurat agar seluruh panitia menerima instruksi yang sama.

### US-16 — Anggota Mengajukan Reimbursement

Anggota Logistik membeli baterai mikrofon secara mendadak dan memfoto struk. Ia mengajukan reimbursement melalui modal universal. Sistem mencatat nama dan divisinya. Jika di luar RAB, koordinator divisi memberikan persetujuan sebelum pengajuan diteruskan ke Bendahara. Bendahara memverifikasi dan mencatat transaksi.

## Fase 4 — Pasca-Acara dan Penutupan

### US-17 — Divisi Menyelesaikan Arsip Operasional

Sari mencatat Check-In barang pinjaman. Bagas mengunggah tautan folder Google Drive dokumentasi dan mengarsipkan tautan postingan yang sudah tayang. Tari menyelesaikan saldo kas dan catatan transaksi. Semua divisi menuntaskan checklist akhir.

### US-18 — Ringkasan, Sertifikat, dan Arsip Proyek

Sistem mengumpulkan metrik proyek seperti ketepatan rundown, realisasi anggaran, penyelesaian tugas, waktu respons antar-divisi, kesiapan, dan catatan insiden. Dart menghitung angka dan menyimpan snapshot evaluasi. Setiap koordinator mengisi Catatan Evaluasi. AI menyusun draf narasi laporan kesuksesan acara dan rekomendasi. Ketua meninjau dan mengunggah sertifikat panitia, lalu menandai proyek selesai. Panitia dapat mengekspor dokumen yang diizinkan dan proyek masuk arsip.

### US-19 — Ketua Menyiapkan Event Berikutnya

Tahun berikutnya, Raka membuat proyek Seminar Nasional berikutnya dengan pilihan Dari Event Sebelumnya. Struktur divisi, templat tugas dengan deadline relatif, dan rundown ikut tersalin. Karena sesi materi tahun lalu rata-rata molor 12 menit, durasi sesi materi disarankan bertambah 10 menit. Beranda menampilkan kartu bahwa fungsi logistik rata-rata terlambat 4 hari, sehingga Raka memajukan deadline pengadaan.

---

# 36. Kebutuhan Fungsional

| ID | Kebutuhan | Kriteria ringkas |
|---|---|---|
| FR-01 | Login | Pengguna dapat masuk dengan Google/email. |
| FR-02 | Multi-project | Satu akun dapat mengakses beberapa proyek. |
| FR-03 | Project Switcher | Pengguna dapat berpindah proyek aktif dan arsip. |
| FR-04 | Project setup | Pengguna dapat membuat proyek dengan template atau kustom. |
| FR-05 | Divisi dinamis | Ketua dapat mengatur divisi dan modul. |
| FR-06 | Deep link | Undangan koordinator/anggota dapat diterima melalui tautan. |
| FR-07 | RBAC | Data dibatasi berdasarkan membership dan modul. |
| FR-08 | Simulasi peran | Mode demo dapat menguji workspace dengan audit identitas asli. |
| FR-09 | Checklist | Divisi dapat mengelola tugas dan PIC. |
| FR-10 | Reminder | Tugas dapat memiliki alarm individu atau divisi. |
| FR-11 | Meeting Notes | Catatan rapat bertemplate dapat dipublikasikan per divisi dan action item dapat dikonversi menjadi tugas. |
| FR-12 | Letter workflow | Permintaan, draf, revisi, approval, dan stempel internal tersimpan. |
| FR-13 | Blueprint | Koordinat JSON dapat divalidasi dan dirender sebagai SVG. |
| FR-14 | Blueprint sync | Elemen denah dapat disinkronkan ke Logistik secara aman. |
| FR-15 | Logistics | Item berbiaya dan tanpa biaya dikelola terpisah. |
| FR-16 | RAB | Data pengajuan dan sinkronisasi biaya dikonsolidasikan. |
| FR-17 | Reimbursement | Anggota dapat mengajukan nota sesuai aturan persetujuan. |
| FR-18 | Spreadsheet | Bendahara dapat impor/ekspor `.xlsx` dan `.csv`. |
| FR-19 | Rundown | Acara dapat membuat jadwal umum dan panitia inti. |
| FR-20 | Readiness | Divisi dapat mengonfirmasi kesiapan teknis sesi. |
| FR-21 | F1 Delta | Sistem menghitung waktu cepat/lambat dan pergeseran jadwal. |
| FR-22 | Pubdok requests | Permintaan desain memiliki status dan tenggat. |
| FR-23 | Shot-list | Momen dokumentasi dapat diturunkan dari rundown. |
| FR-24 | Publication links | Tautan postingan dan dokumentasi dapat diarsipkan. |
| FR-25 | Medical stock | Medis dapat merencanakan dan memantau P3K dasar. |
| FR-26 | Security | Tata tertib, insiden, dan siaran darurat tersedia. |
| FR-27 | Chat rooms | Lima jenis ruang komunikasi tersedia sesuai akses. |
| FR-28 | AI contextual | AI menjawab berdasarkan konteks proyek dan hak akses. |
| FR-29 | AI gateway | Aplikasi memanggil satu endpoint backend. |
| FR-30 | Report/export | Proyek dapat diringkas dan diekspor saat selesai. |
| FR-31 | Task requests | Divisi dapat meminta tugas kepada divisi lain dan menerima respons terima/tolak. |
| FR-32 | Project evaluation | Sistem menghitung dan menyimpan snapshot evaluasi saat proyek ditutup. |
| FR-33 | Project from previous event | Proyek baru dapat dibuat dari struktur, templat tugas, rundown, dan template catatan proyek sebelumnya. |
| FR-34 | Division restructuring | Divisi dapat diganti nama, digabung, dipecah, dan anggotanya dipindah tanpa merusak data. |

---

# 37. Kebutuhan Nonfungsional

| Area | Target |
|---|---|
| Usability | Navigasi konsisten dan dapat dipahami pengguna baru. |
| Performance | Halaman utama dan workspace tidak memuat seluruh data proyek sekaligus jika tidak dibutuhkan. |
| Reliability | Kegagalan AI/jaringan tidak menyebabkan aplikasi crash. |
| Security | Auth, RLS, akses file, dan secret backend diterapkan. |
| Privacy | Catatan rapat internal, nota, insiden, dan data terkait dibatasi sesuai peran. |
| Consistency | Perubahan penting memiliki ID, timestamp, dan sumber. |
| Realtime | Perubahan rundown, chat, dan status yang relevan tersinkronisasi. |
| Maintainability | MVC dan modul kode memiliki tanggung jawab jelas. |
| Testability | Validasi rumus, RLS, gateway, dan alur lintas divisi dapat diuji. |
| Accessibility | Kontras, ukuran teks, loading, error, dan empty state dapat dipahami. |

---

# 38. Rencana Implementasi 21 Hari

## 38.1 Penilaian kelayakan waktu

Proyek AIEM memiliki cakupan luas: Flutter, autentikasi, multi-project, struktur divisi dinamis, RBAC, realtime, lima tab, sembilan fungsi operasional, AI multi-model, dokumen, keuangan, blueprint, dan persiapan Google Play.

Dengan empat anggota dan durasi tiga minggu, target ini **sangat padat dan berisiko tinggi**. Proyek dapat diarahkan menjadi aplikasi UAS yang terintegrasi dan dapat didemonstrasikan jika:
- Semua anggota bekerja paralel berdasarkan kontrak data yang sama.
- Integrasi dilakukan setiap hari, bukan di akhir.
- Tidak ada perubahan scope di tengah sprint tanpa alasan penting.
- Fitur yang memiliki banyak dependensi dibangun lebih awal.
- Fallback manual disiapkan untuk layanan AI yang tidak tersedia.

Target tiga minggu yang realistis adalah menghasilkan **release candidate akademik** yang dapat diuji pada ponsel fisik, dengan fitur inti terintegrasi dan dokumentasi lengkap. Publikasi aktual di Google Play tidak dapat dijamin selesai dalam 21 hari karena bergantung pada akun developer, persyaratan testing, pemeriksaan kebijakan, dan proses peninjauan Google Play pada saat rilis.

## 38.2 Urutan prioritas

| Prioritas | Cakupan | Alasan |
|---|---|---|
| P0 — Fondasi | Flutter app, Supabase, auth, project, membership, RLS, navigasi | Semua modul bergantung pada fondasi ini. |
| P1 — Fitur core | Event & Division Management (termasuk gabung/pecah divisi), Task Management (termasuk permintaan antar-divisi), Catatan Rapat Bertemplate, Rundown + F1 Delta, Progress Dashboard | Empat fitur core harus dapat didemonstrasikan end-to-end tanpa AI. |
| P2 — Nilai pembeda | Evaluasi proyek, proyek dari event sebelumnya, kartu pelajaran, AI Gateway dengan kuota, narasi evaluasi opsional | Menunjukkan kemampuan AIEM belajar dari event sebelumnya. |
| P3 — Modul tambahan | Blueprint 2D, Logistik, Bendahara/RAB, reimbursement, Excel, Pubdok, Medis, Keamanan, komunikasi, dokumen, Asisten AI kontekstual | Membuat alur panitia lengkap. |
| P4 — Release readiness | Uji perangkat, keamanan, privacy policy, AAB, store assets | Menyiapkan kandidat rilis dan demonstrasi akhir. |

Dengan susunan ini, nilai jual AIEM bertumpu pada **alur rapat → tugas → progres → rundown yang terhubung**, ditambah **kemampuan belajar dari event sebelumnya**.

Prioritas tidak berarti fitur P2/P3 dihapus. Prioritas menentukan urutan implementasi dan urutan penyelamatan jika jadwal terancam.

---

# 39. Pembagian Pekerjaan Empat Anggota

Tidak ada jabatan Ketua Tim atau Project Leader. Pembagian ini merupakan kepemilikan area utama, bukan larangan anggota lain untuk membantu. Setiap modul tetap wajib di-review dan diuji bersama.

| Anggota | Area tanggung jawab utama | Hasil kerja utama |
|---|---|---|
| **Reynaldo Yusellino** | Integrasi AI dan AI Gateway | Supabase Edge Function `/ai-gateway`, integrasi Groq/Gemini/Jev AI/OpenRouter, prompt, JSON schema, fallback, Index-Once, contextual Q&A, pengujian AI. |
| **Muhamad Argo Iman** | Database, autentikasi, akses, dan integrasi data | PostgreSQL schema, Supabase Auth, RLS, multi-project, division/membership, invitation token, storage, realtime, pipeline lintas divisi, audit log. |
| **Hafiz Fayadh Ahmad** | Operasional lapangan dan modul teknis | Blueprint SVG, validasi koordinat, Logistik, F1 Delta Rundown, readiness, modul Medis/Keamanan, sinkronisasi kebutuhan barang. |
| **Bekhyun Aditya** | Flutter UI, workspace, finance, komunikasi, dan dokumen | MVC Views, Project Switcher UI, lima tab, workspace dinamis, UniversalActionModal, RAB/reimbursement UI, Pubdok UI, Chat Hub, Brankas Dokumen. |

## 39.1 Tanggung jawab bersama

- Menyetujui struktur data dan API contract sebelum coding paralel.
- Melakukan code review silang.
- Menguji pada ponsel fisik dengan akun/peran berbeda.
- Menguji akses RLS, bukan hanya tampilan UI.
- Menyelaraskan README, diagram, database, dan kode.
- Menyiapkan demo serta dokumentasi akhir.

---

# 40. Checklist Pengembangan Kronologis

Centang item hanya setelah pekerjaan selesai dan hasilnya diuji. Checklist berikut mengikuti urutan ketergantungan dari persiapan sampai kandidat rilis.

## Tahap 1 — Persiapan dan fondasi

- [ ] Menetapkan repository Git dan aturan branch.
- [ ] Menginisialisasi Flutter project menggunakan Dart.
- [ ] Menetapkan nama package Android.
- [ ] Menetapkan struktur MVC.
- [ ] Memastikan aplikasi dapat dijalankan pada emulator.
- [ ] Memastikan aplikasi dapat dijalankan pada ponsel fisik.
- [ ] Menyiapkan akun Supabase.
- [ ] Membuat proyek Supabase dan environment development.
- [ ] Membuat proyek penyedia AI yang diperlukan.
- [ ] Membuat daftar secret API yang harus berada di server.
- [ ] Menyepakati kontrak JSON antar-modul.
- [ ] Menyusun ERD awal dan aturan relasi project_id.

## Tahap 2 — Database, autentikasi, dan keamanan

- [ ] Membuat tabel profil pengguna.
- [ ] Membuat tabel proyek acara.
- [ ] Membuat tabel divisi dengan `function_tags` dan `archived_at`.
- [ ] Membuat tabel log struktur divisi.
- [ ] Membuat tabel modul kemampuan divisi.
- [ ] Membuat tabel membership pengguna-proyek-divisi.
- [ ] Membuat tabel undangan dan token.
- [ ] Membuat tabel tugas dan penugasan (termasuk sumber, prioritas, deadline relatif).
- [ ] Membuat tabel permintaan tugas antar-divisi dan ketergantungan tugas.
- [ ] Membuat tabel reminder.
- [ ] Membuat tabel template catatan, catatan rapat, bagian per divisi, kehadiran, keputusan, dan action items.
- [ ] Membuat tabel permintaan surat dan approval.
- [ ] Membuat tabel blueprint dan elemen denah.
- [ ] Membuat tabel inventaris Logistik.
- [ ] Membuat tabel RAB dan transaksi.
- [ ] Membuat tabel reimbursement.
- [ ] Membuat tabel rundown (dengan kategori sesi), kesiapan sesi, dan log perubahan jadwal.
- [ ] Membuat tabel evaluasi proyek dan lineage proyek.
- [ ] Membuat tabel Pubdok, shot-list, dan tautan publikasi.
- [ ] Membuat tabel stok P3K dan catatan penggunaan.
- [ ] Membuat tabel tata tertib, insiden, dan chat.
- [ ] Menerapkan RLS untuk setiap kategori data.
- [ ] Menguji akses menggunakan akun dengan peran berbeda.
- [ ] Menyiapkan Supabase Storage dan kebijakan akses file.

## Tahap 3 — Autentikasi, proyek, dan struktur divisi

- [ ] Membuat login Google.
- [ ] Membuat login email.
- [ ] Membuat proses logout dan pemulihan sesi.
- [ ] Membuat Project Switcher.
- [ ] Menampilkan proyek aktif dan arsip.
- [ ] Membuat Create Project Wizard.
- [ ] Menambahkan template Acara Besar/PKKMB.
- [ ] Menambahkan template Seminar/Workshop.
- [ ] Menambahkan template Kompetisi/Pameran.
- [ ] Membuat editor divisi kustom.
- [ ] Membuat pemilih tag fungsi divisi.
- [ ] Membuat operasi ganti nama, gabung, pecah, dan pindah anggota divisi.
- [ ] Mencatat log struktur divisi.
- [ ] Membuat pemilih modul kemampuan.
- [ ] Menetapkan pembuat proyek sebagai Ketua Pelaksana.
- [ ] Menampilkan workspace sesuai modul yang aktif.
- [ ] Membuat Mode Simulasi Peran dan audit identitas pengguna.

## Tahap 4 — Undangan dan membership

- [ ] Membuat token undangan koordinator.
- [ ] Membuat token undangan anggota.
- [ ] Menghasilkan tautan undangan.
- [ ] Mengintegrasikan `app_links`.
- [ ] Menangani tautan ketika aplikasi sudah terpasang.
- [ ] Menangani token sementara ketika pengguna belum login.
- [ ] Membuat dialog konfirmasi join.
- [ ] Menguji tautan ketika aplikasi belum terpasang.
- [ ] Membuat alur join setelah instalasi dan login.
- [ ] Membatasi token sesuai divisi dan peran.
- [ ] Menguji token kedaluwarsa dan token yang dicabut.

## Tahap 5 — Navigasi, workspace, dan tugas

- [ ] Membuat kerangka lima tab bawah.
- [ ] Membuat Beranda Command Center.
- [ ] Membuat workspace Divisi Saya yang dinamis.
- [ ] Membuat tab Rundown.
- [ ] Membuat Chat Hub.
- [ ] Membuat tab Asisten AI dan Brankas Dokumen.
- [ ] Membuat model dan UI checklist tugas.
- [ ] Membuat penugasan individu/divisi.
- [ ] Membuat status tugas (termasuk Dibatalkan) dan prioritas.
- [ ] Membuat permintaan tugas antar-divisi (diminta/diterima/ditolak).
- [ ] Membuat penanda ketergantungan tugas dan tampilan blocker.
- [ ] Menyimpan riwayat perubahan PIC, deadline, dan status.
- [ ] Membuat alarm lokal.
- [ ] Menguji alarm satu orang.
- [ ] Menguji alarm seluruh divisi.
- [ ] Membuat komponen UniversalActionModal.

## Tahap 6 — Catatan Rapat Bertemplate dan AI Gateway

Catatan rapat:
- [ ] Membuat template bawaan (Pleno/Umum, Koordinasi, Internal Divisi, Evaluasi).
- [ ] Membuat editor catatan per blok (informasi, kehadiran, agenda, pembahasan per divisi, keputusan, action item, lampiran).
- [ ] Membuat pemilih kehadiran dari daftar anggota.
- [ ] Membuat draf dan autosave lokal.
- [ ] Membuat publikasi catatan dan versi revisi.
- [ ] Membuat konversi action item menjadi tugas (otomatis saat publish atau per baris).
- [ ] Menandai perbedaan ketika action item diubah setelah dikonversi.
- [ ] Membuat tampilan Divisi Saya > Catatan Rapat (rapat umum dan internal divisi).
- [ ] Membuat arsip catatan dengan filter dan pencarian.
- [ ] Menguji visibilitas catatan internal dan koordinasi dengan beberapa peran.

AI Gateway:
- [ ] Membuat Supabase Edge Function `/ai-gateway`.
- [ ] Menyimpan key AI di secrets backend.
- [ ] Membuat validasi identitas dan hak akses request.
- [ ] Menghubungkan Groq (Llama) dan Gemini sebagai fallback.
- [ ] Menghubungkan Jev AI.
- [ ] Menghubungkan OpenRouter sebagai fallback keputusan.
- [ ] Membuat format request/response terstruktur.
- [ ] Membuat penanganan timeout dan rate limit.
- [ ] Membuat kuota AI per proyek dan per pengguna.
- [ ] Menguji fallback ketika Groq gagal.
- [ ] Menguji fallback ketika gateway offline.

## Tahap 7 — Surat dan dokumen

- [ ] Membuat form permintaan surat.
- [ ] Membuat antrean Sekretaris.
- [ ] Membuat upload draf PDF.
- [ ] Membuat pengajuan approval Ketua.
- [ ] Membuat status setujui/tolak/revisi.
- [ ] Membuat stempel validasi internal.
- [ ] Menyimpan dokumen final ke Brankas Dokumen.
- [ ] Menguji akses surat dengan beberapa peran.

## Tahap 8 — Blueprint dan Logistik

- [ ] Membuat form dimensi ruangan.
- [ ] Membuat form bentuk ruangan.
- [ ] Membuat pilihan objek/zona denah.
- [ ] Membuat prompt dan kontrak JSON blueprint.
- [ ] Menghubungkan Jev AI dan OpenRouter fallback.
- [ ] Membuat validasi dimensi dan koordinat di Dart.
- [ ] Membuat render SVG hitam-putih.
- [ ] Membuat chat revisi layout.
- [ ] Membuat konfirmasi blueprint.
- [ ] Membuat fallback kanvas grid sederhana.
- [ ] Membuat daftar elemen dan ID unik.
- [ ] Membuat smart upsert ke Logistik.
- [ ] Memastikan sinkronisasi tidak menimpa harga/status/sumber.
- [ ] Membuat tabel Pengadaan Berbiaya.
- [ ] Membuat tabel Aset Tanpa Biaya.
- [ ] Membuat kategori Beli, Sewa, Pinjam, Tersedia.
- [ ] Membuat sumber pinjaman.
- [ ] Membuat checklist kesiapan barang.
- [ ] Membuat Check-Out dan Check-In.
- [ ] Menghubungkan Beli/Sewa ke draft RAB.

## Tahap 9 — RAB, kas, dan reimbursement

- [ ] Membuat tampilan konsolidasi RAB.
- [ ] Menghubungkan biaya Logistik ke RAB.
- [ ] Menghubungkan biaya Medis ke RAB.
- [ ] Membuat AI untuk saran efisiensi RAB.
- [ ] Membuat form pemangkasan manual.
- [ ] Menghitung total dan subtotal melalui Dart.
- [ ] Membuat buku kas.
- [ ] Membuat pengajuan reimbursement.
- [ ] Mengintegrasikan System Photo Picker.
- [ ] Mencatat otomatis akun dan divisi pengaju.
- [ ] Membuat approval Koordinator untuk pengajuan di luar/melebihi RAB.
- [ ] Membuat verifikasi Bendahara.
- [ ] Membuat import Excel/CSV.
- [ ] Membuat export Excel.
- [ ] Menguji hasil import sebelum disimpan.

## Tahap 10 — Rundown dan realtime

- [ ] Membuat rundown umum.
- [ ] Membuat rundown panitia inti.
- [ ] Membuat kategori sesi.
- [ ] Membuat log perubahan jadwal.
- [ ] Membuat penanggung jawab teknis per sesi.
- [ ] Membuat checklist readiness per divisi/sesi.
- [ ] Membuat timer durasi sesi.
- [ ] Membuat status sesi aktif.
- [ ] Membuat hitung mundur sesi.
- [ ] Membuat overtime timer.
- [ ] Menghitung delta sesi negatif/positif.
- [ ] Membuat opsi maju jadwal atau simpan buffer.
- [ ] Membuat opsi geser sisa jadwal.
- [ ] Menghitung Total Event Delta.
- [ ] Mengirim update melalui Supabase Realtime.
- [ ] Membuat reminder kehadiran Ketua.
- [ ] Menguji beberapa perangkat menerima perubahan yang sama.

## Tahap 11 — Pubdok, Medis, dan Keamanan

- [ ] Membuat Creative Asset Tracker.
- [ ] Membuat status antrean request desain.
- [ ] Menghubungkan rundown ke shot-list.
- [ ] Membuat kalender publikasi.
- [ ] Membuat arsip link Instagram/TikTok/YouTube/media.
- [ ] Membuat tautan folder dokumentasi.
- [ ] Membuat AI draft caption/rilis pers.
- [ ] Membuat kalkulator input kebutuhan P3K.
- [ ] Membuat AI rekomendasi perlengkapan P3K dasar.
- [ ] Membuat validasi/review oleh Medis.
- [ ] Membuat monitoring stok dan penggunaan.
- [ ] Menampilkan disclaimer medis.
- [ ] Membuat akses cepat rujukan klinik/IGD.
- [ ] Membuat unggah tata tertib.
- [ ] Membuat approval tata tertib.
- [ ] Membuat catatan insiden terbatas.
- [ ] Membuat saluran siaran darurat.
- [ ] Membuat banner darurat di Beranda.

## Tahap 12 — Komunikasi dan Asisten AI

- [ ] Membuat Forum Semua Panitia.
- [ ] Membuat Room BPH dan Koordinator Divisi.
- [ ] Membuat Room Internal Divisi.
- [ ] Membuat Direct Chat Antar-Koordinator.
- [ ] Membuat Saluran Siaran Darurat.
- [ ] Memeriksa hak akses tiap ruang.
- [ ] Membuat pembangun konteks proyek.
- [ ] Menyaring konteks berdasarkan project_id dan peran.
- [ ] Membuat AI Q&A untuk konteks proyek.
- [ ] Menolak pertanyaan umum di luar konteks proyek.
- [ ] Menguji data sensitif tidak bocor antar-divisi.

## Tahap 13 — Evaluasi, laporan, sertifikat, dan ekspor

- [ ] Menghitung metrik acara melalui Dart.
- [ ] Menghitung metrik tugas per fungsi divisi, waktu respons antar-divisi, durasi rundown per kategori, dan penyelesaian action item.
- [ ] Menyimpan snapshot evaluasi proyek.
- [ ] Membuat Catatan Evaluasi per divisi.
- [ ] Membuat narasi rekomendasi AI opsional dengan review Ketua.
- [ ] Membuat temuan rule-based ketika AI tidak tersedia.
- [ ] Membuat opsi Dari Event Sebelumnya pada Create Project Wizard.
- [ ] Menyalin struktur divisi, templat tugas dengan deadline relatif, rundown, dan template catatan.
- [ ] Menyimpan Project Lineage.
- [ ] Membuat kartu Pelajaran dari Event Sebelumnya di Beranda.
- [ ] Mengumpulkan data rundown dan delta.
- [ ] Mengumpulkan ringkasan keuangan.
- [ ] Mengumpulkan progress tugas/divisi.
- [ ] Mengumpulkan catatan insiden yang boleh ditampilkan.
- [ ] Membuat draf laporan akhir AI.
- [ ] Menyediakan review manusia.
- [ ] Membuat unggah sertifikat.
- [ ] Membuat ekspor dokumen proyek.
- [ ] Membuat status proyek selesai/arsip.
- [ ] Menguji project switcher dan arsip.

## Tahap 14 — Pengujian dan release candidate

- [ ] Menguji login Google/email.
- [ ] Menguji multi-project.
- [ ] Menguji template dan custom division.
- [ ] Menguji gabung/pecah divisi tanpa kehilangan data.
- [ ] Menguji pembuatan proyek dari event sebelumnya.
- [ ] Menguji deep link saat app terpasang.
- [ ] Menguji deep link setelah instalasi.
- [ ] Menguji RLS dengan akun/peran berbeda.
- [ ] Menguji seluruh pipeline lintas divisi.
- [ ] Menguji fallback AI.
- [ ] Menguji mode jaringan terputus.
- [ ] Menguji notifikasi lokal.
- [ ] Menguji realtime di beberapa perangkat.
- [ ] Menguji Excel import/export.
- [ ] Menguji storage dan hak akses file.
- [ ] Menguji data sensitif dan chat.
- [ ] Memperbaiki crash/bug prioritas tinggi.
- [ ] Memeriksa izin Android.
- [ ] Menyiapkan Privacy Policy.
- [ ] Menyiapkan aset grafis toko.
- [ ] Menyiapkan signing key secara aman.
- [ ] Membuat build APK untuk uji perangkat.
- [ ] Membuat build AAB release candidate.
- [ ] Menyusun laporan dan dokumentasi akhir.
- [ ] Menyiapkan demo dari awal hingga akhir acara.

---

# 41. Rencana Pengujian

Pengujian dilakukan pada tiga tingkat: unit, integrasi, dan end-to-end pada ponsel fisik.

## 41.1 Pengujian unit

| Area | Hal yang diuji |
|---|---|
| Progress | Rumus progress, pembagian nol, dan deliverable berbasis modul |
| Tugas | Transisi status, permintaan antar-divisi, deadline relatif |
| Evaluasi | Metrik ketepatan waktu, rata-rata keterlambatan, durasi per kategori sesi |
| RAB | Total, subtotal, pagu, selisih, saldo |
| Rundown | Durasi, delta negatif/positif, shift jadwal |
| Blueprint | JSON, batas koordinat, ukuran, ID elemen |
| Smart upsert | Tidak menimpa kolom yang dimiliki Logistik |
| Spreadsheet | Parsing kolom dan penanganan format salah |
| Permission | Mapping peran dan modul |

## 41.2 Pengujian integrasi

- Auth ↔ Project Switcher.
- Project ↔ Membership ↔ Division.
- Deep Link ↔ Login ↔ Join.
- AI Gateway ↔ Groq/Gemini/Jev/OpenRouter.
- Meeting Notes ↔ Tasks.
- Division Restructuring ↔ Tasks/Notes/Progress.
- Task Requests ↔ Dashboard.
- Project Evaluation ↔ New Project (Lineage).
- Blueprint ↔ Logistics.
- Logistics/Medical ↔ RAB.
- Rundown ↔ Readiness ↔ Realtime.
- Rundown ↔ Pubdok Shot-List.
- UniversalActionModal ↔ Request/Approval.
- Chat ↔ RBAC.
- AI Context ↔ RLS.
- Report ↔ Project Records.

## 41.3 Pengujian end-to-end

| ID | Skenario | Hasil yang diharapkan |
|---|---|---|
| E2E-01 | Login dan membuat proyek | Project terbentuk dan pemilik menjadi Ketua |
| E2E-02 | Membuat proyek dengan template | Divisi dan modul awal sesuai template |
| E2E-03 | Mengubah struktur divisi | Workspace berubah sesuai modul aktif |
| E2E-04 | Menerima undangan melalui link | Membership terbentuk dengan role yang benar |
| E2E-05 | Mengisi dan mempublikasikan catatan rapat | Setiap divisi melihat bagiannya sendiri |
| E2E-06 | Action item catatan rapat | Tugas masuk ke divisi tujuan dengan referensi catatan |
| E2E-07 | Meminta surat | Draf, approval, dan stempel internal berjalan |
| E2E-08 | Membuat blueprint | JSON valid dan SVG tampil |
| E2E-09 | Mengirim blueprint ke Logistik | Item disinkronkan tanpa menimpa data Logistik |
| E2E-10 | Menyusun RAB | Item biaya tersinkron dan total benar |
| E2E-11 | Mengajukan reimbursement dalam RAB | Masuk antrean Bendahara |
| E2E-12 | Reimbursement di luar RAB | Memerlukan approval Koordinator terlebih dahulu |
| E2E-13 | Mengimpor Excel | Data tampil di pratinjau dan dapat disimpan |
| E2E-14 | Rundown sesi dimulai | Sesi aktif disorot dan timer berjalan |
| E2E-15 | Sesi lebih cepat | Delta negatif tercatat dan opsi buffer tampil |
| E2E-16 | Sesi molor | Overtime positif dan shift dapat diterapkan |
| E2E-17 | Shift jadwal | Semua perangkat menerima update realtime |
| E2E-18 | Pubdok request desain | Status dan hasil dapat dilihat pemohon |
| E2E-19 | Shot-list dari rundown | Momen dokumentasi muncul sesuai sesi |
| E2E-20 | P3K planning | Medis menerima rekomendasi dan dapat meninjau |
| E2E-21 | Saluran darurat | Banner darurat tampil pada perangkat panitia |
| E2E-22 | Tanya AI per divisi | AI hanya menjawab berdasarkan data yang diizinkan |
| E2E-23 | Penutupan proyek | Laporan, sertifikat, dan ekspor dapat dilakukan |
| E2E-24 | Gangguan semua layanan AI | Pesan jelas dan input manual tetap tersedia untuk proses yang mendukungnya |
| E2E-25 | Permintaan tugas antar-divisi | Divisi tujuan menerima/menolak dan divisi peminta melihat status |
| E2E-26 | Gabung divisi di tengah proyek | Tugas, catatan, dan anggota pindah; progres dihitung ulang |
| E2E-27 | Proyek dari event sebelumnya | Struktur, templat tugas, dan rundown tersalin tanpa data pribadi |

## 41.4 Pengujian perangkat fisik

Aplikasi perlu diuji menggunakan beberapa akun dan peran berbeda pada perangkat Android fisik untuk memeriksa:
- Navigasi.
- Deep link.
- Notifikasi lokal.
- Photo Picker.
- File upload/download.
- Sinkronisasi realtime.
- Performa saat membuka workspace dengan banyak data.
- Perilaku ketika koneksi berubah.

---

# 42. Kriteria Keberhasilan

## 42.1 Kriteria fungsional

- Pengguna dapat login dan bergabung dengan lebih dari satu proyek.
- Project Switcher aktif dan arsip dapat digunakan.
- Template dan divisi kustom dapat dibuat.
- Undangan koordinator dan anggota dapat diterima.
- Workspace berubah berdasarkan modul dan role.
- Struktur divisi dapat diubah di tengah proyek tanpa merusak data.
- Tugas, permintaan antar-divisi, dan alarm dapat dikelola.
- Catatan rapat bertemplate dapat dipublikasikan per divisi dan action item menjadi tugas.
- Evaluasi proyek tersimpan dan proyek baru dapat dibuat dari event sebelumnya.
- Blueprint dapat dibuat dan dikirim ke Logistik.
- Smart upsert tidak menimpa data Logistik.
- RAB, transaksi, reimbursement, dan spreadsheet bekerja.
- Rundown dua lapis dan F1 Delta dapat digunakan.
- Pembaruan rundown tersinkronisasi realtime.
- Fitur Pubdok, Medis, dan Keamanan dapat digunakan.
- Lima ruang komunikasi tersedia dengan izin yang tepat.
- AI kontekstual terikat data proyek dan role.
- Laporan akhir dan arsip proyek dapat dibuat.

## 42.2 Kriteria teknis

- Tidak ada API key penyedia AI di aplikasi Flutter.
- Semua request AI melewati satu gateway backend.
- RLS diterapkan dan diuji.
- Perhitungan angka dilakukan secara deterministik di Dart.
- Output AI divalidasi sebelum disimpan.
- Fallback dan input manual berjalan.
- Data sensitif memiliki pembatasan akses.
- Aplikasi tidak crash pada error jaringan umum.

## 42.3 Kriteria pengalaman pengguna

- Pengguna dapat menemukan proyek dan workspace yang benar.
- Status proses, error, dan data kosong terlihat jelas.
- Peran dan divisi mudah dikenali.
- Alur form konsisten.
- Halaman utama tidak penuh dengan informasi yang tidak relevan.
- Tampilan dapat digunakan pada perangkat Android dengan ukuran layar berbeda.

## 42.4 Kriteria akademik

- Aplikasi menunjukkan kemampuan Mobile Computing melalui penggunaan fitur perangkat mobile secara relevan.
- Integrasi backend, database, realtime, autentikasi, dan layanan AI dapat dijelaskan.
- AI digunakan untuk mengolah data nyata proyek, bukan sekadar chatbot tempelan.
- Rancangan dan implementasi memiliki pemisahan tanggung jawab yang jelas.
- Pengujian dapat didemonstrasikan dan hasilnya dicatat.

---

# 43. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| Scope terlalu luas untuk 21 hari | Fitur banyak tetapi tidak ada yang selesai | Kunci prioritas dan kerjakan alur vertical slice dari awal sampai akhir |
| API AI berubah/gagal | Fitur AI tidak dapat digunakan | Gateway, fallback, validasi, dan input manual |
| API key bocor | Penyalahgunaan layanan | Simpan secret hanya di Edge Function |
| RLS tidak tepat | Data divisi lain bocor | Uji dengan akun berbeda dan kebijakan per tabel |
| Deep link gagal setelah install | Undangan tidak dapat diterima | Uji skenario app terpasang dan belum terpasang |
| Blueprint invalid | Daftar kebutuhan salah | Validasi koordinat dan review Production |
| Sinkronisasi ganda | Item logistik duplikat | ID elemen dan smart upsert idempotent |
| Perubahan rundown tidak realtime | Panitia memakai jadwal berbeda | Supabase Realtime dan uji multi-perangkat |
| RAB salah hitung | Laporan keuangan tidak akurat | Rumus deterministik Dart dan unit test |
| Data medis disalahartikan | Risiko bagi peserta | Batasan non-klinis, review Medis, disclaimer, rujukan profesional |
| Data insiden terlalu sensitif | Risiko privasi | Minimasi data, RLS, akses terbatas, retensi |
| File besar/gagal upload | Alur lampiran/dokumen terhambat | Batas ukuran dan input manual/tautan alternatif |
| Struktur divisi berubah di tengah proyek | Tugas/catatan kehilangan pemilik, progres salah | Relasi memakai `division_id`, divisi diarsipkan bukan dihapus, deliverable berbasis modul, log struktur |
| Kuota token AI habis | Fitur AI tidak tersedia | Kuota per proyek/pengguna, fitur core tanpa AI, temuan evaluasi rule-based |
| Data evaluasi sedikit atau tidak lengkap | Rekomendasi kurang akurat | Tampilkan jumlah data sumber, temuan hanya saran, Ketua meninjau |
| Play Store review melewati jadwal | Publikasi tertunda | Siapkan AAB, privacy policy, dan listing; jangan menjadikan tanggal publish sebagai satu-satunya ukuran hasil UAS |

---

# 44. Target Hasil Akhir dan Kesiapan Google Play

## 44.1 Deliverable aplikasi

- Source code Flutter/Dart.
- Repository Git.
- File konfigurasi dan dokumentasi setup.
- Supabase project schema/migrations.
- Supabase Edge Function `/ai-gateway`.
- Build APK untuk pengujian perangkat.
- Android App Bundle (AAB) release candidate.
- Test report.
- README dan dokumentasi teknis.

## 44.2 Deliverable backend

- PostgreSQL schema.
- RLS policies.
- Supabase Storage buckets.
- Realtime setup.
- Edge Functions.
- Dokumentasi environment variables dan secrets.

## 44.3 Deliverable publikasi

- Privacy Policy.
- App icon.
- Feature graphic.
- Screenshot halaman utama.
- Deskripsi aplikasi.
- Content rating dan deklarasi data sesuai formulir yang berlaku.
- Signed AAB.
- Catatan pengujian perangkat.

## 44.4 Google Play

Kesiapan rilis berarti aplikasi memiliki paket build, signing, informasi listing, kebijakan privasi, deklarasi data, dan bukti pengujian yang dibutuhkan. Publikasi aktual tetap bergantung pada akun developer, persyaratan testing, kebijakan Google Play, serta proses review terbaru ketika pengajuan dilakukan. Jangan menjanjikan aplikasi pasti live di Play Store pada hari ke-21.

---

# 45. Disclaimer

## 45.1 Medis dan P3K

Fitur Medis hanya membantu perencanaan stok P3K dasar dan panduan pertolongan pertama awal yang bersifat umum. AIEM bukan alat diagnosis, bukan pemberi resep, dan tidak menggantikan dokter, apoteker, atau tenaga kesehatan. Kondisi serius harus segera dirujuk kepada tenaga medis atau layanan darurat.

## 45.2 Keluaran AI

Narasi evaluasi, blueprint, rekomendasi anggaran, rekomendasi P3K, caption, dan ringkasan laporan adalah hasil bantu. Pengguna yang berwenang tetap wajib memeriksa dan menyetujui sebelum digunakan.

## 45.3 Stempel internal

Stempel persetujuan surat adalah validasi internal kepanitiaan. Fitur ini bukan tanda tangan elektronik tersertifikasi dan tidak boleh dipromosikan sebagai pengganti layanan tanda tangan elektronik resmi.

## 45.4 Privasi

Catatan rapat internal hanya dibagikan sesuai visibilitas yang ditetapkan. Data transaksi, insiden, dan informasi internal harus diakses sesuai hak masing-masing.

## 45.5 Layanan pihak ketiga

AIEM bergantung pada layanan pihak ketiga seperti Supabase, Groq, Gemini API, Jev AI, OpenRouter, dan Google Play. Ketersediaan, kuota, biaya, API, dan kebijakan dapat berubah. Tim perlu memeriksa syarat terkini sebelum rilis.

---

# 46. Glosarium

| Istilah | Arti |
|---|---|
| AIEM | All In Event Management, dilafalkan I Am |
| RAB | Rencana Anggaran Biaya |
| LPJ | Laporan Pertanggungjawaban |
| Zero cold-start | Aplikasi langsung berguna tanpa menunggu data komunitas luar |
| Multi-project | Satu akun dapat bergabung dengan beberapa proyek |
| RBAC | Role-Based Access Control, pembatasan akses berdasarkan peran |
| RLS | Row-Level Security, aturan akses pada level baris database |
| Deep link | Tautan yang membuka halaman/aksi tertentu dalam aplikasi |
| Realtime | Pembaruan data ke perangkat tanpa memuat ulang manual |
| AI Gateway | Satu pintu backend untuk request ke layanan AI |
| Fallback | Jalur cadangan ketika layanan utama gagal |
| Index-Once | Mengolah satu artefak induk saat dibuat/diubah, lalu menggunakan hasil tersimpan |
| Human-in-the-Loop | Hasil AI ditinjau manusia sebelum diterapkan |
| Action item | Tugas atau tindak lanjut hasil rapat |
| Catatan Rapat Bertemplate | Catatan hasil rapat yang diisi dengan template terstruktur, dilihat per divisi, dan action item-nya dapat menjadi tugas |
| Function tag | Label fungsi divisi dari daftar tetap untuk membandingkan divisi antar-event meskipun namanya berbeda |
| Permintaan tugas | Tugas yang dibuat satu divisi untuk dikerjakan divisi lain |
| Snapshot evaluasi | Kumpulan metrik proyek yang dihitung dan disimpan saat proyek ditutup |
| Project Lineage | Hubungan antara proyek baru dan proyek sebelumnya yang dijadikan sumber |
| Blueprint | Cetak biru denah lokasi 2D |
| Smart upsert | Tambah atau perbarui data berdasarkan ID tanpa membuat duplikasi atau menimpa field yang bukan miliknya |
| Check-Out | Pencatatan barang keluar dari penyimpanan |
| Check-In | Pencatatan barang kembali |
| F1 Delta Timing | Pengukuran selisih waktu aktual terhadap rencana sesi acara |
| UniversalActionModal | Komponen modal bersama untuk pola pengajuan yang serupa |
| Release candidate | Build yang siap diuji sebagai kandidat rilis |

---

# 47. Hal yang Perlu Dikunci saat Implementasi

Bagian ini tidak mengubah keputusan produk. Isinya adalah nilai dan detail teknis yang harus diputuskan sebelum modul terkait dianggap selesai.

| No. | Hal yang harus ditentukan | Waktu keputusan |
|---:|---|---|
| 1 | Nama paket Android dan konfigurasi environment | Awal proyek |
| 2 | Versi Flutter/Dart dan versi paket yang kompatibel | Awal proyek |
| 3 | ERD final, nama tabel, kolom, index, foreign key | Sebelum implementasi Supabase penuh |
| 4 | Daftar template dan pembagian divisi awal yang tepat | Saat Create Project Wizard |
| 5 | Skema modul dan permission matrix final | Sebelum RLS dibuat |
| 6 | Masa berlaku token undangan dan kebijakan token sekali pakai | Sebelum deep link final |
| 7 | Daftar final `function_tags` divisi | Sebelum Create Project Wizard |
| 8 | Skema blok template catatan rapat dan aturan konversi action item (otomatis saat publish atau per baris) | Sebelum modul Catatan Rapat |
| 9 | Koordinat, satuan, dan skala blueprint | Sebelum render SVG |
| 10 | Daftar jenis elemen blueprint dan aturan overlap | Sebelum validasi denah |
| 11 | Field yang boleh diperbarui oleh smart upsert | Sebelum sinkronisasi Logistik |
| 12 | Kategori dan status barang Logistik | Sebelum UI inventaris |
| 13 | Struktur pos RAB dan pemetaan Excel | Sebelum import/export |
| 14 | Format delta dan kebijakan buffer rundown | Sebelum Live Rundown diuji |
| 15 | Jenis notifikasi dan izin lokal yang diminta | Sebelum reminders |
| 16 | Jenis data medis yang disimpan dan retensi | Sebelum Medis digunakan |
| 17 | Kebijakan retensi laporan pelanggaran | Sebelum Keamanan digunakan |
| 18 | Masa arsip proyek dan kemampuan ekspor/hapus data | Sebelum penutupan proyek |
| 19 | Model ID/API endpoint aktual yang disediakan vendor | Saat integrasi API |
| 20 | Aturan retry, timeout, dan rate limit AI Gateway | Saat integrasi API |
| 21 | Ukuran gambar/berkas dan kebijakan kompresi | Sebelum upload media |
| 22 | Kriteria build release dan proses Play Console saat itu | Menjelang rilis |
| 23 | Visibilitas default catatan rapat internal divisi | Sebelum modul Catatan Rapat |
| 24 | Batas kuota AI per proyek dan per pengguna | Saat integrasi AI Gateway |
| 25 | Daftar metrik evaluasi final dan aturan temuan rule-based | Sebelum penutupan proyek |
| 26 | Modul P3 yang dikerjakan dalam 21 hari dan yang dipindah ke backlog | Awal sprint |

Keputusan yang sudah ditetapkan dan tidak perlu dibuka ulang tanpa alasan:
- Flutter dan Dart sebagai teknologi mobile.
- Supabase/PostgreSQL sebagai backend/database.
- Multi-project dalam satu akun.
- Empat fitur core: Event & Division Management, Task Management, Progress Dashboard, Rundown Management.
- Template dan custom division; struktur divisi tidak dikunci dan dapat berubah di tengah proyek.
- Notulensi AI dihapus; hasil rapat memakai Catatan Rapat Bertemplate.
- AI image generation tetap di luar scope.
- Deep link undangan berjenjang.
- Lima tab utama.
- Lima jenis ruang komunikasi.
- Satu AI Gateway di Supabase Edge Function.
- Groq dengan fallback Gemini untuk Persepsi/Bahasa.
- Jev AI dengan fallback OpenRouter untuk Pengambil Keputusan.
- Tidak menggunakan confidence score gabungan.
- Blueprint memakai JSON dan SVG, bukan drag-and-drop bebas.
- Medis mengelola obat/P3K dasar sendiri; fasilitas fisik pos dapat melalui Logistik.
- Tim pengembang terdiri dari empat anggota tanpa jabatan Ketua Tim.

---

# 48. Referensi Teknologi

- Flutter Documentation: <https://docs.flutter.dev/>
- Dart Documentation: <https://dart.dev/guides>
- Supabase Documentation: <https://supabase.com/docs>
- Supabase Flutter: <https://supabase.com/docs/reference/dart/introduction>
- Supabase Edge Functions: <https://supabase.com/docs/guides/functions>
- Groq API Documentation: <https://console.groq.com/docs>
- Gemini API Documentation: <https://ai.google.dev/gemini-api/docs>
- OpenRouter Documentation: <https://openrouter.ai/docs>
- Flutter packages: <https://pub.dev/>
- Google Play Console Help: <https://support.google.com/googleplay/android-developer/>

Dokumentasi Jev AI dan detail endpoint harus mengikuti dokumentasi resmi/akses API yang diberikan penyedia kepada tim. Jangan mengarang endpoint, model ID, atau parameter yang belum dapat diuji.

---

# 49. Riwayat Dokumen

| Versi | Perubahan |
|---|---|
| 1.0 | Rancangan final AIEM disusun sebagai acuan pengembangan mobile berbasis Flutter/Dart, Supabase, dan Multi-Model Cloud AI. |
| 1.1 | Penyesuaian terhadap empat fitur core, kritik, dan ide: notulensi AI diganti Catatan Rapat Bertemplate; struktur divisi dapat berubah di tengah proyek (`function_tags`, gabung/pecah divisi); permintaan tugas antar-divisi; kategori sesi dan log perubahan jadwal; Evaluasi & Warisan Event; kuota AI; prioritas implementasi diperbarui. |

Dokumen ini berdiri sendiri sebagai README utama proyek AIEM. Setiap perubahan scope, struktur database, hak akses, protokol AI, atau alur lintas divisi harus diperbarui di bagian terkait agar tidak muncul dua ketentuan yang saling bertentangan.

---

**AIEM — All In Event Management (I Am)**  
*One Workspace for Every Event Team.*
