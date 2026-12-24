import 'package:aiem/config/api_config.dart';
import 'package:aiem/services/api_client.dart';
import 'package:aiem/services/auth_session_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/deliverable_model.dart';
import 'package:aiem/models/user_project_model.dart';

class DivisionDraftInput {
  String name;
  bool isCoreLeadership;
  int defaultDeliverables;
  Set<CapabilityModule> modules;
  List<DivisionFunction> functionTags;

  DivisionDraftInput({
    required this.name,
    this.isCoreLeadership = false,
    this.defaultDeliverables = 0,
    required Iterable<CapabilityModule> modules,
    this.functionTags = const [],
  }) : modules = modules.toSet();
}

/// Ringkasan angka untuk Progress Dashboard (README 22.3).
class ProjectDashboardStats {
  final double overallProgress;
  final int tasksDone;
  final int tasksTotal;
  final int overdue;
  final int dueSoon;
  final int pendingRequests;
  final int deliverablesOpen;

  const ProjectDashboardStats({
    required this.overallProgress,
    required this.tasksDone,
    required this.tasksTotal,
    required this.overdue,
    required this.dueSoon,
    required this.pendingRequests,
    required this.deliverablesOpen,
  });
}

/// Akun demo untuk menguji hak akses tiap peran di Mode Simulasi Lokal.
class DemoAccount {
  final UserProfile profile;
  final ProjectRole roleInMainProject;

  const DemoAccount(this.profile, this.roleInMainProject);
}

/// Controller inti (MVC): autentikasi, multi-proyek, membership,
/// undangan berjenjang, mode simulasi peran, tugas, dan audit log.
///
/// Saat ini memakai data simulasi lokal. Pada tahap integrasi, method
/// publik di sini dipetakan ke Supabase Auth, PostgreSQL, dan RLS
/// tanpa perlu mengubah View.
class AuthProjectController extends ChangeNotifier {
  static const String mainProjectId = 'proj-semnas-2026';

  static const List<DemoAccount> demoAccounts = [
    DemoAccount(
      UserProfile(
        id: 'user-reynaldo-001',
        name: 'Reynaldo',
        username: 'reynaldo',
        email: 'reynaldo@aiem.app',
      ),
      ProjectRole.ketuaPelaksana,
    ),
    DemoAccount(
      UserProfile(
        id: 'user-argo-002',
        name: 'Muhamad Argo Iman',
        username: 'argo',
        email: 'argo@aiem.app',
      ),
      ProjectRole.koorlap,
    ),
    DemoAccount(
      UserProfile(
        id: 'user-bekhyun-003',
        name: 'Bekhyun',
        username: 'bekhyun',
        email: 'bekhyun@aiem.app',
      ),
      ProjectRole.koordinatorDivisi,
    ),
    DemoAccount(
      UserProfile(
        id: 'user-hafiz-004',
        name: 'Hafiz Fayadh Ahmad',
        username: 'hafiz',
        email: 'hafiz@aiem.app',
      ),
      ProjectRole.koordinatorDivisi,
    ),
  ];

  UserProfile? _currentUser;
  final List<ProjectModel> _projects = [];
  final List<TaskItem> _tasks = [];
  final Map<String, List<DivisionDeliverable>> _deliverablesByDivision = {};
  final Map<String, Future<List<DivisionDeliverable>>> _deliverableLoads = {};

  final List<InviteTokenModel> _inviteTokens = [];
  final List<AuditLogEntry> _auditLogs = [];

  String? _activeProjectId;
  bool _isSimulationMode = false;
  ProjectRole? _simulatedRole;
  String? _simulatedDivisionId;
  bool _isBackendConnected = false;
  bool _isAuthenticating = false;
  bool _isRestoringSession = false;

  final ApiClient? apiClient;
  final AuthSessionStorage _sessionStorage;

  Future<String?>? _refreshInFlight;

  AuthProjectController({
    this.apiClient,
    AuthSessionStorage? sessionStorage,
    bool enableLocalSeed = false,
  }) : _sessionStorage = sessionStorage ?? AuthSessionStorage() {
    apiClient?.onTokenExpired = refreshAccessToken;
    if (enableLocalSeed) {
      _seedInitialSimulationData();
    }
  }

  bool get usesBackendAuth =>
      apiClient != null && ApiConfig.isApiConfigured;

  bool get isBackendConnected => _isBackendConnected;
  bool get isAuthenticating => _isAuthenticating;
  bool get isRestoringSession => _isRestoringSession;

  Future<String?> getAccessToken() => _sessionStorage.getAccessToken();

  /// Perbarui access token secara senyap memakai refresh_token tersimpan (single-flight).
  Future<String?> refreshAccessToken() {
    if (_refreshInFlight != null) return _refreshInFlight!;
    final future = _doRefreshAccessToken();
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) {
        _refreshInFlight = null;
      }
    });
    return future;
  }

  Future<String?> _doRefreshAccessToken() async {
    if (apiClient == null || !ApiConfig.isApiConfigured) return null;
    final rt = await _sessionStorage.getRefreshToken();
    if (rt == null || rt.isEmpty) return null;
    try {
      final resp = await apiClient!.request(
        'POST',
        '/auth/refresh',
        body: {'refresh_token': rt},
        allowRefreshRetry: false,
      );
      if (resp is Map<String, dynamic>) {
        final newAccess = resp['access_token']?.toString();
        final newRefresh = resp['refresh_token']?.toString();
        if (newAccess != null &&
            newAccess.isNotEmpty &&
            newRefresh != null &&
            newRefresh.isNotEmpty) {
          await _sessionStorage.saveTokens(
            accessToken: newAccess,
            refreshToken: newRefresh,
          );
          return newAccess;
        }
      }
    } catch (_) {
      // Jika refresh token juga sudah dicabut/kedaluwarsa, biarkan caller menangani.
    }
    return null;
  }

  @override
  void dispose() {
    apiClient?.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------
  // Getter identitas & proyek
  // ---------------------------------------------------------------------

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  bool get isSuperAdmin {
    final u = _currentUser;
    if (u == null) return false;
    return u.email.trim().toLowerCase() == 'admin@aiem.app' ||
        u.username.trim().toLowerCase() == 'admin';
  }

  List<ProjectModel> get allProjects => List.unmodifiable(_projects);

  List<ProjectModel> get activeProjects => _projects
      .where((p) => p.status == ProjectStatus.active && _isMemberOf(p))
      .toList(growable: false);

  List<ProjectModel> get archivedProjects => _projects
      .where((p) => p.status == ProjectStatus.archived && _isMemberOf(p))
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

  bool _isMemberOf(ProjectModel project) {
    final user = _currentUser;
    if (user == null) return false;
    return project.members.any((m) => m.userId == user.id && m.isActive);
  }

  ProjectMember? memberIn(ProjectModel project) {
    final user = _currentUser;
    if (user == null) return null;
    for (final member in project.members) {
      if (member.userId == user.id && member.isActive) return member;
    }
    return null;
  }

  /// Role diatur per proyek: satu akun bisa berbeda peran di proyek lain.
  ProjectRole roleIn(ProjectModel project) =>
      memberIn(project)?.role ?? ProjectRole.anggotaDivisi;

  ProjectMember? get currentMember {
    final project = activeProject;
    if (project == null) return null;
    return memberIn(project);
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
    if (project == null) return null;
    for (final division in project.divisions) {
      if (division.id == divId) return division;
    }
    return project.divisions.isNotEmpty ? project.divisions.first : null;
  }

  /// Pengguna berada di divisi Keamanan (akses catatan insiden).
  bool get viewerIsSecurity =>
      effectiveDivision?.hasFunction(DivisionFunction.keamanan) ?? false;

  /// Pengguna berada di divisi Bendahara.
  bool get viewerIsTreasury => effectiveDivision?.isTreasury ?? false;

  bool get viewerIsPubdok =>
      effectiveDivision?.hasFunction(DivisionFunction.pubdok) ?? false;

  bool get viewerIsSecretariat =>
      effectiveDivision?.hasFunction(DivisionFunction.sekretariat) ?? false;

  DivisionModel? divisionById(String? divisionId) {
    final project = activeProject;
    if (project == null || divisionId == null) return null;
    for (final division in project.divisions) {
      if (division.id == divisionId) return division;
    }
    return null;
  }

  // ---------------------------------------------------------------------
  // Data simulasi lokal
  // ---------------------------------------------------------------------

  void _seedInitialSimulationData() {
    final now = DateTime.now();
    DateTime inDays(int d) => now.add(Duration(days: d));

    const pid = mainProjectId;

    const divInti = DivisionModel(
      id: 'div-semnas-inti',
      projectId: pid,
      name: 'Inti & Operasional Lapangan',
      coordinatorName: 'Muhamad Argo Iman',
      isCoreLeadership: true,
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      modules: [
        CapabilityModule.taskChecklist,
        CapabilityModule.documentsLetters,
        CapabilityModule.rundownCoordination,
        CapabilityModule.securityEmergency,
        CapabilityModule.communication,
      ],
    );

    const divSekretaris = DivisionModel(
      id: 'div-semnas-sekre',
      projectId: pid,
      name: 'Sekretaris & Administrasi',
      coordinatorName: 'Nabila Putri',
      keyDeliverablesTotal: 1,
      keyDeliverablesCompleted: 1,
      functionTags: [DivisionFunction.sekretariat],
      modules: [
        CapabilityModule.taskChecklist,
        CapabilityModule.documentsLetters,
        CapabilityModule.communication,
      ],
    );

    const divBendahara = DivisionModel(
      id: 'div-semnas-bendahara',
      projectId: pid,
      name: 'Bendahara',
      coordinatorName: 'Tari Rahmawati',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      functionTags: [DivisionFunction.keuangan],
      modules: [
        CapabilityModule.taskChecklist,
        CapabilityModule.financeRab,
        CapabilityModule.documentsLetters,
        CapabilityModule.communication,
      ],
    );

    const divAcara = DivisionModel(
      id: 'div-semnas-acara',
      projectId: pid,
      name: 'Acara & Stage',
      coordinatorName: 'Dimas Pratama',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 1,
      functionTags: [DivisionFunction.acara, DivisionFunction.produksi],
      modules: [
        CapabilityModule.taskChecklist,
        CapabilityModule.rundownCoordination,
        CapabilityModule.blueprint2d,
        CapabilityModule.financeRab,
        CapabilityModule.communication,
      ],
    );

    const divLogPub = DivisionModel(
      id: 'div-semnas-logpub',
      projectId: pid,
      name: 'Logistik, Pubdok & Keamanan',
      coordinatorName: 'Hafiz Fayadh Ahmad',
      keyDeliverablesTotal: 2,
      keyDeliverablesCompleted: 0,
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
        CapabilityModule.financeRab,
        CapabilityModule.communication,
      ],
    );

    ProjectMember member(
      String id,
      UserProfile profile, {
      required ProjectRole role,
      required DivisionModel division,
    }) {
      return ProjectMember(
        id: id,
        projectId: pid,
        userId: profile.id,
        userName: profile.name,
        userEmail: profile.email,
        role: role,
        divisionId: division.id,
        divisionName: division.name,
      );
    }

    final argo = demoAccounts[0].profile;
    final raka = demoAccounts[1].profile;
    final tari = demoAccounts[2].profile;
    final salsa = demoAccounts[3].profile;
    const nabila = UserProfile(
      id: 'user-nabila-004',
      name: 'Nabila Putri',
      username: 'nabilaputri',
      email: 'nabila.putri@aiem.app',
    );
    const dimas = UserProfile(
      id: 'user-dimas-006',
      name: 'Dimas Pratama',
      username: 'dimaspratama',
      email: 'dimas.pratama@aiem.app',
    );
    const hafiz = UserProfile(
      id: 'user-hafiz-002',
      name: 'Hafiz Fayadh Ahmad',
      username: 'hafizfayadh',
      email: 'hafiz.fayadh@aiem.app',
    );
    const fikri = UserProfile(
      id: 'user-fikri-009',
      name: 'Fikri Ramadhan',
      username: 'fikriramadhan',
      email: 'fikri.ramadhan@aiem.app',
    );

    _projects.addAll([
      ProjectModel(
        id: pid,
        name: 'Seminar Nasional Ilmu Komputer 2026',
        description:
            'Seminar teknologi dan pameran karya mahasiswa Ilmu Komputer tingkat fakultas.',
        eventDate: inDays(14),
        location: 'Aula Gedung G, Kampus UNJ',
        status: ProjectStatus.active,
        templateName: 'Seminar / Workshop',
        createdByUserId: argo.id,
        createdAt: now.subtract(const Duration(days: 5)),
        divisions: const [
          divInti,
          divSekretaris,
          divBendahara,
          divAcara,
          divLogPub,
        ],
        members: [
          member('mem-001', argo,
              role: ProjectRole.ketuaPelaksana, division: divInti),
          member('mem-002', raka, role: ProjectRole.koorlap, division: divInti),
          member('mem-003', nabila,
              role: ProjectRole.koordinatorDivisi, division: divSekretaris),
          member('mem-004', tari,
              role: ProjectRole.koordinatorDivisi, division: divBendahara),
          member('mem-005', dimas,
              role: ProjectRole.koordinatorDivisi, division: divAcara),
          member('mem-006', hafiz,
              role: ProjectRole.koordinatorDivisi, division: divLogPub),
          member('mem-007', salsa,
              role: ProjectRole.anggotaDivisi, division: divLogPub),
          member('mem-008', fikri,
              role: ProjectRole.anggotaDivisi, division: divAcara),
        ],
      ),
      _seedPkkmbProject(now),
      ProjectModel(
        id: 'proj-workshop-2025',
        name: 'Workshop Mobile Development 2025',
        description:
            'Pelatihan intensif pengembangan aplikasi Android untuk mahasiswa baru.',
        eventDate: now.subtract(const Duration(days: 45)),
        location: 'Lab Komputer Gedung A',
        status: ProjectStatus.archived,
        templateName: 'Seminar / Workshop',
        createdByUserId: argo.id,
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
        members: [
          ProjectMember(
            id: 'mem-ws-001',
            projectId: 'proj-workshop-2025',
            userId: argo.id,
            userName: argo.name,
            userEmail: argo.email,
            role: ProjectRole.ketuaPelaksana,
            divisionId: 'div-ws-inti',
            divisionName: 'Inti & Operasional Lapangan',
          ),
        ],
      ),
    ]);

    TaskItem task(
      String id,
      String divisionId,
      String title,
      String pic, {
      TaskStatus status = TaskStatus.todo,
      TaskSource source = TaskSource.manual,
      TaskPriority priority = TaskPriority.medium,
      int? dueInDays,
      bool reminder = false,
      bool wholeDivision = false,
      String description = '',
      String? fromDivisionId,
      String? fromDivisionName,
      String projectId = pid,
    }) {
      return TaskItem(
        id: id,
        projectId: projectId,
        divisionId: divisionId,
        title: title,
        description: description,
        assigneeName: pic,
        status: status,
        source: source,
        priority: priority,
        dueDate: dueInDays == null ? null : inDays(dueInDays),
        hasReminder: reminder,
        reminderForWholeDivision: wholeDivision,
        updatedBy: pic,
        updatedAt: now.subtract(const Duration(hours: 6)),
        requestedByDivisionId: fromDivisionId,
        requestedByDivisionName: fromDivisionName,
      );
    }

    _tasks.addAll([
      task('task-001', divInti.id,
          'Finalisasi susunan panitia dan pembagian modul divisi', argo.name,
          status: TaskStatus.done, dueInDays: -2),
      task('task-002', divInti.id,
          'Pengesahan dokumen tata tertib peserta dan panitia', argo.name,
          status: TaskStatus.inProgress,
          source: TaskSource.meetingMinutes,
          priority: TaskPriority.high,
          dueInDays: 2,
          reminder: true),
      task('task-002b', divInti.id,
          'Gladi bersih bersama seluruh koordinator', raka.name,
          dueInDays: 12, priority: TaskPriority.high),
      task('task-003', divSekretaris.id,
          'Publikasi catatan rapat perdana ke seluruh divisi', nabila.name,
          status: TaskStatus.done,
          source: TaskSource.meetingMinutes,
          dueInDays: -1),
      task('task-003b', divSekretaris.id,
          'Susun surat undangan narasumber utama', nabila.name,
          status: TaskStatus.inProgress, dueInDays: 3),
      task('task-004', divBendahara.id,
          'Konsolidasi RAB awal dari usulan tiap divisi', tari.name,
          status: TaskStatus.inProgress,
          priority: TaskPriority.high,
          dueInDays: 1),
      task('task-004b', divBendahara.id, 'Rekap pemasukan sponsor tahap 1',
          tari.name,
          dueInDays: 6),
      task('task-005', divAcara.id,
          'Susun rundown umum dan rundown panitia inti', dimas.name,
          status: TaskStatus.done,
          source: TaskSource.meetingMinutes,
          dueInDays: -3),
      task('task-005b', divAcara.id, 'Konfirmasi kehadiran dua narasumber',
          fikri.name,
          status: TaskStatus.waiting,
          dueInDays: -1,
          priority: TaskPriority.high),
      task('task-006', divLogPub.id,
          'Konfirmasi peminjaman proyektor dan tata suara aula', hafiz.name,
          source: TaskSource.meetingMinutes,
          priority: TaskPriority.high,
          dueInDays: 3,
          reminder: true,
          wholeDivision: true),
      task('task-007', divLogPub.id, 'Buat shot-list dokumentasi per sesi',
          salsa.name,
          status: TaskStatus.inProgress, dueInDays: 5),
      task('task-008', divLogPub.id, 'Siapkan dua mikrofon nirkabel cadangan',
          hafiz.name,
          status: TaskStatus.requested,
          source: TaskSource.divisionRequest,
          dueInDays: 10,
          description: 'Untuk sesi tanya jawab agar mic tidak bergantian.',
          fromDivisionId: divAcara.id,
          fromDivisionName: divAcara.name),
      task('task-009', divSekretaris.id,
          'Cetak 150 lembar daftar hadir peserta', nabila.name,
          status: TaskStatus.requested,
          source: TaskSource.divisionRequest,
          dueInDays: 11,
          fromDivisionId: divAcara.id,
          fromDivisionName: divAcara.name),
      task('task-pk-001', 'div-pk-pubdok', 'Desain twibbon PKKMB versi final',
          argo.name,
          status: TaskStatus.inProgress,
          dueInDays: 4,
          projectId: 'proj-pkkmb-2026'),
    ]);

    _inviteTokens.addAll([
      InviteTokenModel(
        token: 'AIEM-KOOR-ACARA-2026',
        projectId: pid,
        projectName: 'Seminar Nasional Ilmu Komputer 2026',
        targetRole: ProjectRole.koordinatorDivisi,
        divisionId: divAcara.id,
        divisionName: divAcara.name,
        invitedByName: argo.name,
        expiresAt: inDays(3),
      ),
      InviteTokenModel(
        token: 'AIEM-EXPIRED-001',
        projectId: pid,
        projectName: 'Seminar Nasional Ilmu Komputer 2026',
        targetRole: ProjectRole.anggotaDivisi,
        divisionId: divLogPub.id,
        divisionName: divLogPub.name,
        invitedByName: hafiz.name,
        expiresAt: now.subtract(const Duration(hours: 2)),
      ),
    ]);
  }

  /// Proyek kedua: akun yang sama memegang peran berbeda (Anggota Pubdok).
  ProjectModel _seedPkkmbProject(DateTime now) {
    const pid = 'proj-pkkmb-2026';
    const divisions = [
      DivisionModel(
        id: 'div-pk-inti',
        projectId: pid,
        name: 'Inti Kepanitiaan',
        coordinatorName: 'Raka Pratama',
        isCoreLeadership: true,
        keyDeliverablesTotal: 2,
        modules: [
          CapabilityModule.taskChecklist,
          CapabilityModule.documentsLetters,
          CapabilityModule.rundownCoordination,
          CapabilityModule.communication,
        ],
      ),
      DivisionModel(
        id: 'div-pk-acara',
        projectId: pid,
        name: 'Acara',
        coordinatorName: 'Dimas Pratama',
        functionTags: [DivisionFunction.acara],
        modules: [
          CapabilityModule.taskChecklist,
          CapabilityModule.rundownCoordination,
          CapabilityModule.communication,
        ],
      ),
      DivisionModel(
        id: 'div-pk-pubdok',
        projectId: pid,
        name: 'Publikasi & Dokumentasi',
        coordinatorName: 'Salsa Nadia',
        keyDeliverablesTotal: 2,
        functionTags: [DivisionFunction.pubdok],
        modules: [
          CapabilityModule.taskChecklist,
          CapabilityModule.publicationDocumentation,
          CapabilityModule.communication,
        ],
      ),
      DivisionModel(
        id: 'div-pk-bendahara',
        projectId: pid,
        name: 'Bendahara',
        coordinatorName: 'Tari Rahmawati',
        functionTags: [DivisionFunction.keuangan],
        modules: [
          CapabilityModule.taskChecklist,
          CapabilityModule.financeRab,
          CapabilityModule.communication,
        ],
      ),
    ];

    final argo = demoAccounts[0].profile;
    final raka = demoAccounts[1].profile;
    final tari = demoAccounts[2].profile;
    final salsa = demoAccounts[3].profile;

    ProjectMember member(
      String id,
      UserProfile profile,
      ProjectRole role,
      DivisionModel division,
    ) {
      return ProjectMember(
        id: id,
        projectId: pid,
        userId: profile.id,
        userName: profile.name,
        userEmail: profile.email,
        role: role,
        divisionId: division.id,
        divisionName: division.name,
      );
    }

    return ProjectModel(
      id: pid,
      name: 'PKKMB Fakultas MIPA 2026',
      description:
          'Pengenalan kehidupan kampus untuk 900 mahasiswa baru selama dua hari.',
      eventDate: now.add(const Duration(days: 38)),
      location: 'Lapangan & Auditorium Fakultas',
      status: ProjectStatus.active,
      templateName: 'Acara Besar / PKKMB',
      createdByUserId: raka.id,
      createdAt: now.subtract(const Duration(days: 2)),
      divisions: divisions,
      members: [
        member('mem-pk-001', raka, ProjectRole.ketuaPelaksana, divisions[0]),
        member('mem-pk-002', salsa, ProjectRole.koordinatorDivisi,
            divisions[2]),
        member('mem-pk-003', argo, ProjectRole.anggotaDivisi, divisions[2]),
        member('mem-pk-004', tari, ProjectRole.koordinatorDivisi,
            divisions[3]),
      ],
    );
  }

  // ---------------------------------------------------------------------
  // Autentikasi
  // ---------------------------------------------------------------------

  // ---------------------------------------------------------------------
  // Autentikasi
  // ---------------------------------------------------------------------

  void loginWithGoogle() => loginAs(demoAccounts.first.profile);

  void loginAs(UserProfile profile) {
    _currentUser = profile;
    notifyListeners();
  }


  ProjectRole _backendRole(String? value) {
    switch (value) {
      case 'project_leader':
        return ProjectRole.ketuaPelaksana;
      case 'field_coordinator':
        return ProjectRole.koorlap;
      case 'division_coordinator':
        return ProjectRole.koordinatorDivisi;
      case 'division_member':
        return ProjectRole.anggotaDivisi;
      default:
        return ProjectRole.anggotaDivisi;
    }
  }

  CapabilityModule? _backendModule(String value) {
    const mapping = {
      'task_checklist': CapabilityModule.taskChecklist,
      'documents_letters': CapabilityModule.documentsLetters,
      'finance_rab': CapabilityModule.financeRab,
      'blueprint_2d': CapabilityModule.blueprint2d,
      'logistics_inventory': CapabilityModule.logisticsInventory,
      'rundown_coordination': CapabilityModule.rundownCoordination,
      'medical_p3k': CapabilityModule.medicalP3k,
      'security_emergency': CapabilityModule.securityEmergency,
      'pubdok': CapabilityModule.publicationDocumentation,
      'communication': CapabilityModule.communication,
    };
    return mapping[value];
  }

  DivisionFunction _backendFunction(String value) {
    return DivisionFunction.values.firstWhere(
      (item) => item.name == value,
      orElse: () => DivisionFunction.lainnya,
    );
  }

  Future<void> _loadBackendProjects(String accessToken) async {
    final response = await apiClient!.get(
      '/projects',
      accessToken: accessToken,
    );

    if (response is! List) {
      throw const FormatException('Daftar proyek dari server tidak valid.');
    }

    final loadedProjects = <ProjectModel>[];

    for (final entry in response) {
      if (entry is! Map<String, dynamic>) continue;

      final rawProject = entry['project'];
      if (rawProject is! Map<String, dynamic>) continue;

      final projectId = rawProject['id']?.toString();
      if (projectId == null || projectId.isEmpty) continue;

      final divisionResponse = await apiClient!.get(
        '/projects/$projectId/divisions',
        accessToken: accessToken,
      );

      if (divisionResponse is! List) {
        throw FormatException('Data divisi proyek $projectId tidak valid.');
      }

      final divisions = <DivisionModel>[];

      for (final rawDivision in divisionResponse) {
        if (rawDivision is! Map<String, dynamic>) continue;

        final moduleKeys = rawDivision['enabled_modules'];
        final functionTags = rawDivision['function_tags'];

        divisions.add(
          DivisionModel(
            id: rawDivision['id'].toString(),
            projectId: projectId,
            name: rawDivision['name']?.toString() ?? 'Divisi',
            modules: moduleKeys is List
                ? moduleKeys
                    .map((item) => _backendModule(item.toString()))
                    .whereType<CapabilityModule>()
                    .toList()
                : const [],
            functionTags: functionTags is List
                ? functionTags
                    .map((item) => _backendFunction(item.toString()))
                    .toList()
                : const [],
            keyDeliverablesTotal: 0,
            keyDeliverablesCompleted: 0,
          ),
        );
      }

      final role = _backendRole(entry['my_role']?.toString());
      final divisionId = entry['my_division_id']?.toString();
      final myDivision = divisions.where(
        (division) => division.id == divisionId,
      );

      final createdAt = DateTime.tryParse(
            rawProject['created_at']?.toString() ?? '',
          ) ??
          DateTime.now();

      final eventDate = DateTime.tryParse(
            rawProject['event_date']?.toString() ?? '',
          ) ??
          createdAt;

      final status = rawProject['status']?.toString() == 'archived'
          ? ProjectStatus.archived
          : ProjectStatus.active;

      final user = _currentUser;

      loadedProjects.add(
        ProjectModel(
          id: projectId,
          name: rawProject['name']?.toString() ?? 'Proyek',
          description: rawProject['description']?.toString() ?? '',
          eventDate: eventDate,
          location: rawProject['location_text']?.toString(),
          status: status,
          templateName: rawProject['template_key']?.toString() ?? '',
          createdByUserId: '',
          createdAt: createdAt,
          divisions: divisions,
          members: user == null
              ? const []
              : [
                  ProjectMember(
                    id: 'backend-membership-$projectId',
                    projectId: projectId,
                    userId: user.id,
                    userName: user.name,
                    userEmail: user.email,
                    role: role,
                    divisionId: divisionId,
                    divisionName:
                        myDivision.isEmpty ? null : myDivision.first.name,
                  ),
                ],
        ),
      );
    }

    _projects
      ..clear()
      ..addAll(loadedProjects);

    // Muat tugas & deliverable kunci dari backend untuk tiap proyek.
    final loadedTasks = <TaskItem>[];
    _deliverablesByDivision.clear();
    for (final project in loadedProjects) {
      try {
        final taskResponse = await apiClient!.get(
          '/projects/${project.id}/tasks',
          accessToken: accessToken,
        );
        if (taskResponse is List) {
          for (final rawTask in taskResponse) {
            if (rawTask is! Map<String, dynamic>) continue;
            loadedTasks.add(_mapBackendTask(project.id, rawTask));
          }
        }
      } catch (_) {}

      for (final div in project.divisions) {
        try {
          final delivResp = await apiClient!.get(
            '/projects/${project.id}/deliverables?division_id=${div.id}',
            accessToken: accessToken,
          );
          if (delivResp is List) {
            _deliverablesByDivision[_deliverableCacheKey(project.id, div.id)] =
                delivResp
                    .whereType<Map<String, dynamic>>()
                    .map(DivisionDeliverable.fromJson)
                    .toList();
          }
        } catch (_) {}
      }
    }
    _tasks
      ..clear()
      ..addAll(loadedTasks);

    _isBackendConnected = true;
    _activeProjectId = null;
    _resetSimulation();
    notifyListeners();
  }

  TaskItem _mapBackendTask(String projectId, Map<String, dynamic> raw) {
    TaskStatus mapStatus(String? s) {
      switch (s) {
        case 'in_progress':
          return TaskStatus.inProgress;
        case 'waiting':
          return TaskStatus.waiting;
        case 'done':
          return TaskStatus.done;
        case 'requested':
          return TaskStatus.requested;
        case 'rejected':
        case 'cancelled':
          return TaskStatus.cancelled;
        default:
          return TaskStatus.todo;
      }
    }

    TaskPriority mapPriority(String? p) {
      switch (p) {
        case 'high':
          return TaskPriority.high;
        case 'low':
          return TaskPriority.low;
        default:
          return TaskPriority.medium;
      }
    }

    TaskSource mapSource(String? s) {
      switch (s) {
        case 'meeting_action':
          return TaskSource.meetingMinutes;
        case 'division_request':
          return TaskSource.divisionRequest;
        default:
          return TaskSource.manual;
      }
    }

    return TaskItem(
      id: raw['id']?.toString() ?? 'task-${DateTime.now().microsecondsSinceEpoch}',
      projectId: projectId,
      divisionId: raw['division_id']?.toString() ?? '',
      title: raw['title']?.toString() ?? 'Tugas',
      description: raw['description']?.toString() ?? '',
      assigneeName: _currentUser?.name ?? 'Panitia',
      status: mapStatus(raw['status']?.toString()),
      source: mapSource(raw['source_type']?.toString()),
      priority: mapPriority(raw['priority']?.toString()),
      dueDate: DateTime.tryParse(raw['due_at']?.toString() ?? ''),
      updatedBy: _currentUser?.name ?? 'Panitia',
      updatedAt: DateTime.tryParse(raw['updated_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  /// Memulihkan sesi tersimpan dari backend saat aplikasi dibuka.
  Future<void> restoreSession() async {
    if (!usesBackendAuth || _isRestoringSession || _currentUser != null) return;
    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) return;

    _isRestoringSession = true;
    notifyListeners();
    try {
      final response = await apiClient!.get('/auth/me', accessToken: token);
      if (response is Map<String, dynamic> &&
          response['user'] is Map<String, dynamic>) {
        final user = response['user'] as Map<String, dynamic>;
        final email = user['email']?.toString() ?? '';
        _currentUser = UserProfile(
          id: user['id'].toString(),
          name: user['full_name']?.toString() ?? 'Panitia AIEM',
          username: user['username']?.toString() ?? email.split('@').first,
          email: email,
        );
        await _loadBackendProjects(token);
      }
    } catch (_) {
      // Token kadaluwarsa atau server offline — bersihkan sesi tersimpan.
      await _sessionStorage.clearTokens();
      _isBackendConnected = false;
    } finally {
      _isRestoringSession = false;
      notifyListeners();
    }
  }

  /// Mendaftar akun baru langsung ke backend FastAPI (`POST /auth/register`).
  Future<void> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    final trimmedName = fullName.trim();
    _isAuthenticating = true;
    notifyListeners();

    try {
      if (!usesBackendAuth) {
        throw const ApiException(
          statusCode: 0,
          code: 'BACKEND_NOT_CONFIGURED',
          message: 'Backend API AIEM belum dikonfigurasi.',
        );
      }

      final response = await apiClient!.post(
        '/auth/register',
        body: {
          'full_name': trimmedName,
          'email': trimmedEmail,
          'password': password,
        },
      );
      if (response is! Map<String, dynamic>) {
        throw const FormatException('Respons pendaftaran tidak valid.');
      }
      final user = response['user'];
      final accessToken = response['access_token']?.toString();
      final refreshToken = response['refresh_token']?.toString();
      if (user is! Map<String, dynamic> ||
          accessToken == null ||
          accessToken.isEmpty ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        throw const FormatException('Data akun/token dari server tidak valid.');
      }

      await _sessionStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
      loginAs(
        UserProfile(
          id: user['id'].toString(),
          name: user['full_name'].toString(),
          username: user['username']?.toString() ??
              trimmedEmail.split('@').first,
          email: user['email'].toString(),
        ),
      );
      await _loadBackendProjects(accessToken);
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  Future<void> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim().toLowerCase();
    _isAuthenticating = true;
    notifyListeners();

    try {
      if (!usesBackendAuth) {
        throw const ApiException(
          statusCode: 0,
          code: 'BACKEND_NOT_CONFIGURED',
          message: 'Backend API AIEM belum dikonfigurasi.',
        );
      }

      final response = await apiClient!.post(
        '/auth/login',
        body: {
          'email': trimmedEmail,
          'password': password,
        },
      );

      if (response is! Map<String, dynamic>) {
        throw const FormatException(
          'Respons login dari server tidak valid.',
        );
      }

      final user = response['user'];

      if (user is! Map<String, dynamic>) {
        throw const FormatException(
          'Data pengguna dari server tidak valid.',
        );
      }

      final accessToken = response['access_token']?.toString();
      final refreshToken = response['refresh_token']?.toString();

      if (accessToken == null ||
          accessToken.isEmpty ||
          refreshToken == null ||
          refreshToken.isEmpty) {
        throw const FormatException(
          'Token autentikasi tidak ditemukan.',
        );
      }

      await _sessionStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      loginAs(
        UserProfile(
          id: user['id'].toString(),
          name: user['full_name'].toString(),
          username: user['username']?.toString() ??
              trimmedEmail.split('@').first,
          email: user['email'].toString(),
        ),
      );

      await _loadBackendProjects(accessToken);
    } finally {
      _isAuthenticating = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    if (usesBackendAuth && _isBackendConnected) {
      final accessToken = await _sessionStorage.getAccessToken();

      if (accessToken != null && accessToken.isNotEmpty) {
        try {
          await apiClient!.post(
            '/auth/logout',
            accessToken: accessToken,
          );
        } catch (_) {
          // Tetap hapus sesi lokal meskipun server tidak dapat dijangkau.
        }
      }
    }

    await _sessionStorage.clearTokens();

    _currentUser = null;
    _activeProjectId = null;
    _isBackendConnected = false;
    _projects.clear();
    _tasks.clear();
    _deliverablesByDivision.clear();
    _resetSimulation();
    notifyListeners();
  }

  void selectProject(String projectId) {
    _activeProjectId = projectId;
    _resetSimulation();
    notifyListeners();
  }

  void clearActiveProject() {
    _activeProjectId = null;
    _resetSimulation();
    notifyListeners();
  }

  void _resetSimulation() {
    _isSimulationMode = false;
    _simulatedRole = null;
    _simulatedDivisionId = null;
  }

  // ---------------------------------------------------------------------
  // Proyek
  // ---------------------------------------------------------------------

  String _toBackendModuleKey(CapabilityModule m) {
    switch (m) {
      case CapabilityModule.taskChecklist:
        return 'task_checklist';
      case CapabilityModule.documentsLetters:
        return 'documents_letters';
      case CapabilityModule.financeRab:
        return 'finance_rab';
      case CapabilityModule.blueprint2d:
        return 'blueprint_2d';
      case CapabilityModule.logisticsInventory:
        return 'logistics_inventory';
      case CapabilityModule.rundownCoordination:
        return 'rundown_coordination';
      case CapabilityModule.medicalP3k:
        return 'medical_p3k';
      case CapabilityModule.securityEmergency:
        return 'security_emergency';
      case CapabilityModule.publicationDocumentation:
        return 'pubdok';
      case CapabilityModule.communication:
        return 'communication';
    }
  }

  /// Membuat proyek baru langsung di backend FastAPI + MySQL sehingga
  /// mendapatkan UUID asli untuk seluruh endpoint (AI, WS, Chat, Tugas, dll).
  Future<ProjectModel> createProjectOnBackend({
    required String name,
    required String description,
    required DateTime eventDate,
    String? location,
    required String templateName,
    required List<DivisionDraftInput> divisionDrafts,
  }) async {
    if (!_isBackendConnected || apiClient == null) {
      return createProject(
        name: name,
        description: description,
        eventDate: eventDate,
        location: location,
        templateName: templateName,
        divisionDrafts: divisionDrafts,
      );
    }

    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw const ApiException(
        statusCode: 401,
        code: 'UNAUTHENTICATED',
        message: 'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }

    final response = await apiClient!.post(
      '/projects',
      accessToken: token,
      body: {
        'name': name.trim(),
        if (description.trim().isNotEmpty) 'description': description.trim(),
        'event_date': eventDate.toUtc().toIso8601String(),
        if (location != null && location.trim().isNotEmpty)
          'location_text': location.trim(),
        'template_key': 'custom',
        'custom_divisions': divisionDrafts
            .map(
              (d) => {
                'name': d.name.trim(),
                'function_tags': d.functionTags.isEmpty
                    ? ['lainnya']
                    : d.functionTags.map((t) => t.name).toList(),
                'modules': d.modules.map(_toBackendModuleKey).toList(),
              },
            )
            .toList(),
      },
    );

    if (response is! Map<String, dynamic> || response['id'] == null) {
      throw const FormatException('Respons pembuatan proyek dari server tidak valid.');
    }

    final createdId = response['id'].toString();
    await _loadBackendProjects(token);
    selectProject(createdId);
    final created = activeProject;
    if (created == null) {
      throw const FormatException('Proyek baru tidak ditemukan setelah sinkronisasi.');
    }
    return created;
  }

  /// Muat ulang daftar tugas proyek aktif dari backend MySQL.
  Future<void> refreshProjectTasks(String projectId) async {
    if (!_isBackendConnected || apiClient == null) return;
    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) return;
    try {
      final taskResponse = await apiClient!.get(
        '/projects/$projectId/tasks',
        accessToken: token,
      );
      if (taskResponse is List) {
        _tasks.removeWhere((t) => t.projectId == projectId);
        for (final rawTask in taskResponse) {
          if (rawTask is! Map<String, dynamic>) continue;
          _tasks.add(_mapBackendTask(projectId, rawTask));
        }
        notifyListeners();
      }
    } catch (_) {}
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
          functionTags: List.unmodifiable(draft.functionTags),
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
    recordAudit(
      projectId: newProject.id,
      action:
          'Membuat proyek "${newProject.name}" dengan template $templateName',
    );
    notifyListeners();
    return newProject;
  }


  // ---------------------------------------------------------------------
  // Deliverable divisi
  // ---------------------------------------------------------------------

  String _deliverableCacheKey(String projectId, String divisionId) =>
      '$projectId::$divisionId';

  List<DivisionDeliverable> deliverablesForDivision(
    String projectId,
    String divisionId,
  ) =>
      List.unmodifiable(
        _deliverablesByDivision[_deliverableCacheKey(projectId, divisionId)] ??
            const <DivisionDeliverable>[],
      );

  Future<List<DivisionDeliverable>> loadDeliverables(
    String projectId,
    String divisionId,
  ) async {
    if (!usesBackendAuth) return const [];

    final key = _deliverableCacheKey(projectId, divisionId);
    final cached = _deliverablesByDivision[key];
    if (cached != null) return List.unmodifiable(cached);

    final pending = _deliverableLoads[key];
    if (pending != null) return pending;

    final future = _fetchDeliverables(projectId, divisionId);
    _deliverableLoads[key] = future;

    try {
      final items = await future;
      _deliverablesByDivision[key] = items;
      return List.unmodifiable(items);
    } catch (_) {
      _deliverableLoads.remove(key);
      rethrow;
    } finally {
      _deliverableLoads.remove(key);
    }
  }

  Future<List<DivisionDeliverable>> _fetchDeliverables(
    String projectId,
    String divisionId,
  ) async {
    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final response = await apiClient!.get(
      '/projects/$projectId/deliverables?division_id=$divisionId',
      accessToken: token,
    );

    if (response is! List) {
      throw const FormatException('Respons daftar deliverable tidak valid.');
    }

    return response
        .whereType<Map<String, dynamic>>()
        .map(DivisionDeliverable.fromJson)
        .toList();
  }

  Future<void> toggleDeliverable(
    String projectId,
    String divisionId,
    DivisionDeliverable item,
  ) async {
    if (!usesBackendAuth) return;

    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    final nextValue = !item.isFulfilled;
    await apiClient!.patch(
      '/projects/$projectId/deliverables/${item.id}',
      body: {'is_fulfilled': nextValue},
      accessToken: token,
    );

    final key = _deliverableCacheKey(projectId, divisionId);
    final current = _deliverablesByDivision[key] ?? const [];
    _deliverablesByDivision[key] = current
        .map(
          (entry) => entry.id == item.id
              ? entry.copyWith(
                  isFulfilled: nextValue,
                  fulfilledAt: nextValue ? DateTime.now() : null,
                )
              : entry,
        )
        .toList();

    notifyListeners();
  }

  Future<void> createDeliverable({
    required String projectId,
    required String divisionId,
    required String moduleKey,
    required String title,
  }) async {
    if (!usesBackendAuth) {
      throw StateError('Tambah deliverable hanya tersedia saat terhubung ke backend.');
    }

    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }

    await apiClient!.post(
      '/projects/$projectId/deliverables',
      body: {
        'division_id': divisionId,
        'module_key': moduleKey,
        'title': title.trim(),
      },
      accessToken: token,
    );

    final key = _deliverableCacheKey(projectId, divisionId);
    _deliverablesByDivision.remove(key);
    _deliverableLoads.remove(key);
    await loadDeliverables(projectId, divisionId);
    notifyListeners();
  }

  Future<void> deleteDeliverable(
    String projectId,
    String divisionId,
    DivisionDeliverable item,
  ) async {
    if (!usesBackendAuth) return;
    final token = await _sessionStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      throw StateError('Sesi login tidak ditemukan. Silakan login kembali.');
    }
    await apiClient!.delete(
      '/projects/$projectId/deliverables/${item.id}',
      accessToken: token,
    );
    final key = _deliverableCacheKey(projectId, divisionId);
    final current = _deliverablesByDivision[key] ?? const [];
    _deliverablesByDivision[key] =
        current.where((entry) => entry.id != item.id).toList();
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Tugas & progres (Task Management + Progress Dashboard)
  // ---------------------------------------------------------------------

  List<TaskItem> tasksForProject(String projectId) =>
      _tasks.where((t) => t.projectId == projectId).toList(growable: false);

  List<TaskItem> tasksForDivision(String projectId, String divisionId) {
    return _tasks
        .where((t) => t.projectId == projectId && t.divisionId == divisionId)
        .toList(growable: false);
  }

  /// Permintaan dari divisi lain yang menunggu respons divisi ini.
  List<TaskItem> incomingRequests(String divisionId) => _tasks
      .where((t) => t.divisionId == divisionId && t.isPendingRequest)
      .toList(growable: false);

  /// Permintaan yang dikirim divisi ini ke divisi lain (status tetap terlihat).
  List<TaskItem> outgoingRequests(String divisionId) => _tasks
      .where((t) => t.requestedByDivisionId == divisionId)
      .toList(growable: false);

  /// Tugas yang PIC-nya pengguna saat ini.
  List<TaskItem> myTasks(String projectId) {
    final name = _currentUser?.name;
    if (name == null) return const [];
    return _tasks
        .where((t) =>
            t.projectId == projectId &&
            t.assigneeName == name &&
            t.countsTowardProgress)
        .toList(growable: false);
  }

  DivisionProgressSummary progressForDivision(DivisionModel division) {
    final divTasks = tasksForDivision(division.projectId, division.id);
    final cachedDelivs = _deliverablesByDivision[
        _deliverableCacheKey(division.projectId, division.id)];
    final delivTotal = cachedDelivs != null
        ? cachedDelivs.length
        : division.keyDeliverablesTotal;
    final delivDone = cachedDelivs != null
        ? cachedDelivs.where((d) => d.isFulfilled).length
        : division.keyDeliverablesCompleted;
    return DivisionProgressCalculator.calculate(
      divisionTasks: divTasks,
      deliverablesCompleted: delivDone,
      deliverablesTotal: delivTotal,
    );
  }

  ProjectDashboardStats statsFor(ProjectModel project) {
    final now = DateTime.now();
    final tasks = tasksForProject(project.id);
    final counted = tasks.where((t) => t.countsTowardProgress).toList();
    final summaries = project.divisions.map(progressForDivision).toList();
    int deliverablesOpen = 0;
    for (final d in project.divisions) {
      deliverablesOpen += d.keyDeliverablesTotal - d.keyDeliverablesCompleted;
    }
    return ProjectDashboardStats(
      overallProgress: DivisionProgressCalculator.overall(summaries),
      tasksDone: counted.where((t) => t.isCompleted).length,
      tasksTotal: counted.length,
      overdue: counted.where((t) => t.isOverdue(now)).length,
      dueSoon: counted.where((t) => t.isDueSoon(now)).length,
      pendingRequests: tasks.where((t) => t.isPendingRequest).length,
      deliverablesOpen: deliverablesOpen < 0 ? 0 : deliverablesOpen,
    );
  }

  bool addTask({
    required String divisionId,
    required String title,
    String description = '',
    required String assigneeName,
    DateTime? dueDate,
    TaskPriority priority = TaskPriority.medium,
    bool hasReminder = false,
    bool reminderForWholeDivision = false,
  }) {
    final project = activeProject;
    final user = _currentUser;
    final cleanedTitle = title.trim();

    if (project == null || user == null || cleanedTitle.isEmpty) {
      return false;
    }

    final divisionExists = project.divisions.any(
      (division) =>
          division.id == divisionId && division.projectId == project.id,
    );
    if (!divisionExists) return false;

    final now = DateTime.now();
    final newTask = TaskItem(
      id: 'task-${now.microsecondsSinceEpoch}',
      projectId: project.id,
      divisionId: divisionId,
      title: cleanedTitle,
      description: description.trim(),
      assigneeName:
          assigneeName.trim().isEmpty ? user.name : assigneeName.trim(),
      dueDate: dueDate,
      priority: priority,
      status: TaskStatus.todo,
      source: TaskSource.manual,
      hasReminder: hasReminder,
      reminderForWholeDivision: reminderForWholeDivision,
      updatedBy: user.name,
      updatedAt: now,
    );

    _tasks.insert(0, newTask);
    recordAudit(
      projectId: project.id,
      action: 'Menambahkan tugas "${newTask.title}"',
    );
    notifyListeners();

    if (_isBackendConnected && apiClient != null) {
      _syncCreateTaskToBackend(project.id, newTask);
    }
    return true;
  }

  Future<void> _syncCreateTaskToBackend(String projectId, TaskItem local) async {
    try {
      final token = await _sessionStorage.getAccessToken();
      if (token == null || token.isEmpty) return;
      final res = await apiClient!.post(
        '/projects/$projectId/tasks',
        accessToken: token,
        body: {
          'division_id': local.divisionId,
          'title': local.title,
          if (local.description.isNotEmpty) 'description': local.description,
          'priority': local.priority.name,
          if (local.dueDate != null) 'due_at': local.dueDate!.toUtc().toIso8601String(),
        },
      );
      if (res is Map<String, dynamic> && res['id'] != null) {
        final idx = _tasks.indexWhere((t) => t.id == local.id);
        if (idx != -1) {
          _tasks[idx] = _mapBackendTask(projectId, res);
          notifyListeners();
        }
      }
    } catch (_) {
      // Biarkan error tercatat tanpa merusak state UI
    }
  }

  /// Divisi A meminta tugas kepada divisi B (README 11.1).
  void requestTaskFromDivision({
    required String targetDivisionId,
    required String title,
    String description = '',
    DateTime? dueDate,
  }) {
    final project = activeProject;
    final user = _currentUser;
    final fromDivision = effectiveDivision;
    final target = divisionById(targetDivisionId);
    if (project == null || user == null || target == null) return;

    final now = DateTime.now();
    _tasks.insert(
      0,
      TaskItem(
        id: 'task-req-${now.microsecondsSinceEpoch}',
        projectId: project.id,
        divisionId: target.id,
        title: title.trim(),
        description: description.trim(),
        assigneeName: target.coordinatorName ?? 'Koordinator ${target.name}',
        dueDate: dueDate,
        status: TaskStatus.requested,
        source: TaskSource.divisionRequest,
        updatedBy: user.name,
        updatedAt: now,
        requestedByDivisionId: fromDivision?.id,
        requestedByDivisionName: fromDivision?.name ?? 'Umum',
      ),
    );
    recordAudit(
      projectId: project.id,
      action: 'Meminta tugas "${title.trim()}" kepada divisi ${target.name}',
    );
    notifyListeners();
  }

  /// Koordinator divisi tujuan menerima (menunjuk PIC) atau menolak.
  void respondToTaskRequest(
    String taskId, {
    required bool accept,
    String? picName,
    String? reason,
  }) {
    final user = _currentUser;
    final index = _tasks.indexWhere((t) => t.id == taskId);
    if (user == null || index == -1) return;
    final current = _tasks[index];

    _tasks[index] = current.copyWith(
      status: accept ? TaskStatus.todo : TaskStatus.cancelled,
      assigneeName: accept && picName != null && picName.trim().isNotEmpty
          ? picName.trim()
          : null,
      rejectionReason: accept
          ? null
          : ((reason == null || reason.trim().isEmpty)
              ? 'Ditolak tanpa alasan'
              : reason.trim()),
      updatedBy: user.name,
      updatedAt: DateTime.now(),
    );
    recordAudit(
      projectId: current.projectId,
      action: accept
          ? 'Menerima permintaan tugas "${current.title}"'
          : 'Menolak permintaan tugas "${current.title}"',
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

    recordAudit(
      projectId: current.projectId,
      action:
          'Mengubah status tugas "${current.title}" menjadi ${newStatus.label}',
    );
    notifyListeners();

    if (_isBackendConnected && apiClient != null) {
      _syncTaskStatusToBackend(current.projectId, taskId, newStatus);
    }
  }

  Future<void> _syncTaskStatusToBackend(
    String projectId,
    String taskId,
    TaskStatus status,
  ) async {
    try {
      final token = await _sessionStorage.getAccessToken();
      if (token == null || token.isEmpty) return;
      final backendStatus = switch (status) {
        TaskStatus.inProgress => 'in_progress',
        TaskStatus.waiting => 'waiting',
        TaskStatus.done => 'done',
        TaskStatus.requested => 'requested',
        TaskStatus.cancelled => 'cancelled',
        TaskStatus.todo => 'todo',
      };
      await apiClient!.post(
        '/projects/$projectId/tasks/$taskId/status',
        accessToken: token,
        body: {'status': backendStatus},
      );
    } catch (_) {}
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

  // ---------------------------------------------------------------------
  // Mode simulasi peran (README 8.4)
  // ---------------------------------------------------------------------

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

    recordAudit(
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

    recordAudit(
      projectId: project.id,
      action: 'Simulasi berpindah tampilan ke peran ${role.label}',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Undangan berjenjang (README 9)
  // ---------------------------------------------------------------------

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
    final codeSuffix =
        (now.millisecondsSinceEpoch % 10000).toString().padLeft(4, '0');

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
    recordAudit(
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
    final projectIndex = _projects.indexWhere((p) => p.id == invite.projectId);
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
    recordAudit(
      projectId: project.id,
      action:
          'Bergabung ke proyek melalui undangan sebagai ${invite.targetRole.label} (${invite.divisionName})',
    );
    notifyListeners();
    return const InviteValidationResult(isValid: true);
  }

  // ---------------------------------------------------------------------
  // Audit log: selalu mencatat akun asli, termasuk saat mode simulasi.
  // ---------------------------------------------------------------------

  void recordAudit({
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
