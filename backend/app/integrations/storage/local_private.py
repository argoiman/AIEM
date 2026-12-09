import uuid
from pathlib import Path

from app.core.config import Settings, get_settings
from app.core.errors import AppError, ErrorCode

ALLOWED_EXTENSIONS = frozenset({".pdf", ".png", ".jpg", ".jpeg", ".webp", ".xlsx", ".csv"})


def sniff_mime_type(ext: str, content: bytes) -> str:
    """Validate file magic bytes rather than trusting client Content-Type (SECURITY.md §6)."""
    if ext == ".pdf" and content.startswith(b"%PDF-"):
        return "application/pdf"
    if ext == ".png" and content.startswith(b"\x89PNG\r\n\x1a\n"):
        return "image/png"
    if ext in {".jpg", ".jpeg"} and content.startswith(b"\xff\xd8\xff"):
        return "image/jpeg"
    if ext == ".webp" and content[:4] == b"RIFF" and content[8:12] == b"WEBP":
        return "image/webp"
    if ext == ".xlsx" and content.startswith(b"PK"):
        return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    if ext == ".csv":
        try:
            content[:1024].decode("utf-8")
        except UnicodeDecodeError as exc:
            raise AppError(
                code=ErrorCode.UNSUPPORTED_FILE_TYPE,
                message="File CSV tidak valid (harus UTF-8).",
                status_code=400,
            ) from exc
        return "text/csv"

    raise AppError(
        code=ErrorCode.UNSUPPORTED_FILE_TYPE,
        message="Tipe berkas atau isi berkas tidak sesuai dengan ekstensi yang diizinkan.",
        status_code=400,
    )


class LocalPrivateStorage:
    """Stores private files outside webroot using opaque UUID object keys."""

    def __init__(self, settings: Settings | None = None) -> None:
        cfg = settings or get_settings()
        self.root = Path(cfg.STORAGE_LOCAL_ROOT).resolve()
        self.max_bytes = cfg.MAX_UPLOAD_BYTES

    def save(self, *, project_id: uuid.UUID, filename: str, content: bytes) -> tuple[str, str]:
        if len(content) == 0:
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="Berkas tidak boleh kosong.",
                status_code=400,
            )
        if len(content) > self.max_bytes:
            raise AppError(
                code=ErrorCode.FILE_TOO_LARGE,
                message=f"Ukuran berkas melebihi batas maksimum ({self.max_bytes} bytes).",
                status_code=413,
            )

        ext = Path(filename).suffix.lower()
        if ext not in ALLOWED_EXTENSIONS:
            raise AppError(
                code=ErrorCode.UNSUPPORTED_FILE_TYPE,
                message="Ekstensi berkas tidak diizinkan.",
                status_code=400,
            )
        mime_type = sniff_mime_type(ext, content)

        object_key = f"{project_id}/{uuid.uuid4().hex}{ext}"
        dest = (self.root / object_key).resolve()
        if not str(dest).startswith(str(self.root)):
            raise AppError(
                code=ErrorCode.VALIDATION_ERROR,
                message="Path penyimpanan tidak valid.",
                status_code=400,
            )
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(content)
        return object_key, mime_type

    def read(self, object_key: str) -> bytes:
        path = (self.root / object_key).resolve()
        if not str(path).startswith(str(self.root)) or not path.is_file():
            raise AppError(
                code=ErrorCode.RESOURCE_NOT_FOUND,
                message="Berkas tidak ditemukan pada penyimpanan privat.",
                status_code=404,
            )
        return path.read_bytes()
