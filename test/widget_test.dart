import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';

void main() {
  group('Deterministic Calculations & Domain Validation', () {
    test('DivisionProgressCalculator handles zero-division safely', () {
      final summary = DivisionProgressCalculator.calculate(
        divisionTasks: const [],
        deliverablesCompleted: 0,
        deliverablesTotal: 0,
      );

      expect(summary.hasItems, isFalse);
      expect(summary.percentage, 0.0);
      expect(summary.formattedPercentage, 'Belum ada item');
    });

    test('DivisionProgressCalculator computes exact percentage', () {
      final now = DateTime.now();
      final tasks = [
        TaskItem(
          id: 't1',
          projectId: 'p1',
          divisionId: 'd1',
          title: 'Tugas 1',
          assigneeName: 'Argo',
          status: TaskStatus.done,
          updatedBy: 'Argo',
          updatedAt: now,
        ),
        TaskItem(
          id: 't2',
          projectId: 'p1',
          divisionId: 'd1',
          title: 'Tugas 2',
          assigneeName: 'Argo',
          status: TaskStatus.todo,
          updatedBy: 'Argo',
          updatedAt: now,
        ),
      ];

      final summary = DivisionProgressCalculator.calculate(
        divisionTasks: tasks,
        deliverablesCompleted: 1,
        deliverablesTotal: 2,
      );

      expect(summary.hasItems, isTrue);
      expect(summary.percentage, 50.0);
      expect(summary.formattedPercentage, '50%');
    });

    test('InviteTokenModel rejects expired token', () {
      final now = DateTime.now();
      final expiredInvite = InviteTokenModel(
        token: 'AIEM-TEST-EXP',
        projectId: 'p1',
        projectName: 'Acara Uji',
        targetRole: ProjectRole.anggotaDivisi,
        divisionId: 'd1',
        divisionName: 'Acara',
        invitedByName: 'Ketua',
        expiresAt: now.subtract(const Duration(minutes: 1)),
      );

      final result = expiredInvite.validate(
        now: now,
        alreadyMemberWithSameOrHigherRole: false,
      );

      expect(result.isValid, isFalse);
      expect(result.errorMessage, isNotNull);
    });
  });

  group('AIEM Day 1 Flow Widget Tests', () {
    testWidgets('Login flows to Project Switcher and opens active project', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const AIEMApp());

      expect(find.text('All In Event Management'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);

      await tester.tap(find.text('Masuk dengan Google'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih Proyek Acara'), findsOneWidget);
      expect(find.text('Seminar Nasional Ilmu Komputer 2026'), findsOneWidget);

      await tester.tap(find.text('Seminar Nasional Ilmu Komputer 2026'));
      await tester.pumpAndSettle();

      expect(find.text('Mode Simulasi Peran'), findsOneWidget);
      expect(find.text('Daftar Divisi, Modul Aktif & Progress'), findsOneWidget);
    });
  });
}