enum TaskStatus {
  /// Permintaan dari divisi lain yang belum diterima koordinator tujuan.
  requested,
  todo,
  inProgress,
  waiting,
  done,
  cancelled,
}

extension TaskStatusExtension on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.requested:
        return 'Diminta';
      case TaskStatus.todo:
        return 'Belum Dikerjakan';
      case TaskStatus.inProgress:
        return 'Sedang Dikerjakan';
      case TaskStatus.waiting:
        return 'Menunggu';
      case TaskStatus.done:
        return 'Selesai';
      case TaskStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  /// Status yang bisa dipilih langsung oleh PIC/koordinator.
  static const List<TaskStatus> workflow = [
    TaskStatus.todo,
    TaskStatus.inProgress,
    TaskStatus.waiting,
    TaskStatus.done,
  ];
}

enum TaskPriority { low, medium, high }

extension TaskPriorityExtension on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Rendah';
      case TaskPriority.medium:
        return 'Sedang';
      case TaskPriority.high:
        return 'Tinggi';
    }
  }
}

enum TaskSource {
  manual,
  meetingMinutes,
  template,
  divisionRequest,
}

extension TaskSourceExtension on TaskSource {
  String get label {
    switch (this) {
      case TaskSource.manual:
        return 'Input Manual';
      case TaskSource.meetingMinutes:
        return 'Catatan Rapat';
      case TaskSource.template:
        return 'Templat Event Lalu';
      case TaskSource.divisionRequest:
        return 'Permintaan Divisi';
    }
  }
}

class TaskItem {
  final String id;
  final String projectId;
  final String divisionId;
  final String title;
  final String description;
  final String assigneeName;
  final DateTime? dueDate;
  final TaskStatus status;
  final TaskPriority priority;
  final TaskSource source;
  final bool hasReminder;
  final bool reminderForWholeDivision;
  final String updatedBy;
  final DateTime updatedAt;

  /// Diisi bila tugas berasal dari permintaan divisi lain (README 11.1).
  final String? requestedByDivisionId;
  final String? requestedByDivisionName;
  final String? rejectionReason;

  const TaskItem({
    required this.id,
    required this.projectId,
    required this.divisionId,
    required this.title,
    this.description = '',
    required this.assigneeName,
    this.dueDate,
    this.status = TaskStatus.todo,
    this.priority = TaskPriority.medium,
    this.source = TaskSource.manual,
    this.hasReminder = false,
    this.reminderForWholeDivision = false,
    required this.updatedBy,
    required this.updatedAt,
    this.requestedByDivisionId,
    this.requestedByDivisionName,
    this.rejectionReason,
  });

  bool get isCompleted => status == TaskStatus.done;

  bool get isCancelled => status == TaskStatus.cancelled;

  bool get isPendingRequest => status == TaskStatus.requested;

  bool get isCrossDivision => requestedByDivisionId != null;

  /// Hanya tugas aktif yang dihitung dalam progres divisi.
  bool get countsTowardProgress => !isCancelled && !isPendingRequest;

  bool isOverdue(DateTime now) {
    final due = dueDate;
    if (due == null || isCompleted || isCancelled) return false;
    final today = DateTime(now.year, now.month, now.day);
    return DateTime(due.year, due.month, due.day).isBefore(today);
  }

  /// Mendekati deadline: ≤ 3 hari dan belum selesai (README 22.3).
  bool isDueSoon(DateTime now) {
    final due = dueDate;
    if (due == null || isCompleted || isCancelled || isOverdue(now)) {
      return false;
    }
    final today = DateTime(now.year, now.month, now.day);
    final days = DateTime(due.year, due.month, due.day).difference(today).inDays;
    return days <= 3;
  }

  TaskItem copyWith({
    String? title,
    String? description,
    String? assigneeName,
    DateTime? dueDate,
    TaskStatus? status,
    TaskPriority? priority,
    bool? hasReminder,
    bool? reminderForWholeDivision,
    String? updatedBy,
    DateTime? updatedAt,
    String? rejectionReason,
  }) {
    return TaskItem(
      id: id,
      projectId: projectId,
      divisionId: divisionId,
      title: title ?? this.title,
      description: description ?? this.description,
      assigneeName: assigneeName ?? this.assigneeName,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      source: source,
      hasReminder: hasReminder ?? this.hasReminder,
      reminderForWholeDivision:
          reminderForWholeDivision ?? this.reminderForWholeDivision,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
      requestedByDivisionId: requestedByDivisionId,
      requestedByDivisionName: requestedByDivisionName,
      rejectionReason: rejectionReason ?? this.rejectionReason,
    );
  }
}

class DivisionProgressSummary {
  final int tasksCompleted;
  final int tasksTotal;
  final int deliverablesCompleted;
  final int deliverablesTotal;
  final double percentage;
  final bool hasItems;

  const DivisionProgressSummary({
    required this.tasksCompleted,
    required this.tasksTotal,
    required this.deliverablesCompleted,
    required this.deliverablesTotal,
    required this.percentage,
    required this.hasItems,
  });

  int get tasksRemaining => tasksTotal - tasksCompleted;

  int get deliverablesRemaining => deliverablesTotal - deliverablesCompleted;

  String get formattedPercentage =>
      hasItems ? '${percentage.toStringAsFixed(0)}%' : 'Belum ada item';
}

class DivisionProgressCalculator {
  DivisionProgressCalculator._();

  /// Rumus deterministik README Bagian 22.1:
  /// Progress Divisi (%) = ((Checklist Tugas Selesai + Deliverable Kunci Terpenuhi)
  /// / (Total Checklist Tugas + Total Deliverable Kunci)) * 100%
  ///
  /// Tugas Dibatalkan dan permintaan yang belum diterima tidak dihitung.
  static DivisionProgressSummary calculate({
    required List<TaskItem> divisionTasks,
    required int deliverablesCompleted,
    required int deliverablesTotal,
  }) {
    final int safeDeliverablesTotal =
        deliverablesTotal < 0 ? 0 : deliverablesTotal;
    final int safeDeliverablesCompleted = deliverablesCompleted < 0
        ? 0
        : (deliverablesCompleted > safeDeliverablesTotal
            ? safeDeliverablesTotal
            : deliverablesCompleted);

    final counted =
        divisionTasks.where((task) => task.countsTowardProgress).toList();
    final int tasksTotal = counted.length;
    final int tasksCompleted = counted.where((task) => task.isCompleted).length;

    final int denominator = tasksTotal + safeDeliverablesTotal;
    if (denominator == 0) {
      return const DivisionProgressSummary(
        tasksCompleted: 0,
        tasksTotal: 0,
        deliverablesCompleted: 0,
        deliverablesTotal: 0,
        percentage: 0.0,
        hasItems: false,
      );
    }

    final int numerator = tasksCompleted + safeDeliverablesCompleted;
    final double rawPercentage = (numerator / denominator) * 100.0;
    final double clampedPercentage = rawPercentage.clamp(0.0, 100.0);

    return DivisionProgressSummary(
      tasksCompleted: tasksCompleted,
      tasksTotal: tasksTotal,
      deliverablesCompleted: safeDeliverablesCompleted,
      deliverablesTotal: safeDeliverablesTotal,
      percentage: clampedPercentage,
      hasItems: true,
    );
  }

  /// Progres keseluruhan event = rata-rata tertimbang item seluruh divisi.
  static double overall(Iterable<DivisionProgressSummary> summaries) {
    int numerator = 0;
    int denominator = 0;
    for (final s in summaries) {
      numerator += s.tasksCompleted + s.deliverablesCompleted;
      denominator += s.tasksTotal + s.deliverablesTotal;
    }
    if (denominator == 0) return 0;
    return (numerator / denominator * 100).clamp(0.0, 100.0);
  }
}
