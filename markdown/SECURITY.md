# Security, Privacy & Access Control

## 1. Security objectives

1.  Tidak ada user dapat membaca atau memodifikasi data proyek tanpa
    membership dan permission.
2.  Tidak ada divisi dapat mengakses data privat divisi lain tanpa izin.
3.  Tidak ada AI prompt, file, export, WebSocket, atau cache yang
    melewati aturan akses.
4.  Tidak ada secret provider pada Flutter, image container, log, atau
    repository.
5.  Mutasi keuangan, approval, invitation, dan inventory dapat diaudit.
6.  Kegagalan sistem tidak menyebabkan fail-open authorization.

## 2. Threat model

  -----------------------------------------------------------------------
  Threat                              Mitigasi utama
  ----------------------------------- -----------------------------------
  IDOR/cross-project access           Project membership + resource scope
                                      check pada setiap request.

  Privilege escalation                Server-side policy; role allowlist;
                                      jangan menerima permission
                                      arbitrary dari client.

  Token theft                         Short-lived access token, refresh
                                      rotation, secure storage, revoke
                                      session.

  Brute force                         Rate limit, lockout/backoff
                                      adaptif, monitoring.

  SQL injection                       SQLAlchemy parameter binding; tidak
                                      menyusun SQL dari input mentah.

  XSS/HTML injection                  Output encoding di client, sanitasi
                                      rich text, jangan render raw HTML
                                      dari AI.

  Prompt injection                    Untrusted context labeling, fixed
                                      system policy, tool allowlist,
                                      output validation.

  File malware/polyglot               MIME sniffing, extension allowlist,
                                      size limit, private storage,
                                      optional scanning.

  Data leakage through logs           Redaction, no raw
                                      prompts/audio/tokens, restricted
                                      log access.

  Race condition                      Transactions, unique constraints,
                                      row locks, idempotency.

  Cache leakage                       Cache key includes
                                      project/user/permission scope;
                                      sensitive response no-store.

  WebSocket leakage                   Authenticated connection,
                                      room-level authorization,
                                      revalidation.

  Denial of service                   Nginx/API rate limits, request size
                                      limits, concurrency caps, timeouts.

  VPS compromise                      SSH hardening, firewall, patching,
                                      least privilege, backups, secret
                                      rotation.
  -----------------------------------------------------------------------

## 3. Authentication

-   Gunakan JWT access token signed dengan key kuat/rotatable.
-   Access token singkat; baseline 10--15 menit sebagai starting point,
    final sesuai UX/risk.
-   Refresh token opaque/random, disimpan hash-nya di database, dirotasi
    setiap refresh.
-   Deteksi reuse refresh token dan revoke token family/session.
-   Simpan token Flutter menggunakan secure storage platform.
-   Google login: backend memverifikasi ID token dari Google; jangan
    menerima klaim profil mentah.
-   Password hashing Argon2id; gunakan parameter library yang
    direkomendasikan dan benchmark pada VPS.
-   Password reset menggunakan token single-use, short expiry, dan
    generic response.
-   Jangan mengungkap apakah email terdaftar pada endpoint reset.

## 4. Authorization model

### 4.1 Scope hierarchy

`User → Project Membership → Project Role → Division Membership → Enabled Module → Resource Permission`

Setiap operasi harus memenuhi semua lapisan yang relevan.

### 4.2 Policy checks

Contoh policy: - `project.read` - `project.manage` - `division.manage` -
`invitation.create.coordinator` - `invitation.create.member` -
`task.read` - `task.create` - `task.assign` - `meeting.upload` -
`meeting.publish` - `finance.read` - `finance.manage` -
`finance.approve` - `blueprint.edit` - `blueprint.confirm` -
`logistics.manage` - `rundown.operate` - `incident.read.restricted` -
`incident.manage` - `chat.read` - `chat.send` - `ai.query`

Role memetakan ke permissions, tetapi exception/assignment spesifik
tetap harus eksplisit dan tercatat. Hindari permission wildcard yang
tidak dibutuhkan.

### 4.3 No client-trusted authorization

Jangan percaya: - `role` dari body. - `user_id` dari body untuk
menyatakan identitas requester. - `is_admin` atau `is_owner` dari
Flutter. - `division_id` tanpa memverifikasi membership. - `project_id`
sebagai bukti akses. - status approval yang dikirim client.

## 5. Sensitive data classification

  -----------------------------------------------------------------------
  Class                   Contoh                  Proteksi
  ----------------------- ----------------------- -----------------------
  Public-in-project       Rundown umum, info      Member access sesuai
                          acara yang dibagikan    project visibility

  Internal                Task, notulensi,        Project/division
                          dokumen internal        permission

  Confidential            RAB, bukti transaksi,   Finance permission +
                          reimbursement           audit

  Restricted              Catatan pelanggaran,    Explicit restricted
                          incident details,       permission, minimal
                          private medical info    fields, audit read

  Secret                  Password hash, refresh  Never expose via API;
                          token hash, API keys    encrypted/secret
                                                  manager
  -----------------------------------------------------------------------

Medical module hanya untuk kebutuhan P3K dasar dan data minimal; hindari
mengumpulkan detail kesehatan pribadi yang tidak dibutuhkan.

## 6. File security

-   Semua bucket/path private secara default.
-   Simpan random object key; original filename hanya metadata
    sanitized.
-   Validasi extension + MIME sniffing + actual byte size.
-   Batasi audio 20 MB sesuai baseline sumber; format yang diizinkan
    ditetapkan implementasi.
-   Jangan mempercayai `Content-Type` dari client.
-   Jangan menaruh file di `/static` atau webroot.
-   Download melalui authorization check dan signed URL singkat atau
    streaming endpoint.
-   Antivirus scanning dipertimbangkan untuk file publik/berbagi luas.
-   File orphan cleanup harus memeriksa referensi DB sebelum delete.
-   Storage path tidak boleh menjadi authorization mechanism.

## 7. AI security

-   Provider API key hanya di secret environment/backend secret manager.
-   AI Gateway menerima operation allowlist, bukan arbitrary
    prompt-to-tool execution.
-   Context builder hanya mengambil resource yang requester boleh baca.
-   Treat user-generated text, uploaded documents, transcript, and chat
    as untrusted data.
-   Prompt injection tidak boleh mengubah system policy, permission,
    atau tool availability.
-   Jangan memberi model akses SQL, shell, filesystem, arbitrary HTTP,
    atau direct database.
-   Tool arguments divalidasi Pydantic + business policy.
-   Model output dianggap untrusted sampai tervalidasi.
-   Output yang mengubah data memerlukan explicit approval.
-   AI tidak dapat mempublikasikan minutes, approve RAB, sync blueprint,
    finalize reimbursement, atau membuat clinical decision.
-   Jangan memasukkan secret, token, password, atau private provider
    credentials ke prompt.
-   Redact PII yang tidak diperlukan sebelum external provider call.
-   External AI processing harus mempertimbangkan consent, provider
    terms, retention, dan privacy disclosure.

## 8. Rate limits and abuse controls

Baseline yang harus diuji dan dikonfigurasi: - Login/register/password
reset: ketat per IP dan account identifier. - Invitation accept: per
IP/token. - AI endpoint: per user + project + operation; quota
harian/menit. - Upload: per user/project, ukuran dan jumlah. - Chat:
message rate per user. - Export: concurrency cap. - General API: tiered
limit agar tidak menghambat penggunaan normal.

Jangan hanya mengandalkan IP karena pengguna dapat berbagi NAT.
Kombinasikan identity, IP, resource, dan cost.

## 9. Audit trail

Audit event minimal: - actor_user_id - project_id - action -
resource_type - resource_id - timestamp_utc - request_id - before/after
summary yang aman - source (API/admin/worker) - result

Jangan simpan full sensitive payload secara default. Untuk
finance/incident, audit read terhadap data restricted dapat diwajibkan.
Audit table tidak boleh dapat diedit user biasa.

## 10. Network and VPS hardening

-   Firewall hanya membuka SSH (dengan pembatasan), HTTP redirect,
    HTTPS.
-   MySQL/Redis tidak dipublish ke public interface.
-   SSH key-based, disable password login bila operasional memungkinkan.
-   Non-root container user.
-   Docker socket tidak dipasang ke container API.
-   Pin image/dependency versions dan update berkala.
-   Patch OS, Docker, Python dependencies.
-   TLS certificate auto-renewal dan monitor expiry.
-   Secrets tidak masuk Git, Docker image layer, build args, atau log.
-   Backup encrypted dan disimpan offsite.
-   Akses admin VPS menggunakan least privilege.

## 11. Security testing

Wajib: - Cross-project IDOR tests untuk setiap resource domain. - Role
escalation tests. - Division boundary tests. - Restricted
finance/incident access tests. - Token expiry/revocation/reuse tests. -
Invitation race/one-time tests. - Upload spoofing/oversize tests. -
Prompt injection/out-of-scope tests. - WebSocket unauthorized subscribe
tests. - Rate limit tests. - Dependency outage/fail-closed tests.

## 12. Incident response

Saat dicurigai ada kebocoran: 1. Batasi endpoint/token/provider yang
terdampak. 2. Revoke session/API keys yang terindikasi. 3. Simpan
audit/log yang relevan tanpa memodifikasi bukti. 4. Identifikasi
project/user/resource terdampak. 5. Perbaiki root cause dan deploy
patch. 6. Restore dari backup hanya bila integritas data terganggu. 7.
Dokumentasikan timeline, dampak, tindakan, dan notifikasi sesuai
kewajiban.
