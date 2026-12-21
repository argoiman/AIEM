# Database Design --- MySQL

## 1. Database standards

-   Engine: InnoDB.
-   Character set/collation: `utf8mb4` dengan collation konsisten.
-   Timezone aplikasi/database: UTC; konversi tampilan dilakukan client.
-   Primary key: UUID (pilih format penyimpanan konsisten; rekomendasi
    `BINARY(16)` untuk efisiensi storage/index, API serialisasi sebagai
    UUID string).
-   Foreign key: wajib untuk relasi inti.
-   Soft delete hanya untuk entitas yang membutuhkan pemulihan/audit;
    jangan menerapkan soft delete membabi buta.
-   Nominal: `DECIMAL(15,2)` atau presisi yang ditetapkan; jangan
    `FLOAT`/`DOUBLE`.
-   Boolean: `TINYINT(1)` dengan validasi aplikasi.
-   Status: string enum/check/reference table; hindari enum DB yang
    sulit diubah jika lifecycle berkembang.
-   Semua tabel domain proyek memiliki `project_id` langsung atau dapat
    diturunkan secara aman melalui parent relation. Untuk query
    security-sensitive, denormalisasi `project_id` boleh dipakai dengan
    constraint/consistency check agar scope mudah ditegakkan.

## 2. Common columns

Untuk tabel mutable yang relevan: - `id` - `created_at` - `updated_at` -
`created_by` - `updated_by` - `deleted_at` hanya jika soft delete memang
diperlukan - `version` untuk optimistic locking pada resource yang
sering diedit bersamaan

Untuk tabel project-scoped: - `project_id` - `division_id` bila
relevan - `visibility` atau classification bila data memiliki tingkat
akses berbeda

Jangan menambahkan kolom yang tidak relevan hanya demi keseragaman.

## 3. Logical entity map

Daftar ini mempertahankan entitas produk dari rancangan AIEM. Nama fisik
tabel dapat disesuaikan setelah ERD final, tetapi relasi dan batas
domain tidak boleh hilang.

### Identity and project

-   `users` / `profiles`
-   `auth_sessions` / `refresh_tokens`
-   `projects`
-   `project_members`
-   `divisions`
-   `division_modules`
-   `project_templates`
-   `template_divisions`
-   `invitations`
-   `permission_overrides` bila benar-benar dibutuhkan

### Work management

-   `tasks`
-   `task_assignments`
-   `task_checklist_items`
-   `task_reminders`
-   `division_deliverables`

### Meetings and documents

-   `meeting_records`
-   `meeting_transcripts`
-   `meeting_minutes`
-   `meeting_action_items`
-   `document_requests`
-   `project_documents`
-   `document_versions`
-   `approval_records`

### Production and Logistics

-   `blueprint_layouts`
-   `blueprint_elements`
-   `logistics_items`
-   `logistics_stock_movements`
-   `logistics_checkouts`
-   `procurement_records`

### Finance

-   `budgets`
-   `budget_items`
-   `finance_transactions`
-   `reimbursements`
-   `reimbursement_reviews`
-   `finance_import_batches`

### Event execution

-   `rundown_sessions`
-   `session_responsibilities`
-   `session_readiness`
-   `rundown_events` (opsional, jika event sourcing ringan dibutuhkan)

### Pubdok

-   `pubdok_requests`
-   `shot_list_items`
-   `publication_calendar_items`
-   `publication_links`

### Medical and security

-   `medical_supplies`
-   `medical_stock_movements`
-   `incident_reports`
-   `security_rules`
-   `emergency_broadcasts`

### Communication and archive

-   `chat_rooms`
-   `chat_room_members`
-   `chat_messages`
-   `certificates`
-   `project_exports`
-   `audit_logs`
-   `outbox_events`
-   `background_jobs` (atau job state dikelola queue dengan metadata DB)

## 4. Core relationships

-   User many-to-many Project melalui Project Members.
-   Project memiliki banyak Divisions.
-   Division memiliki banyak Division Modules/permissions.
-   Project memiliki banyak Invitations.
-   Division memiliki banyak Tasks dan anggota.
-   Task memiliki banyak Assignments, Checklist Items, dan Reminders.
-   Meeting Record memiliki Transcript, Minutes, dan Action Items.
-   Action Item dapat menjadi Task melalui relasi sumber/idempotent
    mapping.
-   Blueprint Layout memiliki banyak Blueprint Elements.
-   Blueprint Element dapat menghasilkan/menautkan Logistics Item.
-   Logistics Item memiliki stock movements dan checkout/checkin
    history.
-   Project memiliki Budget dan Budget Items.
-   Reimbursement dapat merujuk Budget Item dan menghasilkan Finance
    Transaction setelah verifikasi.
-   Medical Supply memiliki stock movement dan dapat mengusulkan biaya
    ke Budget.
-   Rundown Session memiliki Responsibilities, Readiness, dan Shot List
    Items.
-   Chat Room memiliki anggota dan pesan.
-   Project memiliki dokumen, exports, certificates, dan audit logs.

## 5. Important schema constraints

### Membership

-   Unique `(project_id, user_id)` untuk membership aktif sesuai model
    lifecycle.
-   Role dibatasi ke empat role utama.
-   Division membership harus konsisten dengan project.
-   Perubahan role dicatat.

### Invitation

-   `token_hash` unique.
-   `expires_at` wajib.
-   `used_at` nullable.
-   `revoked_at` nullable.
-   `target_role`, `division_id`, `project_id` disimpan di server.
-   Accept operation menggunakan transaction + row lock/conditional
    update.

### Tasks

-   Due date tidak harus selalu ada.
-   Status transition divalidasi.
-   Assignment tidak boleh menunjuk user di luar project.
-   Checklist count dihitung dari data, bukan angka client.

### Finance

-   `amount` DECIMAL.
-   Currency code disimpan jika aplikasi mendukung multi-currency; jika
    tidak, default IDR ditetapkan konsisten.
-   Transaction reference dan idempotency key memiliki unique constraint
    sesuai scope.
-   Budget approval memiliki actor dan timestamp.
-   Jangan mengubah transaksi final; koreksi melalui reversal/adjustment
    record.

### Blueprint

-   `source_element_id` stabil.
-   `blueprint_version` atau parent version.
-   `geometry_json` divalidasi.
-   Sync operation memiliki idempotency.
-   Item Logistics yang dihapus dari blueprint ditandai `needs_review`,
    bukan auto-delete.

### Rundown

-   `planned_start_at`, `planned_end_at`, `actual_start_at`,
    `actual_end_at`.
-   Actual times ditentukan server.
-   `version` meningkat saat update.
-   Tidak boleh ada dua sesi aktif bila aturan event melarangnya;
    constraint/transaction enforce.

### Chat

-   Index `(room_id, created_at, id)`.
-   Message cursor stabil.
-   Membership room diperiksa sebelum read/send.

## 6. Index strategy

Indeks dibuat berdasarkan pola query nyata. Baseline: -
`project_members(project_id, user_id, status)` unique/compound. -
`divisions(project_id, status)`. -
`tasks(project_id, status, due_at)`. -
`task_assignments(user_id, task_id)`. -
`meeting_records(project_id, created_at)`. -
`document_requests(project_id, status, created_at)`. -
`blueprint_elements(blueprint_id, source_element_id)` unique. -
`logistics_items(project_id, category, status)`. -
`budget_items(project_id, status, division_id)`. -
`finance_transactions(project_id, occurred_at, type)`. -
`reimbursements(project_id, status, created_at)`. -
`rundown_sessions(project_id, planned_start_at)`. -
`chat_messages(room_id, created_at, id)`. -
`audit_logs(project_id, created_at)` dan resource lookup index. -
`invitations(token_hash)` unique. -
`background_jobs(status, available_at)` jika job table dipakai.

Gunakan `EXPLAIN ANALYZE` pada query yang sering dipakai. Jangan
menambah indeks untuk setiap kolom: indeks memperlambat write dan
menggunakan disk/RAM.

## 7. Transaction patterns

### Reimbursement verification

1.  Begin transaction.
2.  Lock reimbursement row bila ada risiko concurrent approval.
3.  Verify status dan permission.
4.  Validate budget line/amount.
5.  Create finance transaction.
6.  Update reimbursement status.
7.  Insert audit record/outbox event.
8.  Commit.
9.  Publish event asynchronously.

### Blueprint smart upsert

1.  Verify Production permission and confirmed blueprint version.
2.  Begin transaction.
3.  Iterate normalized elements.
4.  Upsert by stable source element ID.
5.  Update only blueprint-owned fields.
6.  Preserve Logistics-owned fields and history.
7.  Mark missing linked items `needs_review`.
8.  Store sync version/audit.
9.  Commit.

### Invitation acceptance

-   Hash submitted token.
-   Lock/find invitation.
-   Check expiry, revoked, used, target email/role, project status.
-   Create membership idempotently.
-   Mark invitation used in same transaction.
-   Commit.

## 8. Migration policy

-   Gunakan Alembic.
-   Migration harus versioned, reviewable, dan dapat dijalankan pada
    staging.
-   Backup sebelum destructive migration.
-   Hindari migration panjang yang mengunci tabel besar.
-   Untuk perubahan besar: expand → migrate data → switch code →
    contract.
-   Jangan jalankan migration bersamaan dari setiap API replica.
-   Migration dijalankan sebagai release job satu kali.
-   Seed data hanya untuk template/reference data, bukan data user
    produksi.

## 9. Data lifecycle

-   Data proyek selesai dapat diarsipkan tanpa kehilangan audit.
-   File dan audio memiliki retention policy.
-   Incident/disciplinary data memiliki akses dan retensi terbatas.
-   Penghapusan user harus mempertimbangkan audit dan legal retention;
    anonimisasi dapat lebih tepat daripada cascade delete.
-   Export harus menerapkan permission yang sama dengan API read.
-   Backup bukan pengganti kebijakan retensi.

## 10. ERD deliverable

Sebelum implementasi penuh, buat ERD yang menunjukkan: - PK/FK. -
Cardinality. - Nullable vs required. - Unique constraints. - Indexes. -
Project scoping. - Sensitive-data classification. - Ownership of mutable
fields. - Cascade/restrict behavior. - Audit/event relationships.

Jumlah tabel tidak ditentukan demi angka. Normalisasi berdasarkan
kebutuhan dan pertahankan relasi domain.
