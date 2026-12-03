import 'package:flutter/material.dart';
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

  group('AIEM Week 1 End-to-End UI Flow', () {
    testWidgets(
      'Navigates 5 main tabs and updates division progress on task completion',
      (WidgetTester tester) async {
        await tester.pumpWidget(const AIEMApp());

        await tester.tap(find.text('Masuk dengan Google'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Seminar Nasional Ilmu Komputer 2026'));
        await tester.pumpAndSettle();

        // Tab 1: Beranda
        expect(find.text('Progress Seluruh Divisi'), findsOneWidget);

        // Pindah ke Tab 2: Divisi Saya
        await tester.tap(find.text('Divisi Saya'));
        await tester.pumpAndSettle();

        expect(find.text('Checklist Tugas Divisi'), findsOneWidget);

        // Centang tugas yang belum selesai
        final uncheckedBox = find.byWidgetPredicate(
          (widget) => widget is Checkbox && widget.value == false,
        );
        expect(uncheckedBox, findsOneWidget);
        await tester.tap(uncheckedBox);
        await tester.pumpAndSettle();

        // Kembali ke Tab 1: Beranda dan pastikan progress Inti menjadi 100%
        await tester.tap(find.text('Beranda'));
        await tester.pumpAndSettle();
        expect(find.text('100%'), findsWidgets);

        // Pindah ke Tab 3: Rundown
        await tester.tap(find.text('Rundown'));
        await tester.pumpAndSettle();
        expect(find.text('Total Event Delta (F1 Timing)'), findsOneWidget);

        // Pindah ke Tab 4: Komunikasi
        await tester.tap(find.text('Komunikasi'));
        await tester.pumpAndSettle();
        expect(
          find.text('Ruang Komunikasi (5 Kanal Resmi AIEM)'),
          findsOneWidget,
        );

        // Pindah ke Tab 5: AI & Dokumen
        await tester.tap(find.text('AI & Dokumen'));
        await tester.pumpAndSettle();
        expect(find.text('Asisten AI Kontekstual'), findsOneWidget);
        expect(find.text('Brankas Dokumen Proyek'), findsOneWidget);
      },
    );
  });
}