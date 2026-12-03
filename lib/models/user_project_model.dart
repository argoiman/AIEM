enum ProjectRole {
  ketuaPelaksana,
  koorlap,
  koordinatorDivisi,
  anggotaDivisi,
}

extension ProjectRoleExtension on ProjectRole {
  String get label {
    switch (this) {
      case ProjectRole.ketuaPelaksana:
        return 'Ketua Pelaksana';
      case ProjectRole.koorlap:
        return 'Koordinator Lapangan';
      case ProjectRole.koordinatorDivisi:
        return 'Koordinator Divisi';
      case ProjectRole.anggotaDivisi:
        return 'Anggota Divisi';
    }
  }

  bool get canManageProject => this == ProjectRole.ketuaPelaksana;

  bool get canInviteCoordinator => this == ProjectRole.ketuaPelaksana;

  bool get canInviteMember =>
      this == ProjectRole.ketuaPelaksana ||
      this == ProjectRole.koordinatorDivisi;

  bool get canControlLiveRundown =>
      this == ProjectRole.koorlap || this == ProjectRole.ketuaPelaksana;
}

enum ProjectStatus {
  active,
  archived,
}

extension ProjectStatusExtension on ProjectStatus {
  String get label {
    switch (this) {
      case ProjectStatus.active:
        return 'Aktif';
      case ProjectStatus.archived:
        return 'Selesai / Arsip';
    }
  }
}

enum CapabilityModule {
  taskChecklist,
  documentsLetters,
  financeRab,
  blueprint2d,
  logisticsInventory,
  rundownCoordination,
  medicalP3k,
  securityEmergency,
  publicationDocumentation,
  communication,
}

extension CapabilityModuleExtension on CapabilityModule {
  String get label {
    switch (this) {
      case CapabilityModule.taskChecklist:
        return 'Task & Checklist';
      case CapabilityModule.documentsLetters:
        return 'Documents & Letters';
      case CapabilityModule.financeRab:
        return 'Finance & RAB';
      case CapabilityModule.blueprint2d:
        return 'Blueprint 2D';
      case CapabilityModule.logisticsInventory:
        return 'Logistics & Inventory';
      case CapabilityModule.rundownCoordination:
        return 'Rundown & Coordination';
      case CapabilityModule.medicalP3k:
        return 'Medical / P3K';
      case CapabilityModule.securityEmergency:
        return 'Security / Emergency';
      case CapabilityModule.publicationDocumentation:
        return 'Publication & Documentation';
      case CapabilityModule.communication:
        return 'Communication';
    }
  }

  String get shortDescription {
    switch (this) {
      case CapabilityModule.taskChecklist:
        return 'Tugas divisi, PIC, progres, dan pengingat';
      case CapabilityModule.documentsLetters:
        return 'Permintaan surat, draf PDF, dan persetujuan internal';
      case CapabilityModule.financeRab:
        return 'Usulan RAB, biaya pengadaan, dan reimbursement';
      case CapabilityModule.blueprint2d:
        return 'Dimensi lokasi dan tata letak denah 2D SVG';
      case CapabilityModule.logisticsInventory:
        return 'Inventaris berbiaya/tanpa biaya dan check-out/in';
      case CapabilityModule.rundownCoordination:
        return 'Jadwal sesi dan kesiapan teknis';
      case CapabilityModule.medicalP3k:
        return 'Perencanaan P3K dasar, stok, dan panduan awal';
      case CapabilityModule.securityEmergency:
        return 'Tata tertib, catatan insiden, dan siaran darurat';
      case CapabilityModule.publicationDocumentation:
        return 'Request desain, shot-list, dan kalender publikasi';
      case CapabilityModule.communication:
        return 'Ruang komunikasi internal dan lintas divisi';
    }
  }
}

class DivisionTemplateSeed {
  final String name;
  final bool isCoreLeadership;
  final int defaultDeliverables;
  final List<CapabilityModule> modules;

  const DivisionTemplateSeed({
    required this.name,
    this.isCoreLeadership = false,
    this.defaultDeliverables = 1,
    required this.modules,
  });
}

class ProjectTemplatePreset {
  final String id;
  final String name;
  final String subtitle;
  final List<DivisionTemplateSeed> divisions;

  const ProjectTemplatePreset({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.divisions,
  });
}

class UserProfile {
  final String id;
  final String name;
  final String username;
  final String email;

  const UserProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.email,
  });

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'AI';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}

class DivisionModel {
  final String id;
  final String projectId;
  final String name;
  final String? coordinatorName;
  final List<CapabilityModule> modules;
  final int keyDeliverablesTotal;
  final int keyDeliverablesCompleted;
  final bool isCoreLeadership;

  const DivisionModel({
    required this.id,
    required this.projectId,
    required this.name,
    this.coordinatorName,
    required this.modules,
    this.keyDeliverablesTotal = 1,
    this.keyDeliverablesCompleted = 0,
    this.isCoreLeadership = false,
  });

  DivisionModel copyWith({
    String? name,
    String? coordinatorName,
    List<CapabilityModule>? modules,
    int? keyDeliverablesTotal,
    int? keyDeliverablesCompleted,
  }) {
    return DivisionModel(
      id: id,
      projectId: projectId,
      name: name ?? this.name,
      coordinatorName: coordinatorName ?? this.coordinatorName,
      modules: modules ?? this.modules,
      keyDeliverablesTotal: keyDeliverablesTotal ?? this.keyDeliverablesTotal,
      keyDeliverablesCompleted:
          keyDeliverablesCompleted ?? this.keyDeliverablesCompleted,
      isCoreLeadership: isCoreLeadership,
    );
  }
}

class ProjectMember {
  final String id;
  final String projectId;
  final String userId;
  final String userName;
  final String userEmail;
  final ProjectRole role;
  final String? divisionId;
  final String? divisionName;
  final bool isActive;

  const ProjectMember({
    required this.id,
    required this.projectId,
    required this.userId,
    required this.userName,
    required this.userEmail,
    required this.role,
    this.divisionId,
    this.divisionName,
    this.isActive = true,
  });
}

class ProjectModel {
  final String id;
  final String name;
  final String description;
  final DateTime eventDate;
  final String? location;
  final ProjectStatus status;
  final String templateName;
  final String createdByUserId;
  final DateTime createdAt;
  final List<DivisionModel> divisions;
  final List<ProjectMember> members;

  const ProjectModel({
    required this.id,
    required this.name,
    required this.description,
    required this.eventDate,
    this.location,
    required this.status,
    required this.templateName,
    required this.createdByUserId,
    required this.createdAt,
    required this.divisions,
    required this.members,
  });

  ProjectModel copyWith({
    String? name,
    String? description,
    DateTime? eventDate,
    String? location,
    ProjectStatus? status,
    List<DivisionModel>? divisions,
    List<ProjectMember>? members,
  }) {
    return ProjectModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      eventDate: eventDate ?? this.eventDate,
      location: location ?? this.location,
      status: status ?? this.status,
      templateName: templateName,
      createdByUserId: createdByUserId,
      createdAt: createdAt,
      divisions: divisions ?? this.divisions,
      members: members ?? this.members,
    );
  }
}

class InviteValidationResult {
  final bool isValid;
  final String? errorMessage;

  const InviteValidationResult({
    required this.isValid,
    this.errorMessage,
  });
}

class InviteTokenModel {
  final String token;
  final String projectId;
  final String projectName;
  final ProjectRole targetRole;
  final String divisionId;
  final String divisionName;
  final String invitedByName;
  final DateTime expiresAt;
  final bool isRevoked;
  final bool isUsed;

  const InviteTokenModel({
    required this.token,
    required this.projectId,
    required this.projectName,
    required this.targetRole,
    required this.divisionId,
    required this.divisionName,
    required this.invitedByName,
    required this.expiresAt,
    this.isRevoked = false,
    this.isUsed = false,
  });

  InviteValidationResult validate({
    required DateTime now,
    required bool alreadyMemberWithSameOrHigherRole,
  }) {
    if (isRevoked) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Tautan undangan telah dicabut oleh pembuatnya.',
      );
    }
    if (isUsed) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Tautan undangan ini sudah pernah digunakan.',
      );
    }
    if (now.isAfter(expiresAt)) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Tautan undangan sudah kedaluwarsa.',
      );
    }
    if (targetRole == ProjectRole.ketuaPelaksana) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage:
            'Tautan undangan tidak valid untuk menetapkan Ketua Pelaksana.',
      );
    }
    if (alreadyMemberWithSameOrHigherRole) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage:
            'Akun Anda sudah terdaftar dalam proyek ini dengan peran aktif.',
      );
    }
    return const InviteValidationResult(isValid: true);
  }
}

class AuditLogEntry {
  final String id;
  final String projectId;
  final String actorUserId;
  final String actorUserName;
  final ProjectRole? simulatedRole;
  final String action;
  final DateTime timestamp;

  const AuditLogEntry({
    required this.id,
    required this.projectId,
    required this.actorUserId,
    required this.actorUserName,
    this.simulatedRole,
    required this.action,
    required this.timestamp,
  });
}