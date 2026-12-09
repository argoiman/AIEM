from dataclasses import dataclass

from app.core.permissions import FunctionTag, ModuleKey


@dataclass(frozen=True)
class TemplateDivisionSpec:
    name: str
    function_tags: tuple[FunctionTag, ...]
    modules: tuple[ModuleKey, ...]


@dataclass(frozen=True)
class ProjectTemplateSpec:
    key: str
    name: str
    description: str
    divisions: tuple[TemplateDivisionSpec, ...]


_BASE_MODULES = (ModuleKey.TASK_CHECKLIST, ModuleKey.COMMUNICATION)

PROJECT_TEMPLATES: dict[str, ProjectTemplateSpec] = {
    "pkkmb": ProjectTemplateSpec(
        key="pkkmb",
        name="Acara Besar / PKKMB",
        description="Struktur lengkap untuk PKKMB, acara fakultas, dan kegiatan skala besar.",
        divisions=(
            TemplateDivisionSpec(
                "Sekretaris",
                (FunctionTag.SEKRETARIAT,),
                _BASE_MODULES + (ModuleKey.DOCUMENTS_LETTERS,),
            ),
            TemplateDivisionSpec(
                "Bendahara",
                (FunctionTag.KEUANGAN,),
                _BASE_MODULES + (ModuleKey.FINANCE_RAB,),
            ),
            TemplateDivisionSpec(
                "Acara",
                (FunctionTag.ACARA,),
                _BASE_MODULES + (ModuleKey.RUNDOWN_COORDINATION,),
            ),
            TemplateDivisionSpec(
                "Production & Stage Management",
                (FunctionTag.PRODUKSI,),
                _BASE_MODULES + (ModuleKey.BLUEPRINT_2D,),
            ),
            TemplateDivisionSpec(
                "Logistik",
                (FunctionTag.LOGISTIK,),
                _BASE_MODULES + (ModuleKey.LOGISTICS_INVENTORY,),
            ),
            TemplateDivisionSpec(
                "Publikasi & Dokumentasi",
                (FunctionTag.PUBDOK,),
                _BASE_MODULES + (ModuleKey.PUBDOK,),
            ),
            TemplateDivisionSpec(
                "Medis",
                (FunctionTag.MEDIS,),
                _BASE_MODULES + (ModuleKey.MEDICAL_P3K,),
            ),
            TemplateDivisionSpec(
                "Kedisiplinan & Keamanan",
                (FunctionTag.KEAMANAN,),
                _BASE_MODULES + (ModuleKey.SECURITY_EMERGENCY,),
            ),
        ),
    ),
    "seminar_workshop": ProjectTemplateSpec(
        key="seminar_workshop",
        name="Seminar / Workshop",
        description="Struktur ringkas 5 divisi untuk seminar, kuliah umum, dan workshop.",
        divisions=(
            TemplateDivisionSpec(
                "Sekretaris",
                (FunctionTag.SEKRETARIAT,),
                _BASE_MODULES + (ModuleKey.DOCUMENTS_LETTERS,),
            ),
            TemplateDivisionSpec(
                "Bendahara",
                (FunctionTag.KEUANGAN,),
                _BASE_MODULES + (ModuleKey.FINANCE_RAB,),
            ),
            TemplateDivisionSpec(
                "Acara",
                (FunctionTag.ACARA,),
                _BASE_MODULES + (ModuleKey.RUNDOWN_COORDINATION,),
            ),
            TemplateDivisionSpec(
                "Logistik & Perlengkapan",
                (FunctionTag.LOGISTIK,),
                _BASE_MODULES + (ModuleKey.LOGISTICS_INVENTORY,),
            ),
            TemplateDivisionSpec(
                "Publikasi & Dokumentasi",
                (FunctionTag.PUBDOK,),
                _BASE_MODULES + (ModuleKey.PUBDOK,),
            ),
        ),
    ),
    "competition_expo": ProjectTemplateSpec(
        key="competition_expo",
        name="Kompetisi / Pameran",
        description="Struktur 6 divisi untuk lomba, pameran tugas akhir, dan expo.",
        divisions=(
            TemplateDivisionSpec(
                "Sekretaris",
                (FunctionTag.SEKRETARIAT,),
                _BASE_MODULES + (ModuleKey.DOCUMENTS_LETTERS,),
            ),
            TemplateDivisionSpec(
                "Bendahara",
                (FunctionTag.KEUANGAN,),
                _BASE_MODULES + (ModuleKey.FINANCE_RAB,),
            ),
            TemplateDivisionSpec(
                "Acara & Kompetisi",
                (FunctionTag.ACARA,),
                _BASE_MODULES + (ModuleKey.RUNDOWN_COORDINATION,),
            ),
            TemplateDivisionSpec(
                "Production & Venue",
                (FunctionTag.PRODUKSI,),
                _BASE_MODULES + (ModuleKey.BLUEPRINT_2D,),
            ),
            TemplateDivisionSpec(
                "Logistik",
                (FunctionTag.LOGISTIK,),
                _BASE_MODULES + (ModuleKey.LOGISTICS_INVENTORY,),
            ),
            TemplateDivisionSpec(
                "Publikasi & Dokumentasi",
                (FunctionTag.PUBDOK,),
                _BASE_MODULES + (ModuleKey.PUBDOK,),
            ),
        ),
    ),
    "custom": ProjectTemplateSpec(
        key="custom",
        name="Kustom",
        description="Mulai dari struktur divisi dan modul pilihan sendiri.",
        divisions=(),
    ),
}
