
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/models/task_timer_model.dart';

TaskItem _task(String id, TaskStatus status) => TaskItem(
      id: id,
      projectId: 'p1',
      divisionId: 'd1',
      title: 'Tugas $id',
      assigneeName: 'Argo',
      status: status,
      updatedBy: 'Argo',
      updatedAt: DateTime(2026, 1, 1),
    );

void main() {
  group('Progress regression', () {
    test(
      'Semua tugas selesai tetap menampilkan progres tugas 100% '
      'meskipun progres gabungan 80%',
      () {
        final summary = DivisionProgressCalculator.calculate(
          divisionTasks: [
            _task('t1', TaskStatus.done),
            _task('t2', TaskStatus.done),
            _task('t3', TaskStatus.done),
          ],
          deliverablesCompleted: 1,
          deliverablesTotal: 2,
        );

        expect(summary.tasksCompleted, 3);
        expect(summary.tasksTotal, 3);

        expect(summary.deliverablesCompleted, 1);
        expect(summary.deliverablesTotal, 2);

        expect(
          summary.tasksCompleted / summary.tasksTotal * 100,
          100.0,
        );

        expect(summary.percentage, 80.0);
        expect(summary.formattedPercentage, '80%');
      },
    );
  });
}
