# Backend Requirements --- AIEM

**Versi:** 1.0\
**Status:** Baseline rancangan\
**Backend:** FastAPI + Python\
**Database:** MySQL 8.x\
**Deployment:** VPS dengan Docker Compose

## 1. Tujuan

Backend AIEM menyediakan layanan terpusat untuk aplikasi Flutter.
Backend bertanggung jawab atas autentikasi, otorisasi, integritas data,
proses bisnis lintas divisi, penyimpanan metadata, file, komunikasi
realtime, integrasi AI, audit, dan operasi sistem.

Backend tidak boleh mempercayai input, role, `project_id`, harga, status
approval, atau hasil perhitungan yang dikirim client tanpa validasi
server-side.

## 2. Batas ruang lingkup

### 2.1 Termasuk

-   Authentication email dan Google sign-in/token verification.
-   Multi-project dan Project Switcher.
-   Project lifecycle: create, configure, archive, restore sesuai
    kebijakan.
-   Template acara dan custom division.
-   Project membership, role, invitation token, deep-link acceptance.
-   Module capability dan permission checks.
-   Task, checklist, deadline, reminder, deliverable, progress.
-   Meeting audio/transcript, transcription job, minutes, action items,
    review.
-   Document request, document approval, project document.
-   Blueprint JSON, geometry validation, SVG-ready data, confirmation.
-   Smart upsert blueprint elements ke Logistics tanpa menimpa field
    yang dikelola Logistics.
-   Logistics inventory, procurement, borrowing, rental, purchase,
    check-out/check-in.
-   RAB, budget items, cash transactions, reimbursement workflow,
    spreadsheet import/export.
-   Rundown, readiness, live session, timer state, delta calculation.
-   Pubdok requests, shot list, publication calendar, publication links.
-   Medical first-aid supply planning, stock movement, incident-related
    boundaries.
-   Rules, security incidents, restricted notes, emergency broadcast.
-   Chat rooms/messages sesuai tipe ruang yang ditentukan produk.
-   Certificates, project exports, archive.
-   AI Gateway dan provider orchestration.
-   Audit logs, operational logs, health checks, metrics.
-   Push/local notification integration contract (provider dapat
    diputuskan kemudian).

### 2.2 Tidak termasuk

-   Ticketing dan payment gateway peserta.
-   Public attendee registration dan ticket scanning.
-   Participant-facing event social network.
-   Background GPS tracking.
-   Live meeting recording dari aplikasi.
-   Diagnosis, resep, atau keputusan klinis.
-   AI image generation.
-   Free-form CAD/Figma-like blueprint editor.
-   Training model AI dari nol.

## 3. Aktor dan otorisasi

Empat role utama per proyek:

  -----------------------------------------------------------------------
  Role                                Tanggung jawab backend
  ----------------------------------- -----------------------------------
  `project_leader`                    Konfigurasi proyek, struktur
                                      divisi/modul, undangan koordinator,
                                      approval final, arsip, override
                                      yang diizinkan.

  `field_coordinator`                 Operasional hari-H, readiness, live
                                      rundown, shift/delay, koordinasi
                                      darurat.

  `division_coordinator`              Pengelolaan anggota dan pekerjaan
                                      divisinya, tugas, checklist, review
                                      pengajuan sesuai permission.

  `division_member`                   Menjalankan tugas, memperbarui
                                      status, mengirim pengajuan, upload
                                      bukti, komunikasi sesuai akses.
  -----------------------------------------------------------------------

Sekretaris, Bendahara, Acara, Production, Logistik, Pubdok, Medis, dan
Keamanan adalah fungsi/divisi atau assignment, bukan role global setara
Ketua. Satu akun dapat memiliki role berbeda pada proyek berbeda.

### 3.1 Kebutuhan authorization

-   Setiap endpoint privat memerlukan identitas terverifikasi.
-   Setiap operasi proyek memeriksa membership aktif.
-   Hak akses diperiksa berdasarkan project role, division membership,
    module enablement, resource ownership, dan permission khusus.
-   `project_id` dari request hanya locator, bukan bukti otorisasi.
-   Akses sensitif (finance, incident, disciplinary record, private
    division documents) wajib memiliki permission eksplisit.
-   Backend harus menolak akses lintas proyek meskipun UUID/ID resource
    diketahui.
-   Permission check wajib dilakukan ulang pada AI context retrieval dan
    file download.
-   UI hiding tidak dianggap sebagai kontrol keamanan.

## 4. Kebutuhan fungsional

### FR-01 Authentication dan session

-   Mendukung login email/password serta integrasi Google sign-in.
-   Password disimpan menggunakan Argon2id atau algoritma password
    hashing yang teruji; tidak pernah plaintext.
-   Access token berumur pendek; refresh token dapat dicabut dan
    dirotasi.
-   Logout mencabut refresh session yang relevan.
-   Endpoint mengembalikan identitas dan ringkasan membership tanpa
    membocorkan data proyek lain.
-   Terapkan brute-force protection, rate limit, dan generic auth error.

### FR-02 Multi-project

-   Satu user dapat memiliki banyak project membership.
-   User dapat membuat proyek, menerima undangan, berpindah proyek, dan
    melihat proyek arsip sesuai haknya.
-   Semua data proyek memiliki relasi project yang dapat divalidasi.
-   Perpindahan proyek tidak boleh membawa context/cache data proyek
    sebelumnya.

### FR-03 Template, division, dan module

-   Template awal: Acara Besar/PKKMB, Seminar/Workshop, dan Custom.
-   Template merupakan starter structure, bukan struktur permanen.
-   Project Leader dapat menambah, menghapus, mengganti nama divisi,
    serta enable/disable module sesuai aturan.
-   Perubahan struktur dicatat dalam audit log.
-   Penghapusan divisi yang memiliki data historis harus menggunakan
    soft delete/archive atau migrasi relasi yang eksplisit.

### FR-04 Invitation

-   Ketua mengundang Koordinator Divisi; Koordinator Divisi mengundang
    anggota divisinya.
-   Token undangan acak, sekali pakai, memiliki expiry, scope
    proyek/divisi/role, dan status.
-   Token disimpan dalam bentuk hash, bukan plaintext.
-   Penerimaan undangan harus atomik agar token tidak dapat dipakai dua
    kali pada race condition.
-   Deep link hanya membawa token opaque; tidak memuat data rahasia atau
    permission yang dipercaya client.

### FR-05 Task dan progress

-   Task dapat ditugaskan ke user/divisi, memiliki status, priority, due
    date, checklist, dan attachment metadata.
-   Progress dihitung deterministik dari checklist dan deliverable yang
    berlaku.
-   Rumus produk awal:
    `((checklist selesai + deliverable terpenuhi) / (total checklist + total deliverable)) * 100`.
-   Jika denominator nol, progress ditampilkan sebagai belum
    ditentukan/0 sesuai keputusan UI, bukan NaN.
-   Perubahan task menghasilkan audit/event yang diperlukan.

### FR-06 Meeting dan notulensi

-   Sekretaris mengunggah audio maksimal 20 MB sesuai rancangan awal,
    atau memasukkan transkrip.
-   Upload audio mensyaratkan konfirmasi persetujuan perekaman.
-   Audio ditangani sebagai file privat.
-   Transkripsi dilakukan background job; API mengembalikan job ID.
-   Hasil AI menghasilkan draft minutes dan action items JSON.
-   Sekretaris dapat mengedit, menolak, atau menerbitkan hasil.
-   Task tidak dibuat dari draft AI sebelum review/persetujuan.
-   Retensi audio harus dapat dikonfigurasi dan belum dianggap final.

### FR-07 Documents dan approval

-   Mendukung document request, draft, submission, review,
    approval/rejection, versioning, dan audit.
-   Stempel internal bukan tanda tangan elektronik tersertifikasi.
-   Dokumen yang disahkan dapat dibagikan ke seluruh panitia jika
    visibility-nya memang ditetapkan demikian.

### FR-08 Blueprint dan Logistics

-   Blueprint disimpan sebagai JSON terstruktur dan memiliki
    versi/status.
-   Backend memvalidasi dimensi, jenis elemen, koordinat, ukuran,
    quantity, dan batas geometri.
-   Production harus mengonfirmasi blueprint sebelum sinkronisasi ke
    Logistics.
-   Smart upsert menggunakan stable source element ID dan idempotency.
-   Blueprint hanya boleh memperbarui field yang berasal dari blueprint
    (contoh: nama/jenis/quantity/atribut tata ruang yang disepakati).
-   Status pengadaan, asal pinjaman, harga, vendor, catatan Logistics,
    dan riwayat check-out/check-in tidak boleh ditimpa.
-   Elemen yang hilang dari versi blueprint baru tidak otomatis
    menghapus item Logistics; tandai untuk review.

### FR-09 Finance dan reimbursement

-   Backend menjadi sumber kebenaran untuk budget, transaksi, saldo, dan
    status approval.
-   Nominal memakai DECIMAL, bukan floating point.
-   Semua mutasi keuangan menggunakan database transaction dan audit
    trail.
-   Reimbursement: submit → validasi budget line → approval koordinator
    bila dibutuhkan → verifikasi Bendahara → transaksi dicatat.
-   AI hanya boleh memberi saran draft; tidak dapat mengesahkan RAB
    final atau membuat transaksi final tanpa otorisasi manusia.
-   Import spreadsheet divalidasi per baris, memiliki preview/error
    report, dan tidak langsung commit tanpa konfirmasi.

### FR-10 Rundown dan live operations

-   Rundown memiliki dua lapisan: umum dan panitia inti.
-   Session menyimpan planned start/end, duration, actual start/end,
    status, responsibility, readiness.
-   Timer/delta dihitung deterministik dari timestamp server dan aturan
    produk.
-   Koorlap dapat mengubah jadwal sesuai permission; Ketua memiliki
    override yang diaudit.
-   Perubahan disebarkan melalui WebSocket.
-   Client tidak boleh menjadi sumber waktu resmi.

### FR-11 Pubdok

-   Mendukung creative asset requests, shot list berdasarkan sesi
    rundown, publication calendar, caption/press-release drafts, dan
    publication links.
-   AI-generated copy harus direview Pubdok sebelum publikasi.
-   Shot list dapat diturunkan dari sesi rundown tanpa duplikasi.

### FR-12 Medis dan Keamanan

-   Medis mengelola perencanaan stok P3K dasar, stok masuk/keluar, dan
    panduan pertolongan pertama non-klinis.
-   Rekomendasi AI wajib ditinjau Medis.
-   Sistem tidak membuat diagnosis/resep atau menggantikan tenaga
    kesehatan.
-   Catatan pelanggaran/insiden dibatasi untuk Keamanan, Ketua, dan
    Koorlap sesuai permission.
-   Data sensitif insiden memiliki retensi dan audit akses.

### FR-13 Chat dan komunikasi

-   Mendukung lima jenis ruang komunikasi sesuai definisi produk.
-   Pesan dibatasi pada membership dan scope room.
-   WebSocket hanya untuk distribusi event; persistensi pesan tetap di
    MySQL.
-   Reconnect harus dapat mengambil pesan yang terlewat dengan
    cursor/sequence.

### FR-14 AI Assistant

-   AI hanya menjawab dalam konteks fitur, prosedur, data, dan solusi
    operasional AIEM.
-   AI menolak pertanyaan di luar domain aplikasi secara singkat dan
    mengarahkan kembali ke fungsi AIEM.
-   Context retrieval wajib menerapkan permission check sebelum prompt
    dibentuk.
-   Tidak boleh mengambil seluruh database sebagai context.
-   Output terstruktur divalidasi dengan schema dan business rules.
-   Semua output yang berdampak pada data membutuhkan review manusia.
-   Tidak menggunakan confidence score gabungan buatan atau threshold
    0.70.

### FR-15 Audit, archive, export

-   Perubahan sensitif mencatat actor, project, resource, action,
    timestamp, dan correlation ID.
-   Audit log bersifat append-only dari sisi aplikasi.
-   Export hanya berisi resource yang boleh diakses requester.
-   Penghapusan mengikuti kebijakan retensi dan legal/privacy
    requirements yang diputuskan pemilik proyek.

## 5. Kebutuhan nonfungsional

  -----------------------------------------------------------------------
  ID                      Kategori                Requirement
  ----------------------- ----------------------- -----------------------
  NFR-01                  Security                TLS untuk seluruh
                                                  trafik publik; secret
                                                  tidak berada di Flutter
                                                  atau repository.

  NFR-02                  Security                Semua authorization
                                                  dilakukan server-side
                                                  dan diuji negatif.

  NFR-03                  Isolation               Tidak ada cross-project
                                                  data leakage pada API,
                                                  AI, file, export,
                                                  maupun realtime.

  NFR-04                  Performance             Endpoint CRUD ringan
                                                  memiliki target p95 \<
                                                  500 ms pada beban dan
                                                  VPS yang disepakati,
                                                  tidak termasuk jaringan
                                                  client/third-party.

  NFR-05                  Performance             Endpoint list
                                                  menggunakan pagination
                                                  dan batas ukuran page.

  NFR-06                  Performance             AI, transcription,
                                                  import/export besar,
                                                  dan file processing
                                                  berjalan asynchronous.

  NFR-07                  Reliability             Error dependency tidak
                                                  menyebabkan worker
                                                  crash atau kehilangan
                                                  transaksi committed.

  NFR-08                  Reliability             Mutasi penting
                                                  transactional dan
                                                  idempotent bila retry
                                                  mungkin terjadi.

  NFR-09                  Scalability             API stateless; dapat
                                                  ditambah worker/replica
                                                  tanpa mengubah business
                                                  logic.

  NFR-10                  Maintainability         Modular monolith,
                                                  service/repository
                                                  separation, typed
                                                  schemas, migration
                                                  versioned.

  NFR-11                  Observability           Structured logs,
                                                  request ID, metrics,
                                                  health/readiness
                                                  checks.

  NFR-12                  Backup                  Backup database
                                                  terjadwal, terenkripsi,
                                                  dan diuji restore.

  NFR-13                  Privacy                 Minimize PII, private
                                                  files, retention
                                                  policy, restricted
                                                  access.

  NFR-14                  Compatibility           API versioned
                                                  `/api/v1`; breaking
                                                  change melalui
                                                  versi/contract
                                                  migration.

  NFR-15                  Availability            Graceful degradation
                                                  saat AI provider/Redis
                                                  tidak tersedia; core
                                                  CRUD tetap berjalan
                                                  bila memungkinkan.
  -----------------------------------------------------------------------

Target performa bukan jaminan universal. Nilai akhir harus diverifikasi
pada VPS, dataset, dan concurrent users yang benar-benar digunakan.

## 6. Kebutuhan operasional VPS

-   Container API, database, reverse proxy, dan worker dipisahkan.
-   Database tidak diekspos ke internet publik.
-   Resource limit CPU/RAM/container ditentukan berdasarkan spesifikasi
    VPS.
-   Health check tidak boleh menjalankan query berat.
-   Log memiliki rotation dan batas retensi.
-   Upload disimpan di volume/private object storage, bukan image
    container.
-   Deployment mendukung migration terkontrol dan rollback aplikasi.
-   Backup disimpan di lokasi terpisah dari disk VPS.
-   Dilarang menjalankan `docker system prune --volumes` sebagai
    rutinitas karena dapat menghapus data persisten.
-   Jangan menjalankan banyak worker tanpa menghitung total memory, DB
    pool, dan koneksi database.

## 7. Definition of Done

Sebuah modul backend baru dapat dianggap selesai jika: 1. Endpoint dan
schema terdokumentasi. 2. Permission matrix dan negative tests tersedia.
3. Migration dan index tersedia. 4. Business logic tidak bergantung pada
nilai yang dipercaya dari client. 5. Transaksi, idempotency, dan audit
sesuai kebutuhan. 6. Unit/integration tests lulus. 7. Tidak ada secret
dalam source code. 8. Query utama diperiksa dengan EXPLAIN. 9. Error
response konsisten. 10. Logging tidak mencatat password, token, private
prompt, audio, atau data sensitif. 11. Dokumentasi Flutter contract
diperbarui. 12. Monitoring dan prosedur rollback tersedia.
