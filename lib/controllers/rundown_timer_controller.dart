import 'package:flutter/foundation.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/models/rundown_model.dart';

/// Controller Rundown & F1 Delta Timing (README Bagian 23).
///
/// Perhitungan selisih dan pergeseran dikerjakan Dart. Setiap perubahan
/// jadwal disimpan ke Schedule Change Log. Pada tahap integrasi,
/// perubahan dipancarkan ke semua perangkat lewat Supabase Realtime.
class RundownTimerController extends ChangeNotifier {
  final AuthProjectController auth;

  final List<RundownSession> _sessions = [];
  final List<ScheduleChangeLog> _logs = [];

  RundownTimerController(this.auth) {
    _seed();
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
    return true;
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
    }
    return count;
  }

  void setReadiness(String id, SessionReadiness readiness) {
    final index = _sessions.indexWhere((s) => s.id == id);
    if (index == -1) return;
    _sessions[index] = _sessions[index].copyWith(readiness: readiness);
    notifyListeners();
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
