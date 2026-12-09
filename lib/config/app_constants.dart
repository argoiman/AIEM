import 'package:aiem/models/user_project_model.dart';

class AppConstants {
  AppConstants._();

  static const String appName = 'AIEM';
  static const String appFullName = 'All In Event Management';
  static const String appPronunciation = 'I Am';
  static const String appTagline = 'One Workspace for Every Event Team';
  static const String simulationNotice =
      'Mode Simulasi Lokal — Sinkronisasi Supabase menyusul';

  static const List<ProjectTemplatePreset> projectTemplates = [
    ProjectTemplatePreset(
      id: 'template_pkkmb',
      name: 'Acara Besar / PKKMB',
      subtitle: 'PKKMB, acara fakultas, atau kegiatan skala besar (9 fungsi)',
      divisions: [
        DivisionTemplateSeed(
          name: 'Inti Kepanitiaan',
          isCoreLeadership: true,
          defaultDeliverables: 2,
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.rundownCoordination,
            CapabilityModule.securityEmergency,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Sekretaris',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.sekretariat],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Bendahara',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.keuangan],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.financeRab,
            CapabilityModule.documentsLetters,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Acara',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.acara],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.rundownCoordination,
            CapabilityModule.documentsLetters,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Production & Stage Management',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.produksi],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.blueprint2d,
            CapabilityModule.rundownCoordination,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Logistik',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.logistik],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.logisticsInventory,
            CapabilityModule.financeRab,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Publikasi & Dokumentasi',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.pubdok],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.publicationDocumentation,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Medis',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.medis],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.medicalP3k,
            CapabilityModule.financeRab,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Kedisiplinan & Keamanan',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.keamanan],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.securityEmergency,
            CapabilityModule.documentsLetters,
            CapabilityModule.communication,
          ],
        ),
      ],
    ),
    ProjectTemplatePreset(
      id: 'template_seminar',
      name: 'Seminar / Workshop',
      subtitle: 'Seminar, kuliah umum, atau workshop (5 divisi disarankan)',
      divisions: [
        DivisionTemplateSeed(
          name: 'Inti & Operasional Lapangan',
          isCoreLeadership: true,
          defaultDeliverables: 2,
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.rundownCoordination,
            CapabilityModule.securityEmergency,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Sekretaris & Administrasi',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.sekretariat],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Bendahara',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.keuangan],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.financeRab,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Acara & Stage',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.acara, DivisionFunction.produksi],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.rundownCoordination,
            CapabilityModule.blueprint2d,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Logistik, Pubdok & Keamanan',
          defaultDeliverables: 2,
          functionTags: [
            DivisionFunction.logistik,
            DivisionFunction.pubdok,
            DivisionFunction.medis,
            DivisionFunction.keamanan,
          ],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.logisticsInventory,
            CapabilityModule.publicationDocumentation,
            CapabilityModule.medicalP3k,
            CapabilityModule.securityEmergency,
            CapabilityModule.communication,
          ],
        ),
      ],
    ),
    ProjectTemplatePreset(
      id: 'template_kompetisi',
      name: 'Kompetisi / Pameran',
      subtitle: 'Lomba, pameran tugas akhir, atau expo (6 divisi disarankan)',
      divisions: [
        DivisionTemplateSeed(
          name: 'Inti & Koorlap',
          isCoreLeadership: true,
          defaultDeliverables: 2,
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.rundownCoordination,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Sekretaris & Bendahara',
          defaultDeliverables: 2,
          functionTags: [
            DivisionFunction.sekretariat,
            DivisionFunction.keuangan,
          ],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.financeRab,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Acara & Perlombaan',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.acara],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.rundownCoordination,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Production & Blueprint',
          defaultDeliverables: 1,
          functionTags: [DivisionFunction.produksi],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.blueprint2d,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Logistik & Medis',
          defaultDeliverables: 2,
          functionTags: [DivisionFunction.logistik, DivisionFunction.medis],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.logisticsInventory,
            CapabilityModule.medicalP3k,
            CapabilityModule.communication,
          ],
        ),
        DivisionTemplateSeed(
          name: 'Publikasi, Dokumentasi & Keamanan',
          defaultDeliverables: 2,
          functionTags: [
            DivisionFunction.pubdok,
            DivisionFunction.keamanan,
          ],
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.publicationDocumentation,
            CapabilityModule.securityEmergency,
            CapabilityModule.communication,
          ],
        ),
      ],
    ),
    ProjectTemplatePreset(
      id: 'template_custom',
      name: 'Kustom (Susun Mandiri)',
      subtitle: 'Mulai dari struktur dasar lalu tambah atau ubah divisi sendiri',
      divisions: [
        DivisionTemplateSeed(
          name: 'Inti Kepanitiaan',
          isCoreLeadership: true,
          defaultDeliverables: 1,
          modules: [
            CapabilityModule.taskChecklist,
            CapabilityModule.documentsLetters,
            CapabilityModule.rundownCoordination,
            CapabilityModule.communication,
          ],
        ),
      ],
    ),
  ];
}