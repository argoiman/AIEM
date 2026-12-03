enum TaskStatus {
  todo,
  inProgress,
  waiting,
  done,
}

extension TaskStatusExtension on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.todo:
        return 'Belum Dikerjakan';
      case TaskStatus.inProgress:
        return 'Sedang Dikerjakan';
      case TaskStatus.waiting:
        return 'Menunggu';
      case TaskStatus.done:
        return 'Selesai';
    }
  }
}

enum TaskSource {
  manual,
  meetingMinutes,
}

extension TaskSourceExtension on TaskSource {
  String get label {
    switch (this) {
      case TaskSource.manual:
        return 'Input Manual';
      case TaskSource.meetingMinutes:
        return 'Notulensi Rapat';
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
  final TaskSource source;
  final bool hasReminder;
  final bool reminderForWholeDivision;
  final String updatedBy;
  final DateTime updatedAt;

  const TaskItem({
    required this.id,
    required this.projectId,
    required this.divisionId,
    required this.title,
    this.description = '',
    required this.assigneeName,
    this.dueDate,
    this.status = TaskStatus.todo,
    this.source = TaskSource.manual,
    this.hasReminder = false,
    this.reminderForWholeDivision = false,
    required this.updatedBy,
    required this.updatedAt,
  });

  bool get isCompleted => status == TaskStatus.done;

  TaskItem copyWith({
    String? title,
    String? description,
    String? assigneeName,
    DateTime? dueDate,
    TaskStatus? status,
    bool? hasReminder,
    bool? reminderForWholeDivision,
    String? updatedBy,
    DateTime? updatedAt,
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
      source: source,
      hasReminder: hasReminder ?? this.hasReminder,
      reminderForWholeDivision:
          reminderForWholeDivision ?? this.reminderForWholeDivision,
      updatedBy: updatedBy ?? this.updatedBy,
      updatedAt: updatedAt ?? this.updatedAt,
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

    final int tasksTotal = divisionTasks.length;
    final int tasksCompleted =
        divisionTasks.where((task) => task.isCompleted).length;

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
}