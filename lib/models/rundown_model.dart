// Model Rundown & F1 Delta Timing (README Bagian 17 dan 23).

enum SessionReadiness { ready, pending, issue }

extension SessionReadinessExtension on SessionReadiness {
  String get label {
    switch (this) {
      case SessionReadiness.ready:
        return 'Siap';
      case SessionReadiness.pending:
        return 'Menunggu';
      case SessionReadiness.issue:
        return 'Kendala';
    }
  }
}

enum SessionState { upcoming, live, finished }

class RundownSession {
  final String id;
  final String projectId;
  final String title;
  final String category;
  final DateTime plannedStart;
  final Duration plannedDuration;
  final String publicNote;
  final String crewNote;
  final String picDivision;
  final SessionReadiness readiness;
  final DateTime? actualStart;
  final DateTime? actualEnd;

  const RundownSession({
    required this.id,
    required this.projectId,
    required this.title,
    required this.category,
    required this.plannedStart,
    required this.plannedDuration,
    this.publicNote = '',
    this.crewNote = '',
    this.picDivision = '',
    this.readiness = SessionReadiness.pending,
    this.actualStart,
    this.actualEnd,
  });

  DateTime get plannedEnd => plannedStart.add(plannedDuration);

  SessionState get state {
    if (actualEnd != null) return SessionState.finished;
    if (actualStart != null) return SessionState.live;
    return SessionState.upcoming;
  }

  /// Sisa waktu sesi live. Negatif berarti overtime (timer hitung naik).
  Duration remaining(DateTime now) {
    final start = actualStart;
    if (start == null) return plannedDuration;
    return plannedDuration - now.difference(start);
  }

  /// Selisih aktual vs rencana. Negatif = lebih cepat, positif = terlambat.
  Duration? get delta {
    final start = actualStart;
    final end = actualEnd;
    if (start == null || end == null) return null;
    return end.difference(start) - plannedDuration;
  }

  RundownSession copyWith({
    DateTime? plannedStart,
    SessionReadiness? readiness,
    DateTime? actualStart,
    DateTime? actualEnd,
    bool clearActual = false,
  }) {
    return RundownSession(
      id: id,
      projectId: projectId,
      title: title,
      category: category,
      plannedStart: plannedStart ?? this.plannedStart,
      plannedDuration: plannedDuration,
      publicNote: publicNote,
      crewNote: crewNote,
      picDivision: picDivision,
      readiness: readiness ?? this.readiness,
      actualStart: clearActual ? null : (actualStart ?? this.actualStart),
      actualEnd: clearActual ? null : (actualEnd ?? this.actualEnd),
    );
  }
}

class ScheduleChangeLog {
  final String id;
  final String projectId;
  final String sessionTitle;
  final DateTime oldStart;
  final DateTime newStart;
  final String reason;
  final String changedBy;
  final DateTime changedAt;

  const ScheduleChangeLog({
    required this.id,
    required this.projectId,
    required this.sessionTitle,
    required this.oldStart,
    required this.newStart,
    required this.reason,
    required this.changedBy,
    required this.changedAt,
  });

  Duration get shift => newStart.difference(oldStart);
}

class RundownDeltaCalculator {
  RundownDeltaCalculator._();

  /// Total Event Delta = jumlah selisih sesi selesai + overtime sesi live.
  static Duration totalDelta(List<RundownSession> sessions, DateTime now) {
    Duration total = Duration.zero;
    for (final session in sessions) {
      final delta = session.delta;
      if (delta != null) {
        total += delta;
      } else if (session.state == SessionState.live) {
        final remaining = session.remaining(now);
        if (remaining.isNegative) total += remaining.abs();
      }
    }
    return total;
  }
}
