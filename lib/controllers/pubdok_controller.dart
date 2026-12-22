import 'package:flutter/foundation.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/models/pubdok_model.dart';

/// Controller modul Publikasi & Dokumentasi (README Bagian 18):
/// Creative Asset Tracker, Live Shot-List, kalender publikasi, dan
/// draf caption/rilis pers yang wajib ditinjau manusia.
class PubdokController extends ChangeNotifier {
  final AuthProjectController auth;

  final List<DesignRequest> _requests = [];
  final List<ShotListItem> _shots = [];
  final List<PublicationScheduleItem> _schedule = [];
  final List<CaptionDraft> _captions = [];

  PubdokController(this.auth, {bool enableLocalSeed = false}) {
    if (enableLocalSeed) {
      _seed();
    }
  }

  /// Muat antrean desain, shot-list, dan jadwal publikasi dari FastAPI backend.
  Future<void> loadProject(String projectId) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) return;

    try {
      final reqs = await auth.apiClient!.get(
        '/projects/$projectId/pubdok/requests',
        accessToken: token,
      );
      if (reqs is List) {
        _requests.removeWhere((r) => r.projectId == projectId);
        for (final row in reqs) {
          if (row is! Map<String, dynamic>) continue;
          _requests.add(
            DesignRequest(
              id: row['id'].toString(),
              projectId: projectId,
              requesterName: 'Panitia',
              requesterDivision: 'Divisi',
              type: _parseAssetType(row['asset_type']?.toString()),
              title: row['title']?.toString() ?? 'Request Desain',
              brief: row['description']?.toString() ?? '',
              deadline: DateTime.tryParse(row['due_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now().add(const Duration(days: 3)),
              status: _parseDesignStatus(row['status']?.toString()),
              resultLink: row['result_url']?.toString(),
            ),
          );
        }
      }

      final shots = await auth.apiClient!.get(
        '/projects/$projectId/pubdok/shot-list',
        accessToken: token,
      );
      if (shots is List) {
        _shots.removeWhere((s) => s.projectId == projectId);
        for (final row in shots) {
          if (row is! Map<String, dynamic>) continue;
          _shots.add(
            ShotListItem(
              id: row['id'].toString(),
              projectId: projectId,
              sessionTitle: row['shot_type']?.toString() == 'video'
                  ? 'Dokumentasi Video'
                  : 'Dokumentasi Foto',
              moment: row['moment_title']?.toString() ?? 'Momen Acara',
              isCaptured: row['is_captured'] == true,
            ),
          );
        }
      }

      final pubs = await auth.apiClient!.get(
        '/projects/$projectId/pubdok/publications',
        accessToken: token,
      );
      if (pubs is List) {
        _schedule.removeWhere((p) => p.projectId == projectId);
        for (final row in pubs) {
          if (row is! Map<String, dynamic>) continue;
          _schedule.add(
            PublicationScheduleItem(
              id: row['id'].toString(),
              projectId: projectId,
              phase: PublicationPhase.teaser,
              platform: _parsePlatform(row['platform']?.toString()),
              title: row['title']?.toString() ?? 'Konten Publikasi',
              scheduledAt:
                  DateTime.tryParse(row['scheduled_at']?.toString() ?? '')
                          ?.toLocal() ??
                      DateTime.now(),
              link: row['post_url']?.toString(),
            ),
          );
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  DesignAssetType _parseAssetType(String? v) {
    switch (v?.toLowerCase()) {
      case 'poster':
        return DesignAssetType.poster;
      case 'backdrop':
      case 'banner':
        return DesignAssetType.backdrop;
      case 'twibbon':
        return DesignAssetType.twibbon;
      case 'nametag':
        return DesignAssetType.nametag;
      case 'certificate':
      case 'sertifikat':
        return DesignAssetType.sertifikat;
      default:
        return DesignAssetType.lainnya;
    }
  }

  DesignRequestStatus _parseDesignStatus(String? v) {
    switch (v) {
      case 'in_progress':
        return DesignRequestStatus.inProgress;
      case 'needs_revision':
        return DesignRequestStatus.waitingRevision;
      case 'done':
        return DesignRequestStatus.done;
      default:
        return DesignRequestStatus.queued;
    }
  }

  String _backendDesignStatus(DesignRequestStatus s) {
    switch (s) {
      case DesignRequestStatus.queued:
        return 'queued';
      case DesignRequestStatus.inProgress:
        return 'in_progress';
      case DesignRequestStatus.waitingRevision:
        return 'needs_revision';
      case DesignRequestStatus.done:
        return 'done';
    }
  }

  PublicationPlatform _parsePlatform(String? v) {
    switch (v?.toLowerCase()) {
      case 'tiktok':
        return PublicationPlatform.tiktok;
      case 'youtube':
        return PublicationPlatform.youtube;
      case 'media':
      case 'linkedin':
      case 'website':
        return PublicationPlatform.media;
      case 'drive':
        return PublicationPlatform.drive;
      default:
        return PublicationPlatform.instagram;
    }
  }

  /// Hanya divisi Pubdok (dan Ketua) yang mengelola antrean & status.
  bool get canManage =>
      auth.viewerIsPubdok || auth.effectiveRole.canManageProject;

  List<DesignRequest> designRequests(String projectId) {
    final list = _requests.where((r) => r.projectId == projectId).toList();
    list.sort((a, b) {
      final byStatus = a.status.index.compareTo(b.status.index);
      return byStatus != 0 ? byStatus : a.deadline.compareTo(b.deadline);
    });
    return list;
  }

  List<ShotListItem> shotList(String projectId) =>
      _shots.where((s) => s.projectId == projectId).toList(growable: false);

  List<PublicationScheduleItem> schedule(String projectId) {
    final list = _schedule.where((s) => s.projectId == projectId).toList();
    list.sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    return list;
  }

  List<CaptionDraft> captions(String projectId) {
    final list = _captions.where((c) => c.projectId == projectId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  // ---------------------------------------------------------------------
  // Creative Asset Tracker
  // ---------------------------------------------------------------------

  void submitDesignRequest({
    required DesignAssetType type,
    required String title,
    required String brief,
    required DateTime deadline,
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    if (project == null || user == null) return;
    _requests.add(
      DesignRequest(
        id: 'design-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        requesterName: user.name,
        requesterDivision: auth.effectiveDivision?.name ?? 'Umum',
        type: type,
        title: title.trim(),
        brief: brief.trim(),
        deadline: deadline,
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action: 'Mengajukan request desain "${title.trim()}"',
    );
    notifyListeners();
    _syncCreateDesign(project.id, type, title.trim(), brief.trim(), deadline);
  }

  Future<void> _syncCreateDesign(
    String projectId,
    DesignAssetType type,
    String title,
    String brief,
    DateTime deadline,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/pubdok/requests',
        accessToken: token,
        body: {
          'asset_type': type.name,
          'title': title,
          'description': brief,
          'due_at': deadline.toUtc().toIso8601String(),
        },
      );
      await loadProject(projectId);
    } catch (_) {}
  }

  void advanceDesignStatus(String id) {
    final index = _requests.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final next = _requests[index].status.next;
    if (next == null) return;
    final pid = _requests[index].projectId;
    _requests[index] = _requests[index].copyWith(status: next);
    auth.recordAudit(
      projectId: pid,
      action:
          'Request desain "${_requests[index].title}" → ${next.label}',
    );
    notifyListeners();
    _syncUpdateDesign(pid, id, {'status': _backendDesignStatus(next)});
  }

  void setDesignResult(String id, String link) {
    final index = _requests.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final pid = _requests[index].projectId;
    _requests[index] = _requests[index].copyWith(
      resultLink: link.trim(),
      status: DesignRequestStatus.done,
    );
    notifyListeners();
    _syncUpdateDesign(pid, id, {
      'status': 'done',
      'result_url': link.trim(),
    });
  }

  Future<void> _syncUpdateDesign(
    String projectId,
    String requestId,
    Map<String, dynamic> body,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.patch(
        '/projects/$projectId/pubdok/requests/$requestId',
        accessToken: token,
        body: body,
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Live Shot-List
  // ---------------------------------------------------------------------

  void toggleShot(String id) {
    final index = _shots.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final shot = _shots[index];
    final nextVal = !shot.isCaptured;
    _shots[index] = shot.copyWith(
      isCaptured: nextVal,
      capturedBy: shot.isCaptured ? null : auth.currentUser?.name,
    );
    notifyListeners();
    _syncToggleShot(shot.projectId, id, nextVal);
  }

  Future<void> _syncToggleShot(String projectId, String itemId, bool val) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.patch(
        '/projects/$projectId/pubdok/shot-list/$itemId',
        accessToken: token,
        body: {'is_captured': val},
      );
    } catch (_) {}
  }

  void addShot({required String sessionTitle, required String moment}) {
    final project = auth.activeProject;
    if (project == null) return;
    _shots.add(
      ShotListItem(
        id: 'shot-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        sessionTitle: sessionTitle.trim(),
        moment: moment.trim(),
      ),
    );
    notifyListeners();
    _syncAddShot(project.id, moment.trim());
  }

  Future<void> _syncAddShot(String projectId, String moment) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/pubdok/shot-list',
        accessToken: token,
        body: {'moment_title': moment, 'shot_type': 'photo'},
      );
      await loadProject(projectId);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Kalender publikasi
  // ---------------------------------------------------------------------

  void addScheduleItem({
    required PublicationPhase phase,
    required PublicationPlatform platform,
    required String title,
    required DateTime scheduledAt,
  }) {
    final project = auth.activeProject;
    if (project == null) return;
    _schedule.add(
      PublicationScheduleItem(
        id: 'pub-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        phase: phase,
        platform: platform,
        title: title.trim(),
        scheduledAt: scheduledAt,
      ),
    );
    notifyListeners();
    _syncAddPub(project.id, title.trim(), platform.name, scheduledAt);
  }

  Future<void> _syncAddPub(
    String projectId,
    String title,
    String platform,
    DateTime scheduledAt,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/pubdok/publications',
        accessToken: token,
        body: {
          'title': title,
          'platform': platform,
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
          'status': 'planned',
        },
      );
      await loadProject(projectId);
    } catch (_) {}
  }

  void setPublishedLink(String id, String link) {
    final index = _schedule.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final pid = _schedule[index].projectId;
    _schedule[index] = _schedule[index].copyWith(link: link.trim());
    auth.recordAudit(
      projectId: pid,
      action: 'Mencatat tautan publikasi "${_schedule[index].title}"',
    );
    notifyListeners();
    _syncPubLink(pid, id, link.trim());
  }

  Future<void> _syncPubLink(String projectId, String pubId, String link) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.patch(
        '/projects/$projectId/pubdok/publications/$pubId',
        accessToken: token,
        body: {'post_url': link, 'status': 'published'},
      );
    } catch (_) {}
  }

  // ---------------------------------------------------------------------
  // Caption & rilis pers (human-in-the-loop)
  // ---------------------------------------------------------------------

  void addCaptionDraft({
    required String purpose,
    required String text,
    required bool generatedByAi,
  }) {
    final project = auth.activeProject;
    if (project == null) return;
    _captions.add(
      CaptionDraft(
        id: 'cap-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        purpose: purpose,
        text: text,
        generatedByAi: generatedByAi,
        createdAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  void updateCaption(String id, String text) {
    final index = _captions.indexWhere((c) => c.id == id);
    if (index == -1) return;
    _captions[index] = _captions[index].copyWith(text: text, approved: false);
    notifyListeners();
  }

  void approveCaption(String id) {
    final index = _captions.indexWhere((c) => c.id == id);
    if (index == -1) return;
    _captions[index] = _captions[index].copyWith(approved: true);
    auth.recordAudit(
      projectId: _captions[index].projectId,
      action: 'Menyetujui draf caption "${_captions[index].purpose}"',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Data simulasi
  // ---------------------------------------------------------------------

  void _seed() {
    const pid = AuthProjectController.mainProjectId;
    final now = DateTime.now();
    DateTime inDays(int d) => now.add(Duration(days: d));

    _requests.addAll([
      DesignRequest(
        id: 'design-001',
        projectId: pid,
        requesterName: 'Dimas Pratama',
        requesterDivision: 'Acara & Stage',
        type: DesignAssetType.poster,
        title: 'Poster utama Seminar Nasional',
        brief: 'Ukuran 4:5 untuk Instagram, cantumkan dua narasumber.',
        deadline: inDays(2),
        status: DesignRequestStatus.waitingRevision,
      ),
      DesignRequest(
        id: 'design-002',
        projectId: pid,
        requesterName: 'Nabila Putri',
        requesterDivision: 'Sekretaris & Administrasi',
        type: DesignAssetType.sertifikat,
        title: 'Template e-sertifikat peserta',
        brief: 'Landscape A4, ruang nama peserta dan nomor sertifikat.',
        deadline: inDays(9),
      ),
      DesignRequest(
        id: 'design-003',
        projectId: pid,
        requesterName: 'Muhamad Argo Iman',
        requesterDivision: 'Inti & Operasional Lapangan',
        type: DesignAssetType.twibbon,
        title: 'Twibbon panitia',
        brief: 'Frame 1:1 bertema pixel, logo AIEM menyusul.',
        deadline: inDays(-1),
        status: DesignRequestStatus.done,
        resultLink: 'drive.google.com/twibbon-semnas',
      ),
      DesignRequest(
        id: 'design-004',
        projectId: pid,
        requesterName: 'Hafiz Fayadh Ahmad',
        requesterDivision: 'Logistik, Pubdok & Keamanan',
        type: DesignAssetType.backdrop,
        title: 'Backdrop panggung 4x3 m',
        brief: 'Resolusi cetak 150 dpi, warna sesuai identitas acara.',
        deadline: inDays(6),
        status: DesignRequestStatus.inProgress,
      ),
    ]);

    _shots.addAll(const [
      ShotListItem(
          id: 'shot-001',
          projectId: pid,
          sessionTitle: 'Registrasi Peserta',
          moment: 'Antrean registrasi & meja panitia'),
      ShotListItem(
          id: 'shot-002',
          projectId: pid,
          sessionTitle: 'Pembukaan',
          moment: 'Sambutan Ketua Pelaksana (wide & close-up)'),
      ShotListItem(
          id: 'shot-003',
          projectId: pid,
          sessionTitle: 'Pembukaan',
          moment: 'Foto bersama jajaran fakultas'),
      ShotListItem(
          id: 'shot-004',
          projectId: pid,
          sessionTitle: 'Materi Utama',
          moment: 'Narasumber presentasi dari sudut audiens'),
      ShotListItem(
          id: 'shot-005',
          projectId: pid,
          sessionTitle: 'Materi Utama',
          moment: 'Sesi tanya jawab peserta'),
      ShotListItem(
          id: 'shot-006',
          projectId: pid,
          sessionTitle: 'Penutupan',
          moment: 'Penyerahan plakat & foto bersama'),
    ]);

    _schedule.addAll([
      PublicationScheduleItem(
        id: 'pub-001',
        projectId: pid,
        phase: PublicationPhase.teaser,
        platform: PublicationPlatform.instagram,
        title: 'Teaser "Coming Soon"',
        scheduledAt: inDays(-3),
        link: 'instagram.com/p/semnas-teaser',
      ),
      PublicationScheduleItem(
        id: 'pub-002',
        projectId: pid,
        phase: PublicationPhase.openRegistration,
        platform: PublicationPlatform.instagram,
        title: 'Open registration + poster utama',
        scheduledAt: inDays(1),
      ),
      PublicationScheduleItem(
        id: 'pub-003',
        projectId: pid,
        phase: PublicationPhase.reminderH1,
        platform: PublicationPlatform.tiktok,
        title: 'Video pengingat H-1',
        scheduledAt: inDays(13),
      ),
      PublicationScheduleItem(
        id: 'pub-004',
        projectId: pid,
        phase: PublicationPhase.liveReport,
        platform: PublicationPlatform.instagram,
        title: 'Live report story hari-H',
        scheduledAt: inDays(14),
      ),
      PublicationScheduleItem(
        id: 'pub-005',
        projectId: pid,
        phase: PublicationPhase.postEvent,
        platform: PublicationPlatform.drive,
        title: 'Folder dokumentasi mentah',
        scheduledAt: inDays(15),
      ),
    ]);

    _captions.add(
      CaptionDraft(
        id: 'cap-001',
        projectId: pid,
        purpose: 'Teaser',
        text:
            'Sesuatu yang besar sedang disiapkan. Seminar Nasional Ilmu Komputer 2026 segera hadir — tandai kalendermu!',
        generatedByAi: true,
        approved: true,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
    );
  }
}
