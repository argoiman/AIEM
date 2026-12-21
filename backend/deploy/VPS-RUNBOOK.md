# AIEM Backend — VPS Deployment & Operations Runbook

Panduan ini mengikuti [DEPLOYMENT-VPS.md](../../AIEM-Backend-Documentation/DEPLOYMENT-VPS.md) dan [OBSERVABILITY-RUNBOOK.md](../../AIEM-Backend-Documentation/OBSERVABILITY-RUNBOOK.md).

## 1. Persiapan VPS (Sekali di Awal)
1. **Konfirmasi kapasitas aktual VPS** (CPU, RAM, disk, swap) sebelum menentukan jumlah worker & resource limits.
2. **Firewall (UFW):**
   ```bash
   sudo ufw default deny incoming
   sudo ufw default allow outgoing
   sudo ufw allow OpenSSH
   sudo ufw allow 80/tcp
   sudo ufw allow 443/tcp
   sudo ufw enable
   ```
   > **Wajib:** Port `3306` (MySQL) dan `6379` (Redis) tidak pernah dibuka ke publik.
3. **SSH Hardening:** Gunakan SSH key-based authentication dan nonaktifkan root password login.
4. **Pasang Docker Engine & Docker Compose plugin** dari repository resmi Docker, lalu buat user deploy non-root.

## 2. Konfigurasi TLS (Let's Encrypt / Certbot) & Nginx
1. Arahkan DNS domain API ke IP publik VPS.
2. Terbitkan sertifikat TLS menggunakan Certbot, lalu salin `deploy/nginx/production-tls.conf.template` menjadi `deploy/nginx/default.conf` dan ganti `${AIEM_DOMAIN}` dengan domain Anda.
3. Aktifkan mount `/etc/letsencrypt` dan `/var/www/certbot` di `deploy/compose.yaml`.

## 3. Connection Pool & Resource Budgeting
Hitung total koneksi potensial MySQL sebelum menaikkan jumlah worker:
```text
Total Koneksi = (API Replicas × Uvicorn Workers × (pool_size + max_overflow)) + Worker Pool + Admin Reserve
```
Pastikan total koneksi tetap di bawah `max_connections` MySQL dan `InnoDB buffer pool` menyisakan RAM yang cukup untuk OS, API, dan Docker daemon.

## 4. Prosedur Deploy Aman
```bash
# Build atau pull image dengan tag immutable (bukan hanya 'latest')
docker build -t aiem-api:0.1.0 -f backend/Dockerfile backend/

# Jalankan deploy terkontrol (backup -> alembic upgrade head 1x -> start -> health check)
AIEM_API_IMAGE=aiem-api:0.1.0 ./backend/deploy/scripts/deploy.sh
```

## 5. Backup Terjadwal & Uji Restore
Tambahkan cron harian (mis. pukul 02:00 UTC) untuk `backup.sh` dan pastikan `BACKUP_OFFSITE_RCLONE_TARGET` menunjuk penyimpanan offsite (bukan disk VPS yang sama):
```cron
0 2 * * * AIEM_ENV_FILE=/opt/aiem/.env.production /opt/aiem/backend/deploy/scripts/backup.sh >> /var/log/aiem-backup.log 2>&1
```
Uji restore berkala menggunakan `restore-check.sh <file-backup.sql.gz.enc>`.

## 6. Larangan Operasional
- **DILARANG** menjalankan `docker compose down -v` pada maintenance produksi.
- **DILARANG** menjalankan `docker system prune --volumes` secara rutin.
- **DILARANG** melakukan downgrade migrasi DB secara membabi buta setelah ada data transaksi produksi; gunakan `scripts/rollback.sh <image-lama>` untuk rollback aplikasi.
