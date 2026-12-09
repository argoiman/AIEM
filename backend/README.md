# AIEM Backend API (FastAPI + MySQL 8.x + VPS)

Backend modular monolith untuk **AIEM (All In Event Management)** berdasarkan spesifikasi produk [README.md](../README.md) (v1.1) dan arsitektur backend [AIEM-Backend-Documentation](../AIEM-Backend-Documentation/README.md).

## Stack
- **API:** Python 3.12+ & FastAPI (`/api/v1`)
- **Database:** MySQL 8.x (InnoDB, `utf8mb4`, UTC) via SQLAlchemy 2.x Async + Alembic
- **Realtime:** FastAPI WebSocket (+ Redis Pub/Sub saat multi-worker)
- **Storage:** Private storage abstraction (`local` volume / S3-compatible)
- **Deployment:** VPS + Docker Compose + Nginx (TLS 1.2+)

## Menjalankan Lokal (Development)
```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -e ".[dev]"
Copy-Item .env.example .env
uvicorn app.main:app --reload --port 8000
```

## Menjalankan Pengujian
```powershell
pytest
ruff check .
```

## Deployment VPS (Docker Compose)
Lihat `deploy/compose.yaml`, `deploy/Dockerfile`, dan `deploy/nginx/default.conf`.
MySQL dan Redis terisolasi di jaringan Docker `private` (`internal: true`) dan tidak pernah dipublish ke internet publik.
