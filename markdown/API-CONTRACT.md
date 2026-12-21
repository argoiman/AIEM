# API Contract --- AIEM

## 1. General conventions

-   Base path: `/api/v1`
-   Transport: HTTPS
-   Content type: `application/json`; file upload menggunakan
    `multipart/form-data`.
-   Encoding: UTF-8.
-   IDs: UUID string.
-   Timestamp: ISO 8601 UTC, contoh `2026-12-09T06:30:00Z`.
-   Currency: integer minor unit atau decimal string; kontrak final
    harus memilih satu representasi konsisten. Rekomendasi: decimal
    string untuk nominal IDR agar tidak terjadi floating-point error.
-   API response tidak mengirim field internal, secret, provider raw
    payload, atau file path filesystem.
-   Semua endpoint privat memerlukan bearer access token kecuali
    endpoint auth/public invitation yang memang dirancang khusus.

## 2. Standard response

### Success

``` json
{
  "data": {},
  "meta": {
    "request_id": "uuid",
    "timestamp": "2026-12-09T06:30:00Z"
  }
}
```

### Collection

``` json
{
  "data": [],
  "meta": {
    "request_id": "uuid",
    "page": 1,
    "page_size": 20,
    "total": 0,
    "has_more": false
  }
}
```

### Error

``` json
{
  "error": {
    "code": "RESOURCE_NOT_FOUND",
    "message": "Resource tidak ditemukan.",
    "details": [],
    "request_id": "uuid"
  }
}
```

`message` aman untuk client. `details` tidak boleh memuat SQL, stack
trace, secret, token, internal host, atau provider response mentah.

## 3. HTTP status

  -----------------------------------------------------------------------
  Status                              Penggunaan
  ----------------------------------- -----------------------------------
  200                                 Read/update/action berhasil

  201                                 Resource berhasil dibuat

  202                                 Job asynchronous diterima dan
                                      memiliki job ID

  204                                 Berhasil tanpa body

  400                                 Payload/action tidak valid

  401                                 Token tidak valid/expired

  403                                 Tidak memiliki izin

  404                                 Resource tidak ada atau sengaja
                                      disamarkan untuk mencegah
                                      enumeration

  409                                 Conflict, duplicate, invalid state
                                      transition

  413                                 Payload/file terlalu besar

  422                                 Schema validation error

  429                                 Rate limit

  500                                 Internal error generik

  502/503/504                         Dependency/gateway unavailable atau
                                      timeout
  -----------------------------------------------------------------------

## 4. Headers

Request: - `Authorization: Bearer <access_token>` - `X-Request-ID`
optional; server membuat jika tidak tersedia. - `Idempotency-Key` wajib
untuk operasi create/submit yang rawan retry sesuai endpoint. -
`If-Match` atau `expected_version` untuk update resource yang memakai
optimistic concurrency.

Response: - `X-Request-ID` - `Cache-Control` sesuai sensitivity. -
`ETag` untuk resource yang mendukung conditional read/update.

## 5. Authentication

  -------------------------------------------------------------------------------
  Method                  Endpoint                        Keterangan
  ----------------------- ------------------------------- -----------------------
  POST                    `/auth/register`                Registrasi email, jika
                                                          dibuka pada kebijakan
                                                          produk

  POST                    `/auth/login`                   Email/password

  POST                    `/auth/google`                  Verifikasi Google ID
                                                          token di server

  POST                    `/auth/refresh`                 Rotasi refresh token

  POST                    `/auth/logout`                  Revoke session/refresh
                                                          token

  GET                     `/auth/me`                      Profil dan ringkasan
                                                          session

  GET                     `/auth/sessions`                Daftar session milik
                                                          sendiri

  DELETE                  `/auth/sessions/{session_id}`   Cabut session
  -------------------------------------------------------------------------------

Jangan percaya email/subject Google dari client tanpa verifikasi
signature, issuer, audience, expiry, dan nonce bila digunakan.

## 6. Project dan membership

  ----------------------------------------------------------------------------------------------
  Method                  Endpoint                                       Tujuan
  ----------------------- ---------------------------------------------- -----------------------
  GET                     `/projects`                                    Daftar proyek user

  POST                    `/projects`                                    Buat proyek

  GET                     `/projects/{project_id}`                       Detail proyek

  PATCH                   `/projects/{project_id}`                       Update metadata

  POST                    `/projects/{project_id}/archive`               Arsipkan

  POST                    `/projects/{project_id}/restore`               Restore sesuai
                                                                         kebijakan

  GET                     `/projects/{project_id}/members`               Daftar anggota sesuai
                                                                         permission

  GET                     `/projects/{project_id}/my-context`            Role, division,
                                                                         modules, permissions
                                                                         requester

  PATCH                   `/projects/{project_id}/members/{member_id}`   Update role/status jika
                                                                         berwenang

  DELETE                  `/projects/{project_id}/members/{member_id}`   Remove member sesuai
                                                                         policy
  ----------------------------------------------------------------------------------------------

## 7. Templates, divisions, modules

  --------------------------------------------------------------------------------------------------
  Method                  Endpoint                                           Tujuan
  ----------------------- -------------------------------------------------- -----------------------
  GET                     `/project-templates`                               Daftar template

  POST                    `/projects/{project_id}/divisions`                 Tambah divisi

  PATCH                   `/projects/{project_id}/divisions/{division_id}`   Ubah divisi

  DELETE                  `/projects/{project_id}/divisions/{division_id}`   Archive/remove sesuai
                                                                             relasi

  GET                     `/projects/{project_id}/divisions`                 Daftar divisi

  GET                     `/projects/{project_id}/modules`                   Module enablement

  PUT                     `/projects/{project_id}/modules/{module_key}`      Enable/disable module
  --------------------------------------------------------------------------------------------------

## 8. Invitations

  -------------------------------------------------------------------------------------------------------------
  Method                  Endpoint                                                      Tujuan
  ----------------------- ------------------------------------------------------------- -----------------------
  POST                    `/projects/{project_id}/invitations`                          Buat undangan

  GET                     `/projects/{project_id}/invitations`                          Daftar undangan sesuai
                                                                                        izin

  POST                    `/invitations/accept`                                         Terima token

  POST                    `/projects/{project_id}/invitations/{invitation_id}/revoke`   Cabut undangan
  -------------------------------------------------------------------------------------------------------------

Request create invitation (contoh):

``` json
{
  "target_role": "division_coordinator",
  "division_id": "uuid",
  "expires_in_hours": 72
}
```

Server menentukan apakah requester boleh mengundang role tersebut.
Jangan menerima permission list arbitrary dari client.

## 9. Tasks

  ---------------------------------------------------------------------------------------------------
  Method                              Endpoint
  ----------------------------------- ---------------------------------------------------------------
  GET                                 `/projects/{project_id}/tasks`

  POST                                `/projects/{project_id}/tasks`

  GET                                 `/projects/{project_id}/tasks/{task_id}`

  PATCH                               `/projects/{project_id}/tasks/{task_id}`

  POST                                `/projects/{project_id}/tasks/{task_id}/status`

  POST                                `/projects/{project_id}/tasks/{task_id}/checklists`

  PATCH                               `/projects/{project_id}/tasks/{task_id}/checklists/{item_id}`

  GET                                 `/projects/{project_id}/progress`
  ---------------------------------------------------------------------------------------------------

Filter list menggunakan query parameter yang di-allowlist:
`division_id`, `assignee_id`, `status`, `due_before`, `due_after`,
`page`, `page_size`, `sort`.

## 10. Meetings and AI minutes

  -------------------------------------------------------------------------------------------------------------------
  Method                  Endpoint                                                            Tujuan
  ----------------------- ------------------------------------------------------------------- -----------------------
  POST                    `/projects/{project_id}/meetings`                                   Buat record rapat

  POST                    `/projects/{project_id}/meetings/{meeting_id}/audio`                Upload audio privat

  POST                    `/projects/{project_id}/meetings/{meeting_id}/transcript`           Input transcript

  POST                    `/projects/{project_id}/meetings/{meeting_id}/transcription-jobs`   Mulai transkripsi

  GET                     `/projects/{project_id}/jobs/{job_id}`                              Status job

  POST                    `/projects/{project_id}/meetings/{meeting_id}/minutes-draft`        Generate draft

  PATCH                   `/projects/{project_id}/meetings/{meeting_id}/minutes`              Edit draft

  POST                    `/projects/{project_id}/meetings/{meeting_id}/publish`              Publish setelah review

  GET                     `/projects/{project_id}/meetings`                                   List rapat
  -------------------------------------------------------------------------------------------------------------------

Upload audio maksimal 20 MB pada rancangan awal; backend tetap
memvalidasi MIME signature, ekstensi, ukuran aktual, dan durasi jika
tersedia. File upload harus melalui private storage.

## 11. Documents

-   `GET /projects/{project_id}/document-requests`
-   `POST /projects/{project_id}/document-requests`
-   `PATCH /projects/{project_id}/document-requests/{request_id}`
-   `POST /projects/{project_id}/document-requests/{request_id}/submit`
-   `POST /projects/{project_id}/document-requests/{request_id}/approve`
-   `POST /projects/{project_id}/document-requests/{request_id}/reject`
-   `GET /projects/{project_id}/documents`
-   `GET /projects/{project_id}/documents/{document_id}/versions`

Approval wajib memeriksa role/permission dan status transisi.

## 12. Blueprint dan Logistics

-   `POST /projects/{project_id}/blueprints`
-   `GET /projects/{project_id}/blueprints`
-   `GET /projects/{project_id}/blueprints/{blueprint_id}`
-   `PATCH /projects/{project_id}/blueprints/{blueprint_id}`
-   `POST /projects/{project_id}/blueprints/{blueprint_id}/validate`
-   `POST /projects/{project_id}/blueprints/{blueprint_id}/confirm`
-   `POST /projects/{project_id}/blueprints/{blueprint_id}/sync-logistics`
-   `GET /projects/{project_id}/logistics/items`
-   `POST /projects/{project_id}/logistics/items`
-   `PATCH /projects/{project_id}/logistics/items/{item_id}`
-   `POST /projects/{project_id}/logistics/items/{item_id}/checkout`
-   `POST /projects/{project_id}/logistics/items/{item_id}/checkin`

Sync harus idempotent dan tidak mengubah field yang dikelola Logistics.

## 13. Finance

-   `GET /projects/{project_id}/budgets`
-   `POST /projects/{project_id}/budgets`
-   `PATCH /projects/{project_id}/budgets/{budget_id}`
-   `POST /projects/{project_id}/budgets/{budget_id}/submit`
-   `POST /projects/{project_id}/budgets/{budget_id}/approve`
-   `GET /projects/{project_id}/transactions`
-   `POST /projects/{project_id}/reimbursements`
-   `GET /projects/{project_id}/reimbursements`
-   `POST /projects/{project_id}/reimbursements/{id}/review`
-   `POST /projects/{project_id}/reimbursements/{id}/verify`
-   `POST /projects/{project_id}/reimbursements/{id}/reject`
-   `POST /projects/{project_id}/finance/import-preview`
-   `POST /projects/{project_id}/finance/import-commit`
-   `GET /projects/{project_id}/finance/export`

Import memiliki tahap preview dan commit; jangan langsung menulis semua
baris dari upload tanpa review.

## 14. Rundown

-   `GET /projects/{project_id}/rundown`
-   `POST /projects/{project_id}/rundown/sessions`
-   `PATCH /projects/{project_id}/rundown/sessions/{session_id}`
-   `POST /projects/{project_id}/rundown/sessions/{session_id}/start`
-   `POST /projects/{project_id}/rundown/sessions/{session_id}/complete`
-   `POST /projects/{project_id}/rundown/sessions/{session_id}/delay`
-   `GET /projects/{project_id}/rundown/live-state`

Server time adalah acuan. Start/complete/delay harus transactional dan
menggunakan idempotency/version check.

## 15. Pubdok, Medical, Security, Chat

Domain endpoints mengikuti pola konsisten: -
`/projects/{project_id}/pubdok/requests` -
`/projects/{project_id}/pubdok/shot-list` -
`/projects/{project_id}/pubdok/publications` -
`/projects/{project_id}/medical/supplies` -
`/projects/{project_id}/medical/stock-movements` -
`/projects/{project_id}/security/rules` -
`/projects/{project_id}/security/incidents` -
`/projects/{project_id}/communications/rooms` -
`/projects/{project_id}/communications/rooms/{room_id}/messages`

Detail permission untuk medical/incident/finance tidak boleh disamakan
dengan akses anggota umum.

## 16. AI Gateway

-   `POST /projects/{project_id}/ai/assistant/query`
-   `POST /projects/{project_id}/ai/meetings/{meeting_id}/transcribe`
-   `POST /projects/{project_id}/ai/meetings/{meeting_id}/minutes`
-   `POST /projects/{project_id}/ai/blueprints/{blueprint_id}/generate`
-   `POST /projects/{project_id}/ai/budget/suggestions`
-   `POST /projects/{project_id}/ai/medical/first-aid-suggestions`
-   `POST /projects/{project_id}/ai/pubdok/copy-draft`
-   `GET /projects/{project_id}/ai/jobs/{job_id}`

Client hanya memilih operation yang diizinkan dan mengirim input
relevan. Client tidak boleh memilih provider, model ID, system prompt,
arbitrary tool, database table, atau raw SQL.

## 17. WebSocket contract

Path: `/api/v1/ws/projects/{project_id}`

Connection authentication menggunakan mekanisme token yang aman untuk
WebSocket (hindari token di URL query karena dapat tercatat di access
logs; gunakan mekanisme handshake yang didukung client dan server, atau
short-lived one-time ticket).

Event envelope:

``` json
{
  "event_id": "uuid",
  "event_type": "task.updated",
  "project_id": "uuid",
  "resource_type": "task",
  "resource_id": "uuid",
  "version": 4,
  "occurred_at": "2026-12-09T06:30:00Z",
  "data": {
    "status": "in_progress"
  }
}
```

`data` hanya memuat field yang boleh dilihat subscriber. Untuk reconnect
gunakan cursor/event ID dan fetch REST untuk state otoritatif.

## 18. Pagination, filtering, sorting

-   Default page size: 20.
-   Maximum page size: 100 (dapat diturunkan untuk endpoint berat).
-   Prefer cursor pagination untuk chat/event stream yang terus
    bertambah.
-   Sort key harus allowlist, bukan SQL expression bebas dari client.
-   Filter harus divalidasi tipe dan batas waktunya.
-   Hindari endpoint yang mengembalikan seluruh project data sekaligus.

## 19. Concurrency dan idempotency

Gunakan: - `Idempotency-Key` untuk create/submit/payment-like
mutation/retry-sensitive job. - Unique constraints untuk token, source
IDs, dan duplicate prevention. - `version` integer untuk optimistic
concurrency. - `409 CONFLICT` untuk stale update. - Transaction untuk
state transition. - Outbox table bila event harus dipublish setelah
transaksi DB committed.

## 20. Error codes (minimum)

`VALIDATION_ERROR`, `AUTHENTICATION_REQUIRED`, `TOKEN_EXPIRED`,
`PERMISSION_DENIED`, `RESOURCE_NOT_FOUND`, `PROJECT_ACCESS_DENIED`,
`MODULE_DISABLED`, `INVITATION_EXPIRED`, `INVITATION_ALREADY_USED`,
`INVALID_STATE_TRANSITION`, `VERSION_CONFLICT`, `IDEMPOTENCY_CONFLICT`,
`FILE_TOO_LARGE`, `UNSUPPORTED_FILE_TYPE`, `AI_CONTEXT_OUT_OF_SCOPE`,
`AI_PROVIDER_UNAVAILABLE`, `AI_OUTPUT_INVALID`, `RATE_LIMITED`,
`DEPENDENCY_UNAVAILABLE`, `INTERNAL_ERROR`.

## 21. OpenAPI

-   FastAPI OpenAPI schema menjadi contract machine-readable.
-   Endpoint dan response model harus typed.
-   Jangan menonaktifkan schema docs tanpa alasan; production dapat
    membatasi akses `/docs` bila diperlukan.
-   Perubahan contract wajib memperbarui dokumentasi dan Flutter client.
