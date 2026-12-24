import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/finance_model.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/modules/finance_page.dart';
import 'package:aiem/views/modules/letters_page.dart';
import 'package:aiem/views/modules/pubdok_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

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

/// Klien AI stub khusus untuk isolasi unit/widget test (tidak ada di kode produksi).
class _StubAiClient implements AiGatewayClient {
  const _StubAiClient();

  @override
  Future<AiGatewayResponse> send(AiGatewayRequest request) async {
    return const AiGatewayResponse(
      text: 'Ringkasan progres divisi dari stub pengujian.',
      sources: ['Info Proyek', 'Divisi'],
      providerUsed: 'test_stub',
    );
  }
}

/// Login sebagai akun pengujian ke-[index] lalu buka proyek Seminar Nasional.
AiemControllers _session(int index) {
  final c = AiemControllers.create(
    aiClient: const _StubAiClient(),
    enableLocalSeed: true,
  );
  c.auth.loginAs(AuthProjectController.demoAccounts[index].profile);
  c.auth.selectProject(AuthProjectController.mainProjectId);
  return c;
}

/// Ketuk opsi pada PixelSegmented. Jika opsinya > 3, segmented bisa
/// digulir horizontal sehingga tab berada di luar layar 360 dp; gulirkan
/// tab ke area terlihat dulu, baru diketuk.
Future<void> _tapSegment(WidgetTester tester, String label) async {
  final segment = find.descendant(
    of: find.byWidgetPredicate(
      (w) => w.runtimeType.toString().startsWith('PixelSegmented'),
    ),
    matching: find.textContaining(label),
  );
  expect(segment, findsOneWidget, reason: 'Tab "$label" tidak ditemukan');
  await tester.ensureVisible(segment);
  await tester.pumpAndSettle();
  await tester.tap(segment);
  await tester.pumpAndSettle();
}

void main() {
  // Ketukan yang meleset (widget di luar layar/tertutup) langsung membuat
  // test gagal, bukan sekadar warning, supaya test tidak lolos palsu.
  WidgetController.hitTestWarningShouldBeFatal = true;
  // =======================================================================
  // Perhitungan deterministik (Dart, bukan AI)
  // =======================================================================
  group('Perhitungan deterministik', () {
    test('Progress aman saat belum ada item', () {
      final summary = DivisionProgressCalculator.calculate(
        divisionTasks: const [],
        deliverablesCompleted: 0,
        deliverablesTotal: 0,
      );
      expect(summary.hasItems, isFalse);
      expect(summary.percentage, 0.0);
    });

    test('Progress menghitung persentase & mengabaikan tugas batal/diminta', () {
      final summary = DivisionProgressCalculator.calculate(
        divisionTasks: [
          _task('t1', TaskStatus.done),
          _task('t2', TaskStatus.todo),
          _task('t3', TaskStatus.cancelled),
          _task('t4', TaskStatus.requested),
        ],
        deliverablesCompleted: 1,
        deliverablesTotal: 2,
      );
      expect(summary.hasItems, isTrue);
      expect(summary.percentage, 50.0);
      expect(summary.formattedPercentage, '50%');
    });

    test('Reimbursement di luar RAB / melebihi sisa pagu butuh koordinator', () {
      const item = BudgetItem(
        id: 'rab-x',
        projectId: 'p1',
        divisionId: 'd1',
        divisionName: 'Acara',
        title: 'Konsumsi',
        category: 'Konsumsi',
        quantity: 10,
        unitPrice: 20000,
        proposedBy: 'Argo',
      );
      expect(
        FinanceCalculator.requiresCoordinatorApproval(
            amount: 50000, budgetItem: null, alreadyClaimed: 0),
        isTrue,
      );
      expect(
        FinanceCalculator.requiresCoordinatorApproval(
            amount: 150000, budgetItem: item, alreadyClaimed: 0),
        isFalse,
      );
      expect(
        FinanceCalculator.requiresCoordinatorApproval(
            amount: 150000, budgetItem: item, alreadyClaimed: 100000),
        isTrue,
      );
    });

    test('Total Event Delta menjumlahkan selisih sesi selesai', () {
      final start = DateTime(2026, 5, 1, 8);
      final sessions = [
        RundownSession(
          id: 's1',
          projectId: 'p1',
          title: 'Pembukaan',
          category: 'Seremonial',
          plannedStart: start,
          plannedDuration: const Duration(minutes: 30),
          actualStart: start,
          actualEnd: start.add(const Duration(minutes: 35)),
        ),
        RundownSession(
          id: 's2',
          projectId: 'p1',
          title: 'Materi',
          category: 'Materi',
          plannedStart: start.add(const Duration(minutes: 30)),
          plannedDuration: const Duration(minutes: 60),
          actualStart: start.add(const Duration(minutes: 35)),
          actualEnd: start.add(const Duration(minutes: 93)),
        ),
      ];
      final total = RundownDeltaCalculator.totalDelta(sessions, start);
      expect(total, const Duration(minutes: 3));
      expect(Fmt.delta(total), '+03:00');
      expect(Fmt.delta(const Duration(seconds: -65)), '-01:05');
    });

    test('Format rupiah', () {
      expect(Fmt.rupiah(1250000), 'Rp1.250.000');
      expect(Fmt.digitsToInt('Rp 1.250.000'), 1250000);
    });

    test('Undangan kedaluwarsa ditolak', () {
      final now = DateTime.now();
      final invite = InviteTokenModel(
        token: 'AIEM-TEST-EXP',
        projectId: 'p1',
        projectName: 'Acara Uji',
        targetRole: ProjectRole.anggotaDivisi,
        divisionId: 'd1',
        divisionName: 'Acara',
        invitedByName: 'Ketua',
        expiresAt: now.subtract(const Duration(minutes: 1)),
      );
      final result = invite.validate(
        now: now,
        alreadyMemberWithSameOrHigherRole: false,
      );
      expect(result.isValid, isFalse);
      expect(result.errorMessage, isNotNull);
    });
  });

  // =======================================================================
  // Akses berbasis peran (cermin RLS di UI)
  // =======================================================================
  group('Hak akses peran', () {
    test('Anggota tidak bisa membuka ruang BPH; Koordinator bisa', () {
      expect(ChatRoomType.bphCoordinators.canAccess(ProjectRole.anggotaDivisi), isFalse);
      expect(ChatRoomType.bphCoordinators.canAccess(ProjectRole.koordinatorDivisi), isTrue);
      expect(ChatRoomType.emergency.canAccess(ProjectRole.anggotaDivisi), isTrue);
    });

    test('Dokumen terbatas hanya untuk Ketua, Koorlap, dan Keamanan', () {
      final doc = VaultDocument(
        id: 'd',
        projectId: 'p1',
        title: 'Catatan pelanggaran',
        category: DocumentCategory.lainnya,
        access: DocumentAccess.restricted,
        divisionName: 'Keamanan',
        uploadedBy: 'X',
        uploadedAt: DateTime(2026),
        fileType: 'PDF',
        sizeKb: 10,
      );
      bool view(ProjectRole r, {bool security = false}) =>
          doc.canView(role: r, viewerDivisionId: null, viewerIsSecurity: security);
      expect(view(ProjectRole.ketuaPelaksana), isTrue);
      expect(view(ProjectRole.koorlap), isTrue);
      expect(view(ProjectRole.anggotaDivisi), isFalse);
      expect(view(ProjectRole.anggotaDivisi, security: true), isTrue);
    });

    test('Hanya Koorlap/Ketua yang mengendalikan Live Rundown', () {
      final member = _session(3);
      member.auth.setSimulatedPersona(
        role: ProjectRole.anggotaDivisi,
        divisionId: 'div-semnas-logpub',
      );
      expect(member.rundown.startSession('ses-001'), isFalse);

      final koorlap = _session(1); // Argo — Koorlap
      expect(koorlap.rundown.startSession('ses-001'), isTrue);
      // Hanya satu sesi live dalam satu waktu.
      expect(koorlap.rundown.startSession('ses-002'), isFalse);
      expect(koorlap.rundown.finishSession('ses-001'), isNotNull);
    });

    test('Mode simulasi tetap mencatat audit atas nama akun asli', () {
      final c = _session(0); // Argo — Ketua
      final realName = c.auth.currentUser!.name;
      c.auth.setSimulatedPersona(
        role: ProjectRole.anggotaDivisi,
        divisionId: 'div-semnas-acara',
      );
      expect(c.auth.effectiveRole, ProjectRole.anggotaDivisi);
      expect(c.comms.sendMessage(room: ChatRoomType.bphCoordinators, text: 'tes'), isFalse);
      expect(c.comms.sendMessage(room: ChatRoomType.emergency, text: 'Peserta pingsan di aula'), isTrue);

      final simulated = c.auth.auditLogs.where((l) => l.simulatedRole != null);
      expect(simulated, isNotEmpty);
      expect(simulated.every((l) => l.actorUserName == realName), isTrue);
      expect(c.comms.activeEmergency(AuthProjectController.mainProjectId), isNotNull);
    });
  });

  // =======================================================================
  // Alur controller
  // =======================================================================
  group('Alur kerja controller', () {
    test('Permintaan tugas antar-divisi: diminta → diterima dengan PIC', () {
      final c = _session(0);
      c.auth.requestTaskFromDivision(
        targetDivisionId: 'div-semnas-acara',
        title: 'Siapkan MC cadangan',
      );
      final pending = c.auth
          .incomingRequests('div-semnas-acara')
          .where((t) => t.title == 'Siapkan MC cadangan')
          .toList();
      expect(pending, hasLength(1));
      expect(pending.first.status, TaskStatus.requested);

      c.auth.respondToTaskRequest(pending.first.id, accept: true, picName: 'Dimas');
      final accepted = c.auth
          .tasksForDivision(AuthProjectController.mainProjectId, 'div-semnas-acara')
          .firstWhere((t) => t.id == pending.first.id);
      expect(accepted.isPendingRequest, isFalse);
      expect(accepted.assigneeName, 'Dimas');
    });

    test('Reimbursement di luar RAB masuk antrean koordinator', () {
      final c = _session(3); // Salsa
      final status = c.finance.submitReimbursement(
        title: 'Lakban tambahan',
        purpose: 'Pemasangan backdrop',
        amount: 35000,
        expenseDate: DateTime.now(),
        hasReceipt: true,
      );
      expect(status, ReimbursementStatus.waitingCoordinator);
    });

    test('Asisten AI menjawab dengan fallback lokal & sumber data', () async {
      final c = _session(0);
      await c.ai.ask('Divisi mana yang progresnya paling rendah?');
      final thread = c.ai.thread(AuthProjectController.mainProjectId);
      expect(thread, hasLength(2));
      expect(thread.last.fromUser, isFalse);
      expect(thread.last.text, isNotEmpty);
    });
  });

  // =======================================================================
  // UI end-to-end
  // =======================================================================
  group('UI AIEM', () {
    Future<void> openMainProject(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = AuthProjectController(enableLocalSeed: true);
      await tester.pumpWidget(
        AIEMApp(
          controller: auth,
          aiClient: const _StubAiClient(),
          enableLocalSeed: true,
        ),
      );
      await tester.pumpAndSettle();
      // Halaman sambutan (WelcomeView) -> login langsung sebagai Ketua Pelaksana
      expect(
        find.text('Kelola Setiap Event dengan Rapi, Cepat & Kolaboratif'),
        findsOneWidget,
      );
      auth.loginAs(AuthProjectController.demoAccounts[0].profile);
      await tester.pumpAndSettle();
      expect(find.text('Proyek Acara'), findsOneWidget);

      await tester.tap(find.text('Seminar Nasional Ilmu Komputer 2026'));
      await tester.pumpAndSettle();
    }

    testWidgets('Login → Project Switcher → 5 tab utama', (tester) async {
      await openMainProject(tester);

      // Tab 1: Beranda
      expect(find.textContaining('Beranda Proyek'), findsOneWidget);

      // Tab 2: Divisi Saya
      await tester.tap(find.text('Divisi Saya'));
      await tester.pumpAndSettle();
      expect(find.text('Divisi Anda'), findsWidgets);
      expect(find.textContaining('Tugas ('), findsOneWidget);

      // Tab 3: Rundown
      await tester.tap(find.text('Rundown'));
      await tester.pump();
      expect(find.text('Selisih waktu acara'), findsOneWidget);

      // Tab 4: Komunikasi
      await tester.tap(find.text('Komunikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Chat Hub'), findsOneWidget);
      expect(find.text(ChatRoomType.emergency.label), findsOneWidget);

      // Tab 5: AI & Dokumen
      await tester.tap(find.text('AI & Dokumen'));
      await tester.pumpAndSettle();
      expect(find.text('Asisten AIEM'), findsOneWidget);
      await tester.tap(find.text('Brankas Dokumen'));
      await tester.pumpAndSettle();
      expect(find.text('Brankas Dokumen'), findsWidgets);
    });

    testWidgets('UniversalActionModal menampilkan field sesuai jenis aksi', (tester) async {
      await openMainProject(tester);

      final quickAction = find.text(UniversalRequestType.reimbursement.label);
      // Beranda memakai ListView lazy: gulir sampai tombol pengajuan cepat dibangun.
      await tester.scrollUntilVisible(
        quickAction,
        300,
        scrollable: find
            .byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down)
            .first,
      );
      await tester.ensureVisible(quickAction);
      await tester.pumpAndSettle();
      await tester.tap(quickAction);
      await tester.pumpAndSettle();

      expect(find.text(UniversalRequestType.reimbursement.submitLabel), findsOneWidget);
      expect(find.text('Lampirkan foto nota *'), findsOneWidget);

      // Validasi: kirim tanpa isian → form menolak, sheet tetap terbuka.
      await tester.tap(find.text(UniversalRequestType.reimbursement.submitLabel));
      await tester.pumpAndSettle();
      expect(find.text(UniversalRequestType.reimbursement.submitLabel), findsOneWidget);
    });

    testWidgets('Semua tab & modul tanpa overflow di layar HP kecil untuk 4 peran',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2220); // 360 × 740 dp
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      for (final account in AuthProjectController.demoAccounts) {
        final auth = AuthProjectController(enableLocalSeed: true);
        await tester.pumpWidget(AIEMApp(
          key: UniqueKey(),
          controller: auth,
          aiClient: const _StubAiClient(),
          enableLocalSeed: true,
        ));
        auth.loginAs(account.profile);
        await tester.pumpAndSettle();
        auth.selectProject(AuthProjectController.mainProjectId);
        await tester.pumpAndSettle();

        for (final tab in ['Divisi Saya', 'Rundown', 'Komunikasi', 'AI & Dokumen', 'Beranda']) {
          await tester.tap(find.text(tab));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 300));
        }

        // Modul di Divisi Saya (Keuangan, Pubdok, dll. sesuai divisi).
        await tester.tap(find.text('Divisi Saya'));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining('Modul ('));
        await tester.pumpAndSettle();
        final tiles = find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.button == true &&
              (w.properties.label ?? '').isNotEmpty,
        );
        expect(tiles, findsWidgets);
        await _tapSegment(tester, 'Permintaan');
      }
    });

    testWidgets('Halaman Keuangan & Pubdok tampil tanpa error', (tester) async {
      tester.view.physicalSize = const Size(1080, 2220);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = AuthProjectController(enableLocalSeed: true);
      await tester.pumpWidget(AIEMApp(
        controller: auth,
        aiClient: const _StubAiClient(),
        enableLocalSeed: true,
      ));
      auth.loginAs(AuthProjectController.demoAccounts[0].profile); // Ketua
      auth.selectProject(AuthProjectController.mainProjectId);
      await tester.pumpAndSettle();

      final c = AiemScope.of(tester.element(find.text('Beranda')));
      final context = tester.element(find.text('Beranda'));

      pushAiemPage<void>(context, (_) => const FinancePage());
      await tester.pumpAndSettle();
      for (final tab in ['RAB', 'Reimburse', 'Buku Kas', 'Ringkasan']) {
        await _tapSegment(tester, tab);
      }
      expect(find.text('Keuangan & RAB'), findsOneWidget);
      Navigator.of(tester.element(find.text('Keuangan & RAB'))).pop();
      await tester.pumpAndSettle();

      pushAiemPage<void>(context, (_) => const PubdokPage());
      await tester.pumpAndSettle();
      for (final tab in ['Shot-list', 'Kalender', 'Caption AI', 'Antrean Desain']) {
        await _tapSegment(tester, tab);
      }
      expect(c.pubdok.canManage, isTrue);
      Navigator.of(tester.element(find.text('Publikasi & Dokumentasi').last)).pop();
      await tester.pumpAndSettle();

      pushAiemPage<void>(context, (_) => const LettersPage());
      await tester.pumpAndSettle();
      expect(find.text('Persuratan'), findsOneWidget);
    });

    testWidgets('Anggota melihat ruang BPH terkunci', (tester) async {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = AuthProjectController(enableLocalSeed: true);
      await tester.pumpWidget(AIEMApp(
        controller: auth,
        aiClient: const _StubAiClient(),
        enableLocalSeed: true,
      ));
      auth.loginAs(AuthProjectController.demoAccounts[3].profile);
      auth.selectProject(AuthProjectController.mainProjectId);
      auth.setSimulatedPersona(
        role: ProjectRole.anggotaDivisi,
        divisionId: 'div-semnas-logpub',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Komunikasi'));
      await tester.pumpAndSettle();
      expect(find.text('Terkunci untuk peran Anda'), findsNWidgets(2));
      expect(find.byIcon(Iconsax.lock_copy), findsNWidgets(2));
    });
  });
}