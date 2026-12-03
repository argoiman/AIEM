import 'package:flutter/foundation.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';

class DivisionDraftInput {
  String name;
  bool isCoreLeadership;
  int defaultDeliverables;
  Set<CapabilityModule> modules;

  DivisionDraftInput({
    required this.name,
    this.isCoreLeadership = false,
    this.defaultDeliverables = 1,
    required Iterable<CapabilityModule> modules,
  }) : modules = modules.toSet();
}

enum UniversalRequestType {
  letterRequest,
  rabProposal,
  reimbursement,
}

extension UniversalRequestTypeExtension on UniversalRequestType {
  String get label {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'Permintaan Surat';
      case UniversalRequestType.rabProposal:
        return 'Usulan RAB';
      case UniversalRequestType.reimbursement:
        return 'Reimbursement';
    }
  }

  String get titleHint {
    switch (this) {
      case UniversalRequestType.letterRequest:
        return 'Contoh: Surat Peminjaman Aula Gedung G';
      case UniversalRequestType.rabProposal:
        return 'Contoh: Sewa Sound System & Proyektor';
      case UniversalRequestType.reimbursement:
        return 'Contoh: Pembelian Baterai Mikrofon Cadangan';
    }
  }
}

class UniversalRequestItem {
  final String id;
  final String projectId;
  final UniversalRequestType type;
  final String title;
  final String description;
  final String divisionName;
  final String submittedByName;
  final int? amount;
  final String statusLabel;
  final DateTime createdAt;

  const UniversalRequestItem({
    required this.id,
    required this.projectId,
    required this.type,
    required this.title,
    required this.description,
    required this.divisionName,
    required this.submittedByName,
    this.amount,
    required this.statusLabel,
    required this.createdAt,
  });
}

class SimpleChatMessage {
  final String id;
  final String projectId;
  final String roomId;
  final String senderName;
  final String senderRoleLabel;
  final String text;
  final DateTime sentAt;
  final bool isEmergency;

  const SimpleChatMessage({
    required this.id,
    required this.projectId,
    required this.roomId,
    required this.senderName,
    required this.senderRoleLabel,
    required this.text,
    required this.sentAt,
    this.isEmergency = false,
  });
}

class AuthProjectController extends ChangeNotifier {
  UserProfile? _currentUser;
  final List<ProjectModel> _projects = [];
  final List<TaskItem> _tasks = [];
  final List<InviteTokenModel> _inviteTokens = [];
  final List<AuditLogEntry> _auditLogs = [];
  final List<UniversalRequestItem> _universalRequests = [];
  final List<SimpleChatMessage> _chatMessages = [];

  String? _activeProjectId;
  bool _isSimulationMode = false;
  ProjectRole? _simulatedRole;
  String? _simulatedDivisionId;

  AuthProjectController() {
    _seedInitialSimulationData();
  }

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  List<ProjectModel> get allProjects => List.unmodifiable(_projects);

  List<ProjectModel> get activeProjects => _projects
      .where((p) => p.status == ProjectStatus.active)
      .toList(growable: false);

  List<ProjectModel> get archivedProjects => _projects
      .where((p) => p.status == ProjectStatus.archived)
      .toList(growable: false);

  ProjectModel? get activeProject {
    if (_activeProjectId == null) return null;
    for (final project in _projects) {
      if (project.id == _activeProjectId) return project;
    }
    return null;
  }

  List<InviteTokenModel> get availableSampleInvites =>
      List.unmodifiable(_inviteTokens);

  List<AuditLogEntry> get auditLogs => List.unmodifiable(_auditLogs);

  bool get isSimulationMode => _isSimulationMode;

  ProjectMember? get currentMember {
    final project = activeProject;
    final user = _currentUser;
    if (project == null || user == null) return null;
    for (final member in project.members) {
      if (member.userId == user.id && member.isActive) {
        return member;
      }
    }
    return null;
  }

  ProjectRole get effectiveRole {
    if (_isSimulationMode && _simulatedRole != null) {
      return _simulatedRole!;
    }
    return currentMember?.role ?? ProjectRole.anggotaDivisi;
  }

  String? get effectiveDivisionId {
    if (_isSimulationMode && _simulatedDivisionId != null) {
      return _simulatedDivisionId;
    }
    return currentMember?.divisionId;
  }

  DivisionModel? get effectiveDivision {
    final project = activeProject;
    final divId = effectiveDivisionId;
    if (project == null || divId == null) return null;
    for (final division in project.divisions) {
      if (division.id == divId) return division;
    }
    return project.divisions.isNotEmpty ? project.divisions.first : null;
  }

  void _seedInitialSimulationData() {
    final now = DateTime.now();

    final divInti = DivisionModel(
      id: 'div-semnas-inti',
      projectId: 'proj-semnas-2026',
      name: 'Inti & Operasional Lapangan',
      coordinatorName: 'Muhamad Argo Iman',
      isCoreLeadership: true,
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      modules: const [
        CapabilityModule.taskChecklist,
        CapabilityModule.documentsLetters,
        CapabilityModule.rundownCoordination,
        CapabilityModule.securityEmergency,
        CapabilityModule.communication,
      ],
    );

    final divSekretaris = DivisionModel(
      id: 'div-semnas-sekre',
      projectId: 'proj-semnas-2026',
      name: 'Sekretaris & Administrasi',
      coordinatorName: 'Nabila Putri',
      keyDeliverablesTotal: 1,
      keyDeliverablesCompleted: 1,
      modules: const [
        CapabilityModule.taskChecklist,
        CapabilityModule.documentsLetters,
        CapabilityModule.communication,
      ],
    );

    final divBendahara = DivisionModel(
      id: 'div-semnas-bendahara',
      projectId: 'proj-semnas-2026',
      name: 'Bendahara',
      coordinatorName: 'Tari Rahmawati',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      modules: const [
        CapabilityModule.taskChecklist,
        CapabilityModule.financeRab,
        CapabilityModule.communication,
      ],
    );

    final divAcara = DivisionModel(
      id: 'div-semnas-acara',
      projectId: 'proj-semnas-2026',
      name: 'Acara & Stage',
      coordinatorName: 'Dimas Pratama',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      modules: const [
        CapabilityModule.taskChecklist,
        CapabilityModule.rundownCoordination,
        CapabilityModule.blueprint2d,
        CapabilityModule.communication,
      ],
    );

    final divLogistikPubdok = DivisionModel(
      id: 'div-semnas-logpub',
      projectId: 'proj-semnas-2026',
      name: 'Logistik, Pubdok & Keamanan',
      coordinatorName: 'Hafiz Fayadh Ahmad',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 0,
      modules: const [
        CapabilityModule.taskChecklist,
        CapabilityModule.logisticsInventory,
        CapabilityModule.publicationDocumentation,
        CapabilityModule.medicalP3k,
        CapabilityModule.securityEmergency,
        CapabilityModule.communication,
      ],
    );

    _projects.addAll([
      ProjectModel(
        id: 'proj-semnas-2026',
        name: 'Seminar Nasional Ilmu Komputer 2026',
        description:
            'Seminar teknologi dan pameran karya mahasiswa Ilmu Komputer tingkat fakultas.',
        eventDate: now.add(const Duration(days: 14)),
        location: 'Aula Gedung G, Kampus UNJ',
        status: ProjectStatus.active,
        templateName: 'Seminar / Workshop',
        createdByUserId: 'user-argo-001',
        createdAt: now.subtract(const Duration(days: 5)),
        divisions: [
          divInti,
          divSekretaris,
          divBendahara,
          divAcara,
          divLogistikPubdok,
        ],
        members: const [
          ProjectMember(
            id: 'mem-001',
            projectId: 'proj-semnas-2026',
            userId: 'user-argo-001',
            userName: 'Muhamad Argo Iman',
            userEmail: 'argo.iman@aiem.app',
            role: ProjectRole.ketuaPelaksana,
            divisionId: 'div-semnas-inti',
            divisionName: 'Inti & Operasional Lapangan',
          ),
          ProjectMember(
            id: 'mem-002',
            projectId: 'proj-semnas-2026',
            userId: 'user-hafiz-002',
            userName: 'Hafiz Fayadh Ahmad',
            userEmail: 'hafiz.fayadh@aiem.app',
            role: ProjectRole.koordinatorDivisi,
            divisionId: 'div-semnas-logpub',
            divisionName: 'Logistik, Pubdok & Keamanan',
          ),
        ],
      ),
      ProjectModel(
        id: 'proj-workshop-2025',
        name: 'Workshop Mobile Development 2025',
        description:
            'Pelatihan intensif pengembangan aplikasi Android untuk mahasiswa baru.',
        eventDate: now.subtract(const Duration(days: 45)),
        location: 'Lab Komputer Gedung A',
        status: ProjectStatus.archived,
        templateName: 'Seminar / Workshop',
        createdByUserId: 'user-argo-001',
        createdAt: now.subtract(const Duration(days: 75)),
        divisions: const [
          DivisionModel(
            id: 'div-ws-inti',
            projectId: 'proj-workshop-2025',
            name: 'Inti & Operasional Lapangan',
            coordinatorName: 'Muhamad Argo Iman',
            isCoreLeadership: true,
            keyDeliverablesTotal: 2,
            keyDeliverablesCompleted: 2,
            modules: [
              CapabilityModule.taskChecklist,
              CapabilityModule.documentsLetters,
              CapabilityModule.rundownCoordination,
            ],
          ),
        ],
        members: const [
          ProjectMember(
            id: 'mem-ws-001',
            projectId: 'proj-workshop-2025',
            userId: 'user-argo-001',
            userName: 'Muhamad Argo Iman',
            userEmail: 'argo.iman@aiem.app',
            role: ProjectRole.ketuaPelaksana,
            divisionId: 'div-ws-inti',
            divisionName: 'Inti & Operasional Lapangan',
          ),
        ],
      ),
    ]);

    _tasks.addAll([
      TaskItem(
        id: 'task-001',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-inti',
        title: 'Finalisasi susunan panitia dan pembagian modul divisi',
        assigneeName: 'Muhamad Argo Iman',
        status: TaskStatus.done,
        source: TaskSource.manual,
        updatedBy: 'Muhamad Argo Iman',
        updatedAt: now.subtract(const Duration(days: 2)),
      ),
      TaskItem(
        id: 'task-002',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-inti',
        title: 'Pengesahan dokumen tata tertib peserta dan panitia',
        assigneeName: 'Muhamad Argo Iman',
        status: TaskStatus.inProgress,
        source: TaskSource.meetingMinutes,
        hasReminder: true,
        updatedBy: 'Nabila Putri',
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      TaskItem(
        id: 'task-003',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-sekre',
        title: 'Publikasi notulensi rapat perdana ke seluruh divisi',
        assigneeName: 'Nabila Putri',
        status: TaskStatus.done,
        source: TaskSource.meetingMinutes,
        updatedBy: 'Nabila Putri',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      TaskItem(
        id: 'task-004',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-bendahara',
        title: 'Konsolidasi RAB awal dari usulan tiap divisi',
        assigneeName: 'Tari Rahmawati',
        status: TaskStatus.inProgress,
        source: TaskSource.manual,
        updatedBy: 'Tari Rahmawati',
        updatedAt: now.subtract(const Duration(hours: 12)),
      ),
      TaskItem(
        id: 'task-005',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-acara',
        title: 'Susun rundown umum dan rundown panitia inti',
        assigneeName: 'Dimas Pratama',
        status: TaskStatus.done,
        source: TaskSource.meetingMinutes,
        updatedBy: 'Dimas Pratama',
        updatedAt: now.subtract(const Duration(days: 1)),
      ),
      TaskItem(
        id: 'task-006',
        projectId: 'proj-semnas-2026',
        divisionId: 'div-semnas-logpub',
        title: 'Konfirmasi peminjaman proyektor dan tata suara aula',
        assigneeName: 'Hafiz Fayadh Ahmad',
        status: TaskStatus.todo,
        source: TaskSource.meetingMinutes,
        hasReminder: true,
        reminderForWholeDivision: true,
        updatedBy: 'Nabila Putri',
        updatedAt: now.subtract(const Duration(hours: 4)),
      ),
    ]);

    _inviteTokens.addAll([
      InviteTokenModel(
        token: 'AIEM-KOOR-ACARA-2026',
        projectId: 'proj-semnas-2026',
        projectName: 'Seminar Nasional Ilmu Komputer 2026',
        targetRole: ProjectRole.koordinatorDivisi,
        divisionId: 'div-semnas-acara',
        divisionName: 'Acara & Stage',
        invitedByName: 'Muhamad Argo Iman',
        expiresAt: now.add(const Duration(days: 3)),
      ),
      InviteTokenModel(
        token: 'AIEM-EXPIRED-001',
        projectId: 'proj-semnas-2026',
        projectName: 'Seminar Nasional Ilmu Komputer 2026',
        targetRole: ProjectRole.anggotaDivisi,
        divisionId: 'div-semnas-logpub',
        divisionName: 'Logistik, Pubdok & Keamanan',
        invitedByName: 'Hafiz Fayadh Ahmad',
        expiresAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);

    _universalRequests.addAll([
      UniversalRequestItem(
        id: 'req-001',
        projectId: 'proj-semnas-2026',
        type: UniversalRequestType.letterRequest,
        title: 'Surat Peminjaman Aula Gedung G',
        description: 'Peminjaman ruang utama beserta kursi kapasitas 150 orang.',
        divisionName: 'Logistik, Pubdok & Keamanan',
        submittedByName: 'Hafiz Fayadh Ahmad',
        statusLabel: 'Menunggu Draf Sekretaris',
        createdAt: now.subtract(const Duration(hours: 5)),
      ),
      UniversalRequestItem(
        id: 'req-002',
        projectId: 'proj-semnas-2026',
        type: UniversalRequestType.rabProposal,
        title: 'Sewa Paket Sound System Aula',
        description: '2 speaker aktif, mixer, dan 4 mikrofon nirkabel.',
        divisionName: 'Logistik, Pubdok & Keamanan',
        submittedByName: 'Hafiz Fayadh Ahmad',
        amount: 750000,
        statusLabel: 'Masuk Draft RAB Bendahara',
        createdAt: now.subtract(const Duration(hours: 3)),
      ),
    ]);

    _chatMessages.addAll([
      SimpleChatMessage(
        id: 'msg-001',
        projectId: 'proj-semnas-2026',
        roomId: 'room_all',
        senderName: 'Muhamad Argo Iman',
        senderRoleLabel: 'Ketua Pelaksana',
        text:
            'Seluruh divisi harap memeriksa checklist hasil rapat perdana di tab Divisi Saya.',
        sentAt: now.subtract(const Duration(hours: 3)),
      ),
      SimpleChatMessage(
        id: 'msg-002',
        projectId: 'proj-semnas-2026',
        roomId: 'room_bph',
        senderName: 'Nabila Putri',
        senderRoleLabel: 'Koordinator Divisi',
        text:
            'Draf surat peminjaman aula sudah siap diajukan untuk persetujuan Ketua.',
        sentAt: now.subtract(const Duration(hours: 2)),
      ),
      SimpleChatMessage(
        id: 'msg-003',
        projectId: 'proj-semnas-2026',
        roomId: 'room_division',
        senderName: 'Hafiz Fayadh Ahmad',
        senderRoleLabel: 'Koordinator Divisi',
        text: 'Cek ulang daftar barang pinjaman fakultas sebelum H-7.',
        sentAt: now.subtract(const Duration(hours: 1)),
      ),
    ]);
  }

  void loginWithGoogle() {
    _currentUser = const UserProfile(
      id: 'user-argo-001',
      name: 'Muhamad Argo Iman',
      username: 'argoiman',
      email: 'argo.iman@aiem.app',
    );
    notifyListeners();
  }

  void loginWithEmail({
    required String email,
    required String password,
  }) {
    final trimmedEmail = email.trim();
    if (trimmedEmail == 'argo.iman@aiem.app') {
      loginWithGoogle();
      return;
    }

    final localName = trimmedEmail.split('@').first.replaceAll('.', ' ');
    final formattedName = localName
        .split(' ')
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');

    _currentUser = UserProfile(
      id: 'user-${trimmedEmail.hashCode.abs()}',
      name: formattedName.isEmpty ? 'Panitia AIEM' : formattedName,
      username: trimmedEmail.split('@').first,
      email: trimmedEmail,
    );
    notifyListeners();
  }

  void logout() {
    _currentUser = null;
    _activeProjectId = null;
    _isSimulationMode = false;
    _simulatedRole = null;
    _simulatedDivisionId = null;
    notifyListeners();
  }

  void selectProject(String projectId) {
    _activeProjectId = projectId;
    _isSimulationMode = false;
    _simulatedRole = null;
    _simulatedDivisionId = null;
    notifyListeners();
  }

  void clearActiveProject() {
    _activeProjectId = null;
    _isSimulationMode = false;
    _simulatedRole = null;
    _simulatedDivisionId = null;
    notifyListeners();
  }

  ProjectModel createProject({
    required String name,
    required String description,
    required DateTime eventDate,
    String? location,
    required String templateName,
    required List<DivisionDraftInput> divisionDrafts,
  }) {
    final user = _currentUser;
    if (user == null) {
      throw StateError('Pengguna harus login sebelum membuat proyek.');
    }

    final now = DateTime.now();
    final projectId = 'proj-${now.microsecondsSinceEpoch}';

    final divisions = <DivisionModel>[];
    for (int i = 0; i < divisionDrafts.length; i++) {
      final draft = divisionDrafts[i];
      divisions.add(
        DivisionModel(
          id: 'div-$projectId-$i',
          projectId: projectId,
          name: draft.name.trim(),
          coordinatorName: draft.isCoreLeadership ? user.name : null,
          isCoreLeadership: draft.isCoreLeadership,
          keyDeliverablesTotal: draft.defaultDeliverables,
          keyDeliverablesCompleted: 0,
          modules: draft.modules.toList(growable: false),
        ),
      );
    }

    final firstDivision = divisions.isNotEmpty ? divisions.first : null;

    final newProject = ProjectModel(
      id: projectId,
      name: name.trim(),
      description: description.trim(),
      eventDate: eventDate,
      location: (location == null || location.trim().isEmpty)
          ? null
          : location.trim(),
      status: ProjectStatus.active,
      templateName: templateName,
      createdByUserId: user.id,
      createdAt: now,
      divisions: divisions,
      members: [
        ProjectMember(
          id: 'mem-${now.microsecondsSinceEpoch}',
          projectId: projectId,
          userId: user.id,
          userName: user.name,
          userEmail: user.email,
          role: ProjectRole.ketuaPelaksana,
          divisionId: firstDivision?.id,
          divisionName: firstDivision?.name,
        ),
      ],
    );

    _projects.insert(0, newProject);
    _activeProjectId = newProject.id;
    _recordAudit(
      projectId: newProject.id,
      action:
          'Membuat proyek "${newProject.name}" dengan template $templateName',
    );
    notifyListeners();
    return newProject;
  }

  List<TaskItem> tasksForDivision(String projectId, String divisionId) {
    return _tasks
        .where((t) => t.projectId == projectId && t.divisionId == divisionId)
        .toList(growable: false);
  }

  DivisionProgressSummary progressForDivision(DivisionModel division) {
    final divTasks = tasksForDivision(division.projectId, division.id);
    return DivisionProgressCalculator.calculate(
      divisionTasks: divTasks,
      deliverablesCompleted: division.keyDeliverablesCompleted,
      deliverablesTotal: division.keyDeliverablesTotal,
    );
  }

  void addTask({
    required String divisionId,
    required String title,
    String description = '',
    required String assigneeName,
    bool hasReminder = false,
    bool reminderForWholeDivision = false,
  }) {
    final project = activeProject;
    final user = _currentUser;
    if (project == null || user == null) return;

    final now = DateTime.now();
    final newTask = TaskItem(
      id: 'task-${now.microsecondsSinceEpoch}',
      projectId: project.id,
      divisionId: divisionId,
      title: title.trim(),
      description: description.trim(),
      assigneeName: assigneeName.trim().isEmpty
          ? user.name
          : assigneeName.trim(),
      status: TaskStatus.todo,
      source: TaskSource.manual,
      hasReminder: hasReminder,
      reminderForWholeDivision: reminderForWholeDivision,
      updatedBy: user.name,
      updatedAt: now,
    );

    _tasks.insert(0, newTask);
    _recordAudit(
      projectId: project.id,
      action: 'Menambahkan tugas "${newTask.title}"',
    );
    notifyListeners();
  }

  void updateTaskStatus(String taskId, TaskStatus newStatus) {
    final user = _currentUser;
    if (user == null) return;

    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;

    final current = _tasks[index];
    _tasks[index] = current.copyWith(
      status: newStatus,
      updatedBy: user.name,
      updatedAt: DateTime.now(),
    );

    _recordAudit(
      projectId: current.projectId,
      action:
          'Mengubah status tugas "${current.title}" menjadi ${newStatus.label}',
    );
    notifyListeners();
  }

  void toggleTaskCompletion(String taskId) {
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (index == -1) return;
    final current = _tasks[index];
    updateTaskStatus(
      taskId,
      current.isCompleted ? TaskStatus.inProgress : TaskStatus.done,
    );
  }

  List<UniversalRequestItem> requestsForProject(String projectId) {
    return _universalRequests
        .where((r) => r.projectId == projectId)
        .toList(growable: false);
  }

  void submitUniversalRequest({
    required UniversalRequestType type,
    required String title,
    required String description,
    int? amount,
  }) {
    final project = activeProject;
    final user = _currentUser;
    if (project == null || user == null) return;

    final divName = effectiveDivision?.name ?? 'Umum';
    final status = switch (type) {
      UniversalRequestType.letterRequest => 'Menunggu Draf Sekretaris',
      UniversalRequestType.rabProposal => 'Masuk Antrean Konsolidasi RAB',
      UniversalRequestType.reimbursement =>
        (amount != null && amount > 250000)
            ? 'Menunggu Persetujuan Koordinator Divisi'
            : 'Menunggu Verifikasi Bendahara',
    };

    final item = UniversalRequestItem(
      id: 'req-${DateTime.now().microsecondsSinceEpoch}',
      projectId: project.id,
      type: type,
      title: title.trim(),
      description: description.trim(),
      divisionName: divName,
      submittedByName: user.name,
      amount: amount,
      statusLabel: status,
      createdAt: DateTime.now(),
    );

    _universalRequests.insert(0, item);
    _recordAudit(
      projectId: project.id,
      action: 'Mengirim ${type.label}: "${item.title}"',
    );
    notifyListeners();
  }

  List<SimpleChatMessage> messagesForRoom(String roomId) {
    final project = activeProject;
    if (project == null) return const [];
    return _chatMessages
        .where((m) => m.projectId == project.id && m.roomId == roomId)
        .toList(growable: false);
  }

  void sendChatMessage({
    required String roomId,
    required String text,
    bool isEmergency = false,
  }) {
    final project = activeProject;
    final user = _currentUser;
    final cleaned = text.trim();
    if (project == null || user == null || cleaned.isEmpty) return;

    _chatMessages.add(
      SimpleChatMessage(
        id: 'msg-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        roomId: roomId,
        senderName: user.name,
        senderRoleLabel: effectiveRole.label,
        text: cleaned,
        sentAt: DateTime.now(),
        isEmergency: isEmergency,
      ),
    );

    if (isEmergency) {
      _recordAudit(
        projectId: project.id,
        action: 'Mengirim siaran darurat: "$cleaned"',
      );
    }
    notifyListeners();
  }

  void toggleSimulationMode(bool enabled) {
    final project = activeProject;
    if (project == null) return;

    _isSimulationMode = enabled;
    if (enabled) {
      _simulatedRole = currentMember?.role ?? ProjectRole.ketuaPelaksana;
      _simulatedDivisionId = currentMember?.divisionId ??
          (project.divisions.isNotEmpty ? project.divisions.first.id : null);
    } else {
      _simulatedRole = null;
      _simulatedDivisionId = null;
    }

    _recordAudit(
      projectId: project.id,
      action: enabled
          ? 'Mengaktifkan Mode Simulasi Peran'
          : 'Menonaktifkan Mode Simulasi Peran',
    );
    notifyListeners();
  }

  void setSimulatedPersona({
    required ProjectRole role,
    required String? divisionId,
  }) {
    final project = activeProject;
    if (project == null) return;

    _isSimulationMode = true;
    _simulatedRole = role;
    _simulatedDivisionId = divisionId;

    _recordAudit(
      projectId: project.id,
      action: 'Simulasi berpindah tampilan ke peran ${role.label}',
    );
    notifyListeners();
  }

  InviteTokenModel? findInviteByToken(String rawToken) {
    final cleaned = rawToken.trim().toUpperCase();
    for (final invite in _inviteTokens) {
      if (invite.token.toUpperCase() == cleaned) {
        return invite;
      }
    }
    return null;
  }

  InviteTokenModel createInviteToken({
    required String projectId,
    required ProjectRole targetRole,
    required String divisionId,
  }) {
    final user = _currentUser;
    final projectIndex = _projects.indexWhere((p) => p.id == projectId);
    if (user == null || projectIndex == -1) {
      throw StateError('Proyek atau pengguna tidak ditemukan.');
    }

    final project = _projects[projectIndex];
    final division = project.divisions.firstWhere(
      (d) => d.id == divisionId,
      orElse: () => project.divisions.first,
    );

    final now = DateTime.now();
    final rolePrefix =
        targetRole == ProjectRole.koordinatorDivisi ? 'KOOR' : 'ANGG';
    final codeSuffix = (now.millisecondsSinceEpoch % 10000).toString().padLeft(
          4,
          '0',
        );

    final invite = InviteTokenModel(
      token: 'AIEM-$rolePrefix-$codeSuffix',
      projectId: project.id,
      projectName: project.name,
      targetRole: targetRole,
      divisionId: division.id,
      divisionName: division.name,
      invitedByName: user.name,
      expiresAt: now.add(const Duration(days: 2)),
    );

    _inviteTokens.insert(0, invite);
    _recordAudit(
      projectId: project.id,
      action:
          'Membuat token undangan ${targetRole.label} untuk divisi ${division.name}',
    );
    notifyListeners();
    return invite;
  }

  InviteValidationResult acceptInviteToken(String rawToken) {
    final user = _currentUser;
    if (user == null) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Silakan login terlebih dahulu sebelum menerima undangan.',
      );
    }

    final cleaned = rawToken.trim().toUpperCase();
    final inviteIndex = _inviteTokens.indexWhere(
      (item) => item.token.toUpperCase() == cleaned,
    );
    if (inviteIndex == -1) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Token undangan tidak ditemukan.',
      );
    }

    final invite = _inviteTokens[inviteIndex];
    final projectIndex =
        _projects.indexWhere((p) => p.id == invite.projectId);
    if (projectIndex == -1) {
      return const InviteValidationResult(
        isValid: false,
        errorMessage: 'Proyek tujuan undangan tidak ditemukan.',
      );
    }

    final project = _projects[projectIndex];
    final alreadyMember = project.members.any(
      (m) => m.userId == user.id && m.isActive,
    );

    final validation = invite.validate(
      now: DateTime.now(),
      alreadyMemberWithSameOrHigherRole: alreadyMember,
    );
    if (!validation.isValid) {
      return validation;
    }

    final now = DateTime.now();
    final updatedMembers = [
      ...project.members,
      ProjectMember(
        id: 'mem-${now.microsecondsSinceEpoch}',
        projectId: project.id,
        userId: user.id,
        userName: user.name,
        userEmail: user.email,
        role: invite.targetRole,
        divisionId: invite.divisionId,
        divisionName: invite.divisionName,
      ),
    ];

    final updatedDivisions = project.divisions.map((div) {
      if (div.id == invite.divisionId &&
          invite.targetRole == ProjectRole.koordinatorDivisi) {
        return div.copyWith(coordinatorName: user.name);
      }
      return div;
    }).toList(growable: false);

    _projects[projectIndex] = project.copyWith(
      members: updatedMembers,
      divisions: updatedDivisions,
    );

    _inviteTokens[inviteIndex] = InviteTokenModel(
      token: invite.token,
      projectId: invite.projectId,
      projectName: invite.projectName,
      targetRole: invite.targetRole,
      divisionId: invite.divisionId,
      divisionName: invite.divisionName,
      invitedByName: invite.invitedByName,
      expiresAt: invite.expiresAt,
      isRevoked: invite.isRevoked,
      isUsed: true,
    );

    _activeProjectId = project.id;
    _recordAudit(
      projectId: project.id,
      action:
          'Bergabung ke proyek melalui undangan sebagai ${invite.targetRole.label} (${invite.divisionName})',
    );
    notifyListeners();
    return const InviteValidationResult(isValid: true);
  }

  void _recordAudit({
    required String projectId,
    required String action,
  }) {
    final user = _currentUser;
    if (user == null) return;

    _auditLogs.insert(
      0,
      AuditLogEntry(
        id: 'audit-${DateTime.now().microsecondsSinceEpoch}',
        projectId: projectId,
        actorUserId: user.id,
        actorUserName: user.name,
        simulatedRole: _isSimulationMode ? _simulatedRole : null,
        action: action,
        timestamp: DateTime.now(),
      ),
    );
  }
}