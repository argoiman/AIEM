import 'package:flutter/foundation.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/services/local_notification_service.dart';

/// Controller Rundown & F1 Delta Timing (README Bagian 23).
///
/// Perhitungan selisih dan pergeseran dikerjakan Dart. Setiap perubahan
/// jadwal disimpan ke Schedule Change Log. Pada tahap integrasi,
/// perubahan dipancarkan ke semua perangkat lewat Supabase Realtime.
class RundownTimerController extends ChangeNotifier {
  final AuthProjectController auth;

  final List<RundownSession> _sessions = [];
  final List<ScheduleChangeLog> _logs = [];

  RundownTimerController(this.auth, {bool enableLocalSeed = false}) {
    if (enableLocalSeed) {
      _seed();
    }
  }

  /// Muat rundown dan log perubahan jadwal dari FastAPI backend.
  Future<void> loadProject(String projectId) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) return;

    try {
      final resp = await auth.apiClient!.get(
        '/projects/$projectId/rundown?layer=core',
        accessToken: token,
      );
      if (resp is List) {
        _sessions.removeWhere((s) => s.projectId == projectId);
        for (final item in resp) {
          if (item is! Map<String, dynamic>) continue;
          final plannedStart = DateTime.tryParse(
                  item['planned_start_at']?.toString() ?? '') ??
              DateTime.now();
          final durSec = (item['planned_duration_sec'] as num?)?.toInt() ?? 1800;
          final readinessList = item['readiness'];
          SessionReadiness rStatus = SessionReadiness.pending;
          if (readinessList is List && readinessList.isNotEmpty) {
            final allReady = readinessList.every(
                (r) => r is Map<String, dynamic> && r['is_ready'] == true);
            rStatus = allReady ? SessionReadiness.ready : SessionReadiness.pending;
          }
          _sessions.add(
            RundownSession(
              id: item['id'].toString(),
              projectId: projectId,
              title: item['title']?.toString() ?? 'Sesi',
              category: item['category']?.toString() ?? 'Acara',
              plannedStart: plannedStart.toLocal(),
              plannedDuration: Duration(seconds: durSec),
              actualStart: DateTime.tryParse(
                      item['actual_start_at']?.toString() ?? '')
                  ?.toLocal(),
              actualEnd: DateTime.tryParse(
                      item['actual_end_at']?.toString() ?? '')
                  ?.toLocal(),
              publicNote: item['public_notes']?.toString() ?? '',
              crewNote: item['core_committee_notes']?.toString() ?? '',
              picDivision: 'Acara & Stage',
              readiness: rStatus,
            ),
          );
        }
      }

      final logsResp = await auth.apiClient!.get(
        '/projects/$projectId/rundown/change-logs',
        accessToken: token,
      );
      if (logsResp is List) {
        _logs.removeWhere((l) => l.projectId == projectId);
        for (final row in logsResp) {
          if (row is! Map<String, dynamic>) continue;
          _logs.add(
            ScheduleChangeLog(
              id: row['id']?.toString() ??
                  'log-${DateTime.now().microsecondsSinceEpoch}',
              projectId: projectId,
              sessionTitle: row['session_title']?.toString() ?? 'Sesi',
              oldStart: DateTime.tryParse(row['old_start_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now(),
              newStart: DateTime.tryParse(row['new_start_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now(),
              reason: row['reason']?.toString() ?? 'Penyesuaian jadwal',
              changedBy: row['changed_by_name']?.toString() ?? 'Koorlap',
              changedAt: DateTime.tryParse(row['created_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now(),
            ),
          );
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  bool get canControl => auth.effectiveRole.canControlLiveRundown;

  List<RundownSession> sessions(String projectId) {
    final list = _sessions.where((s) => s.projectId == projectId).toList();
    list.sort((a, b) => a.plannedStart.compareTo(b.plannedStart));
    return list;
  }

  List<ScheduleChangeLog> logs(String projectId) {
    final list = _logs.where((l) => l.projectId == projectId).toList();
    list.sort((a, b) => b.changedAt.compareTo(a.changedAt));
    return list;
  }

  RundownSession? liveSession(String projectId) {
    for (final s in sessions(projectId)) {
      if (s.state == SessionState.live) return s;
    }
    return null;
  }

  RundownSession? nextSession(String projectId) {
    for (final s in sessions(projectId)) {
      if (s.state == SessionState.upcoming) return s;
    }
    return null;
  }

  Duration totalDelta(String projectId, DateTime now) =>
      RundownDeltaCalculator.totalDelta(sessions(projectId), now);

  int readyCount(String projectId) => sessions(projectId)
      .where((s) => s.readiness == SessionReadiness.ready)
      .length;

  // ---------------------------------------------------------------------
  // Kendali live (Koorlap; Ketua override)
  // ---------------------------------------------------------------------

  bool startSession(String id) {
    if (!canControl) return false;
    final index = _sessions.indexWhere((s) => s.id == id);
    if (index == -1) return false;
    final session = _sessions[index];
    final live = liveSession(session.projectId);
    if (live != null && live.id != id) return false;
    _sessions[index] = session.copyWith(actualStart: DateTime.now());
    auth.recordAudit(
      projectId: session.projectId,
      action: 'Memulai sesi "${session.title}"',
    );
    notifyListeners();
    _postAction(session.projectId, '/rundown/sessions/$id/start');
    LocalNotificationService.instance.show(
      title: '⏱️ Sesi Dimulai (ON-AIR)',
      body: '${session.title} • durasi ${session.plannedDuration.inMinutes} menit',
    );
    return true;
  }

  Future<void> _postAction(
    String projectId,
    String suffix, {
    Map<String, dynamic>? body,
  }) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId$suffix',
        accessToken: token,
        body: body,
      );
    } catch (_) {}
  }

  Future<void> _putReadiness(
    String projectId,
    String sessionId,
    SessionReadiness readiness,
  ) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      final divId = auth.effectiveDivisionId;
      if (token == null || token.isEmpty || divId == null) return;
      await auth.apiClient!.put(
        '/projects/$projectId/rundown/sessions/$sessionId/readiness',
        accessToken: token,
        body: {
          'division_id': divId,
          'is_ready': readiness == SessionReadiness.ready,
          'notes': readiness.label,
        },
      );
    } catch (_) {}
  }

  /// Menyelesaikan sesi live dan mengembalikan selisihnya.
  Duration? finishSession(String id) {
    if (!canControl) return null;
    final index = _sessions.indexWhere((s) => s.id == id);
    if (index == -1) return null;
    final session = _sessions[index];
    if (session.state != SessionState.live) return null;
    final updated = session.copyWith(actualEnd: DateTime.now());
    _sessions[index] = updated;
    auth.recordAudit(
      projectId: session.projectId,
      action: 'Menyelesaikan sesi "${session.title}"',
    );
    notifyListeners();
    _postAction(session.projectId, '/rundown/sessions/$id/complete');
    return updated.delta;
  }

  /// Menggeser semua sesi setelah [afterSessionId] sebesar [shift].
  /// Nilai negatif = memajukan jadwal. Tidak pernah otomatis tanpa konfirmasi.
  int shiftFollowing({
    required String afterSessionId,
    required Duration shift,
    required String reason,
  }) {
    if (!canControl || shift == Duration.zero) return 0;
    final anchor = _sessions.firstWhere(
      (s) => s.id == afterSessionId,
      orElse: () => throw StateError('Sesi tidak ditemukan'),
    );
    final user = auth.currentUser?.name ?? '-';
    int count = 0;
    for (int i = 0; i < _sessions.length; i++) {
      final s = _sessions[i];
      if (s.projectId != anchor.projectId ||
          s.state != SessionState.upcoming ||
          !s.plannedStart.isAfter(anchor.plannedStart)) {
        continue;
      }
      final newStart = s.plannedStart.add(shift);
      _logs.add(
        ScheduleChangeLog(
          id: 'log-${DateTime.now().microsecondsSinceEpoch}-$i',
          projectId: s.projectId,
          sessionTitle: s.title,
          oldStart: s.plannedStart,
          newStart: newStart,
          reason: reason.trim().isEmpty ? 'Penyesuaian live' : reason.trim(),
          changedBy: user,
          changedAt: DateTime.now(),
        ),
      );
      _sessions[i] = s.copyWith(plannedStart: newStart);
      count++;
    }
    if (count > 0) {
      auth.recordAudit(
        projectId: anchor.projectId,
        action:
            'Menggeser $count sesi sebesar ${shift.inMinutes} menit ($reason)',
      );
      notifyListeners();
      _postAction(
        anchor.projectId,
        '/rundown/sessions/$afterSessionId/shift-schedule',
        body: {
          'delta_seconds': shift.inSeconds,
          'reason': reason.trim().isEmpty ? 'Penyesuaian live' : reason.trim(),
        },
      );
    }
    return count;
  }

  void setReadiness(String id, SessionReadiness readiness) {
    final index = _sessions.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final sess = _sessions[index];
    _sessions[index] = sess.copyWith(readiness: readiness);
    notifyListeners();
    _putReadiness(sess.projectId, id, readiness);
  }

  /// Menambahkan sesi rundown baru dalam Waktu Indonesia Barat (WIB / UTC+7)
  /// langsung ke backend MySQL.
  Future<bool> createSession({
    required String title,
    required String category,
    required DateTime plannedStartWib,
    required int durationMinutes,
    String publicNote = '',
    String crewNote = '',
  }) async {
    final project = auth.activeProject;
    if (project == null || title.trim().isEmpty) return false;
    final startUtc = DateTime.utc(
      plannedStartWib.year,
      plannedStartWib.month,
      plannedStartWib.day,
      plannedStartWib.hour,
      plannedStartWib.minute,
    ).subtract(const Duration(hours: 7));
    final durSec = (durationMinutes < 5 ? 5 : durationMinutes) * 60;
    final endUtc = startUtc.add(Duration(seconds: durSec));

    if (auth.isBackendConnected && auth.apiClient != null) {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return false;
      await auth.apiClient!.post(
        '/projects/${project.id}/rundown/sessions',
        accessToken: token,
        body: {
          'title': title.trim(),
          'category': category.toLowerCase(),
          'planned_start_at': startUtc.toIso8601String(),
          'planned_end_at': endUtc.toIso8601String(),
          if (publicNote.trim().isNotEmpty) 'public_notes': publicNote.trim(),
          if (crewNote.trim().isNotEmpty) 'core_committee_notes': crewNote.trim(),
        },
      );
      await loadProject(project.id);
      return true;
    }

    _sessions.add(
      RundownSession(
        id: 'ses-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        title: title.trim(),
        category: category,
        plannedStart: startUtc.toLocal(),
        plannedDuration: Duration(seconds: durSec),
        publicNote: publicNote.trim(),
        crewNote: crewNote.trim(),
        picDivision: auth.effectiveDivision?.name ?? 'Acara & Stage',
      ),
    );
    notifyListeners();
    return true;
  }

  /// Mengulang simulasi gladi: menghapus waktu aktual semua sesi.
  void resetRehearsal(String projectId) {
    if (!canControl) return;
    for (int i = 0; i < _sessions.length; i++) {
      if (_sessions[i].projectId == projectId) {
        _sessions[i] = _sessions[i].copyWith(clearActual: true);
      }
    }
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Data simulasi
  // ---------------------------------------------------------------------

  void _seed() {
    const pid = AuthProjectController.mainProjectId;
    final project = auth.allProjects.firstWhere((p) => p.id == pid);
    final day = project.eventDate;
    DateTime at(int h, int m) => DateTime(day.year, day.month, day.day, h, m);

    _sessions.addAll([
      RundownSession(
        id: 'ses-001',
        projectId: pid,
        title: 'Registrasi Peserta',
        category: 'Registrasi',
        plannedStart: at(7, 30),
        plannedDuration: const Duration(minutes: 30),
        publicNote: 'Pintu aula dibuka, peserta mengisi daftar hadir.',
        crewNote: 'PIC Acara & Keamanan • Meja registrasi siap 07.00.',
        picDivision: 'Acara & Stage',
        readiness: SessionReadiness.ready,
      ),
      RundownSession(
        id: 'ses-002',
        projectId: pid,
        title: 'Pembukaan & Sambutan',
        category: 'Seremonial',
        plannedStart: at(8, 0),
        plannedDuration: const Duration(minutes: 30),
        publicNote: 'Indonesia Raya, sambutan Ketua Pelaksana & Dekan.',
        crewNote: 'Ketua wajib di backstage 07.50 • Operator slide aktif.',
        picDivision: 'Inti & Operasional Lapangan',
        readiness: SessionReadiness.pending,
      ),
      RundownSession(
        id: 'ses-003',
        projectId: pid,
        title: 'Materi Utama: AI untuk Event',
        category: 'Materi',
        plannedStart: at(8, 30),
        plannedDuration: const Duration(minutes: 90),
        publicNote: 'Pemaparan narasumber pertama.',
        crewNote: 'Pubdok ambil shot-list • Medis standby di pos.',
        picDivision: 'Acara & Stage',
        readiness: SessionReadiness.ready,
      ),
      RundownSession(
        id: 'ses-004',
        projectId: pid,
        title: 'Ishoma',
        category: 'Istirahat',
        plannedStart: at(10, 0),
        plannedDuration: const Duration(minutes: 45),
        publicNote: 'Istirahat, salat, dan makan.',
        crewNote: 'Konsumsi dibagikan Logistik di pintu samping.',
        picDivision: 'Logistik, Pubdok & Keamanan',
        readiness: SessionReadiness.issue,
      ),
      RundownSession(
        id: 'ses-005',
        projectId: pid,
        title: 'Talkshow & Tanya Jawab',
        category: 'Materi',
        plannedStart: at(10, 45),
        plannedDuration: const Duration(minutes: 60),
        publicNote: 'Diskusi panel bersama dua narasumber.',
        crewNote: 'Dua mic nirkabel untuk penanya • Timer moderator.',
        picDivision: 'Acara & Stage',
        readiness: SessionReadiness.pending,
      ),
      RundownSession(
        id: 'ses-006',
        projectId: pid,
        title: 'Penutupan & Foto Bersama',
        category: 'Seremonial',
        plannedStart: at(11, 45),
        plannedDuration: const Duration(minutes: 20),
        publicNote: 'Penyerahan plakat dan foto bersama.',
        crewNote: 'Pubdok siapkan tripod di depan panggung.',
        picDivision: 'Inti & Operasional Lapangan',
        readiness: SessionReadiness.pending,
      ),
    ]);
  }
}
