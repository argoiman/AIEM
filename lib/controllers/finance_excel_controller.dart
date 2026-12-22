import 'package:flutter/foundation.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/finance_model.dart';
import 'package:aiem/models/user_project_model.dart';

/// Controller modul Bendahara: RAB, reimbursement, buku kas,
/// serta impor/ekspor spreadsheet (README Bagian 14).
///
/// Integrasi berikutnya: tabel `budget_items`, `reimbursements`,
/// `finance_transactions` di Supabase + Storage untuk foto nota,
/// dan paket `excel` untuk file .xlsx.
class FinanceController extends ChangeNotifier {
  final AuthProjectController auth;

  final List<BudgetItem> _items = [];
  final List<ReimbursementRequest> _reimbursements = [];
  final List<CashTransaction> _transactions = [];
  final Map<String, int> _ceilings = {};
  final Map<String, String> _primaryBudgetIds = {};

  FinanceController(this.auth, {bool enableLocalSeed = false}) {
    if (enableLocalSeed) {
      _seed();
    }
  }

  /// Muat RAB, transaksi kas, dan reimbursement dari FastAPI backend.
  Future<void> loadProject(String projectId) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    final token = await auth.getAccessToken();
    if (token == null || token.isEmpty) return;

    int parseAmount(dynamic raw) {
      if (raw is num) return raw.round();
      final d = double.tryParse(raw?.toString() ?? '0') ?? 0;
      return d.round();
    }

    try {
      final budgetsResp = await auth.apiClient!.get(
        '/projects/$projectId/budgets',
        accessToken: token,
      );
      if (budgetsResp is List) {
        _items.removeWhere((i) => i.projectId == projectId);
        for (final b in budgetsResp) {
          if (b is! Map<String, dynamic>) continue;
          final bid = b['id']?.toString();
          if (bid != null && bid.isNotEmpty) {
            _primaryBudgetIds[projectId] = bid;
          }
          _ceilings[projectId] = parseAmount(b['budget_cap']);
          final bItems = b['items'];
          if (bItems is List) {
            for (final raw in bItems) {
              if (raw is! Map<String, dynamic>) continue;
              final st = raw['status']?.toString();
              final itemStatus = st == 'approved'
                  ? BudgetItemStatus.approved
                  : (st == 'consolidated'
                      ? BudgetItemStatus.consolidated
                      : BudgetItemStatus.proposed);
              final divId = raw['division_id']?.toString() ?? '';
              final divName = auth.divisionById(divId)?.name ?? 'Umum';
              _items.add(
                BudgetItem(
                  id: raw['id'].toString(),
                  projectId: projectId,
                  divisionId: divId,
                  divisionName: divName,
                  title: raw['name']?.toString() ?? 'Pos RAB',
                  category: raw['category']?.toString() ?? 'Umum',
                  quantity: (raw['quantity'] as num?)?.toInt() ?? 1,
                  unitPrice: parseAmount(raw['unit_price']),
                  status: itemStatus,
                  source: BudgetSource.treasurer,
                  proposedBy: 'Bendahara',
                ),
              );
            }
          }
        }
      }
    } catch (_) {}

    try {
      final txResp = await auth.apiClient!.get(
        '/projects/$projectId/transactions',
        accessToken: token,
      );
      if (txResp is Map<String, dynamic> && txResp['transactions'] is List) {
        _transactions.removeWhere((t) => t.projectId == projectId);
        for (final raw in (txResp['transactions'] as List)) {
          if (raw is! Map<String, dynamic>) continue;
          _transactions.add(
            CashTransaction(
              id: raw['id'].toString(),
              projectId: projectId,
              title: raw['description']?.toString() ?? 'Transaksi',
              amount: parseAmount(raw['amount']),
              type: raw['tx_type']?.toString() == 'income'
                  ? CashFlowType.income
                  : CashFlowType.expense,
              date: DateTime.tryParse(raw['occurred_at']?.toString() ?? '')
                      ?.toLocal() ??
                  DateTime.now(),
              reference: 'Kas',
            ),
          );
        }
      }
    } catch (_) {}

    try {
      final reimbResp = await auth.apiClient!.get(
        '/projects/$projectId/reimbursements',
        accessToken: token,
      );
      if (reimbResp is List) {
        _reimbursements.removeWhere((r) => r.projectId == projectId);
        for (final raw in reimbResp) {
          if (raw is! Map<String, dynamic>) continue;
          final st = raw['status']?.toString();
          final rStatus = switch (st) {
            'pending_coordinator' => ReimbursementStatus.waitingCoordinator,
            'pending_treasurer' => ReimbursementStatus.waitingTreasurer,
            'verified' => ReimbursementStatus.verified,
            'paid' => ReimbursementStatus.paid,
            'rejected' => ReimbursementStatus.rejected,
            _ => ReimbursementStatus.waitingTreasurer,
          };
          final divId = raw['requester_division_id']?.toString() ?? '';
          final divName = auth.divisionById(divId)?.name ?? 'Divisi';
          _reimbursements.add(
            ReimbursementRequest(
              id: raw['id'].toString(),
              projectId: projectId,
              divisionId: divId,
              divisionName: divName,
              submittedByName: 'Panitia',
              title: raw['title']?.toString() ?? 'Reimbursement',
              purpose: raw['title']?.toString() ?? '',
              amount: parseAmount(raw['amount']),
              expenseDate:
                  DateTime.tryParse(raw['expense_date']?.toString() ?? '')
                          ?.toLocal() ??
                      DateTime.now(),
              budgetItemId: raw['budget_item_id']?.toString(),
              hasReceipt: true,
              status: rStatus,
              rejectionReason: raw['rejection_reason']?.toString(),
              createdAt:
                  DateTime.tryParse(raw['created_at']?.toString() ?? '')
                          ?.toLocal() ??
                      DateTime.now(),
            ),
          );
        }
      }
    } catch (_) {}

    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Query
  // ---------------------------------------------------------------------

  int ceilingFor(String projectId) => _ceilings[projectId] ?? 0;

  List<BudgetItem> budgetItems(String projectId) =>
      _items.where((i) => i.projectId == projectId).toList(growable: false);

  List<CashTransaction> transactions(String projectId) {
    final list =
        _transactions.where((t) => t.projectId == projectId).toList();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  FinanceSummary summary(String projectId) => FinanceCalculator.summarize(
        items: budgetItems(projectId),
        transactions: transactions(projectId),
        budgetCeiling: ceilingFor(projectId),
      );

  int claimedAgainst(String budgetItemId) {
    int total = 0;
    for (final r in _reimbursements) {
      if (r.budgetItemId == budgetItemId &&
          r.status != ReimbursementStatus.rejected) {
        total += r.amount;
      }
    }
    return total;
  }

  /// Daftar reimbursement sesuai hak akses: Ketua & Bendahara melihat
  /// semua, Koordinator melihat divisinya, Anggota melihat miliknya.
  List<ReimbursementRequest> visibleReimbursements(String projectId) {
    final role = auth.effectiveRole;
    final divisionId = auth.effectiveDivisionId;
    final userName = auth.currentUser?.name;
    final list = _reimbursements.where((r) {
      if (r.projectId != projectId) return false;
      if (role == ProjectRole.ketuaPelaksana || auth.viewerIsTreasury) {
        return true;
      }
      if (role == ProjectRole.koordinatorDivisi) {
        return r.divisionId == divisionId;
      }
      return r.submittedByName == userName;
    }).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Antrean yang membutuhkan tindakan pengguna saat ini.
  List<ReimbursementRequest> actionQueue(String projectId) {
    final role = auth.effectiveRole;
    return visibleReimbursements(projectId).where((r) {
      if (r.status == ReimbursementStatus.waitingCoordinator) {
        return role.canReviewMemberSubmissions &&
            (role == ProjectRole.ketuaPelaksana ||
                r.divisionId == auth.effectiveDivisionId);
      }
      if (r.status == ReimbursementStatus.waitingTreasurer ||
          r.status == ReimbursementStatus.verified) {
        return auth.viewerIsTreasury;
      }
      return false;
    }).toList(growable: false);
  }

  bool get canManageRab => auth.viewerIsTreasury;

  bool get canApproveFinalRab => auth.effectiveRole.canApproveFinalRab;

  // ---------------------------------------------------------------------
  // RAB
  // ---------------------------------------------------------------------

  void proposeBudgetItem({
    required String title,
    required String category,
    required int quantity,
    required int unitPrice,
    String note = '',
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    final division = auth.effectiveDivision;
    if (project == null || user == null) return;

    final fromTreasury = auth.viewerIsTreasury;
    _items.insert(
      0,
      BudgetItem(
        id: 'rab-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        divisionId: division?.id ?? '',
        divisionName: division?.name ?? 'Umum',
        title: title.trim(),
        category: category.trim().isEmpty ? 'Lainnya' : category.trim(),
        quantity: quantity < 1 ? 1 : quantity,
        unitPrice: unitPrice,
        note: note.trim(),
        status: fromTreasury
            ? BudgetItemStatus.consolidated
            : BudgetItemStatus.proposed,
        source: fromTreasury ? BudgetSource.treasurer : BudgetSource.division,
        proposedBy: user.name,
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action: 'Mengajukan pos RAB "${title.trim()}"',
    );
    notifyListeners();
    _syncAddBudgetItem(
      project.id,
      name: title.trim(),
      category: category.trim().isEmpty ? 'Lainnya' : category.trim(),
      quantity: quantity < 1 ? 1 : quantity,
      unitPrice: unitPrice,
      divisionId: division?.id,
    );
  }

  Future<void> _syncAddBudgetItem(
    String projectId, {
    required String name,
    required String category,
    required int quantity,
    required int unitPrice,
    String? divisionId,
  }) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    final budgetId = _primaryBudgetIds[projectId];
    if (budgetId == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/budgets/$budgetId/items',
        accessToken: token,
        body: {
          'name': name,
          'category': category,
          'quantity': quantity,
          'unit_price': '$unitPrice.00',
          if (divisionId != null && divisionId.isNotEmpty)
            'division_id': divisionId,
        },
      );
      await loadProject(projectId);
    } catch (_) {}
  }

  void setBudgetStatus(String itemId, BudgetItemStatus status) {
    final index = _items.indexWhere((i) => i.id == itemId);
    if (index == -1) return;
    final item = _items[index];
    _items[index] = item.copyWith(status: status);
    auth.recordAudit(
      projectId: item.projectId,
      action: 'Mengubah status pos RAB "${item.title}" menjadi ${status.label}',
    );
    notifyListeners();
  }

  /// Ketua menyetujui seluruh pos yang sudah dikonsolidasi Bendahara.
  int approveConsolidated(String projectId) {
    int count = 0;
    for (int i = 0; i < _items.length; i++) {
      final item = _items[i];
      if (item.projectId == projectId &&
          item.status == BudgetItemStatus.consolidated) {
        _items[i] = item.copyWith(status: BudgetItemStatus.approved);
        count++;
      }
    }
    if (count > 0) {
      auth.recordAudit(
        projectId: projectId,
        action: 'Menyetujui RAB final ($count pos)',
      );
      notifyListeners();
    }
    return count;
  }

  // ---------------------------------------------------------------------
  // Reimbursement (README 14.4)
  // ---------------------------------------------------------------------

  ReimbursementStatus submitReimbursement({
    required String title,
    required String purpose,
    required int amount,
    required DateTime expenseDate,
    String? budgetItemId,
    bool hasReceipt = false,
  }) {
    final project = auth.activeProject;
    final user = auth.currentUser;
    final division = auth.effectiveDivision;
    if (project == null || user == null) {
      return ReimbursementStatus.rejected;
    }

    BudgetItem? budgetItem;
    for (final item in _items) {
      if (item.id == budgetItemId) budgetItem = item;
    }

    final needsCoordinator = FinanceCalculator.requiresCoordinatorApproval(
      amount: amount,
      budgetItem: budgetItem,
      alreadyClaimed: budgetItem == null ? 0 : claimedAgainst(budgetItem.id),
    );
    final status = needsCoordinator
        ? ReimbursementStatus.waitingCoordinator
        : ReimbursementStatus.waitingTreasurer;

    _reimbursements.insert(
      0,
      ReimbursementRequest(
        id: 'reimb-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        divisionId: division?.id ?? '',
        divisionName: division?.name ?? 'Umum',
        submittedByName: user.name,
        title: title.trim(),
        purpose: purpose.trim(),
        amount: amount,
        expenseDate: expenseDate,
        budgetItemId: budgetItem?.id,
        budgetItemTitle: budgetItem?.title,
        hasReceipt: hasReceipt,
        status: status,
        createdAt: DateTime.now(),
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action: 'Mengajukan reimbursement "${title.trim()}"',
    );
    notifyListeners();
    _syncSubmitReimbursement(
      project.id,
      title: title.trim(),
      amount: amount,
      expenseDate: expenseDate,
      budgetItemId: budgetItem?.id,
    );
    return status;
  }

  Future<void> _syncSubmitReimbursement(
    String projectId, {
    required String title,
    required int amount,
    required DateTime expenseDate,
    String? budgetItemId,
  }) async {
    if (!auth.isBackendConnected || auth.apiClient == null) return;
    try {
      final token = await auth.getAccessToken();
      if (token == null || token.isEmpty) return;
      await auth.apiClient!.post(
        '/projects/$projectId/reimbursements',
        accessToken: token,
        body: {
          'title': title,
          'amount': '$amount.00',
          'expense_date': expenseDate.toUtc().toIso8601String(),
          if (budgetItemId != null) 'budget_item_id': budgetItemId,
        },
      );
      await loadProject(projectId);
    } catch (_) {}
  }

  void coordinatorDecision(String id, {required bool approve, String? reason}) {
    final index = _reimbursements.indexWhere((r) => r.id == id);
    final pid = index != -1 ? _reimbursements[index].projectId : null;
    _updateReimbursement(
      id,
      approve ? ReimbursementStatus.waitingTreasurer : ReimbursementStatus.rejected,
      reason: reason,
      action: approve
          ? 'Koordinator menyetujui reimbursement'
          : 'Koordinator menolak reimbursement',
    );
    if (pid != null) {
      if (approve) {
        _postFinanceAction(pid, '/reimbursements/$id/review');
      } else {
        _postFinanceAction(pid, '/reimbursements/$id/reject', body: {
          'rejection_reason': (reason == null || reason.trim().isEmpty)
              ? 'Ditolak koordinator'
              : reason.trim(),
        });
      }
    }
  }

  Future<void> _postFinanceAction(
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

  /// Bendahara memverifikasi bukti lalu mencatat transaksi pengeluaran.
  void treasurerVerify(String id) {
    final index = _reimbursements.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final r = _reimbursements[index];
    _reimbursements[index] = r.copyWith(status: ReimbursementStatus.verified);
    _transactions.add(
      CashTransaction(
        id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
        projectId: r.projectId,
        title: 'Reimbursement: ${r.title}',
        amount: r.amount,
        type: CashFlowType.expense,
        date: DateTime.now(),
        reference: r.submittedByName,
      ),
    );
    auth.recordAudit(
      projectId: r.projectId,
      action: 'Bendahara memverifikasi reimbursement "${r.title}"',
    );
    notifyListeners();
    _postFinanceAction(r.projectId, '/reimbursements/$id/verify');
  }

  void markPaid(String id) {
    _updateReimbursement(id, ReimbursementStatus.paid,
        action: 'Bendahara menandai reimbursement dibayarkan');
  }

  void rejectReimbursement(String id, String reason) {
    _updateReimbursement(id, ReimbursementStatus.rejected,
        reason: reason, action: 'Menolak reimbursement');
  }

  void _updateReimbursement(
    String id,
    ReimbursementStatus status, {
    String? reason,
    required String action,
  }) {
    final index = _reimbursements.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final r = _reimbursements[index];
    _reimbursements[index] = r.copyWith(
      status: status,
      rejectionReason: status == ReimbursementStatus.rejected
          ? ((reason == null || reason.trim().isEmpty)
              ? 'Tidak sesuai ketentuan'
              : reason.trim())
          : null,
    );
    auth.recordAudit(projectId: r.projectId, action: '$action "${r.title}"');
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Buku kas
  // ---------------------------------------------------------------------

  void addTransaction({
    required String title,
    required int amount,
    required CashFlowType type,
    String reference = '',
  }) {
    final project = auth.activeProject;
    if (project == null) return;
    _transactions.add(
      CashTransaction(
        id: 'tx-${DateTime.now().microsecondsSinceEpoch}',
        projectId: project.id,
        title: title.trim(),
        amount: amount,
        type: type,
        date: DateTime.now(),
        reference: reference.trim(),
      ),
    );
    auth.recordAudit(
      projectId: project.id,
      action:
          'Mencatat ${type == CashFlowType.income ? "pemasukan" : "pengeluaran"} "${title.trim()}"',
    );
    notifyListeners();
    _postFinanceAction(project.id, '/transactions', body: {
      'tx_type': type == CashFlowType.income ? 'income' : 'expense',
      'amount': '$amount.00',
      'description': title.trim(),
    });
  }

  // ---------------------------------------------------------------------
  // Impor / ekspor spreadsheet (README 14.5)
  // ---------------------------------------------------------------------

  /// Ekspor RAB ke CSV. Angka dihitung ulang oleh Dart.
  String exportRabCsv(String projectId) {
    String esc(String v) => '"${v.replaceAll('"', '""')}"';
    final buffer = StringBuffer(
      'No,Divisi,Pos Anggaran,Kategori,Jumlah,Harga Satuan,Subtotal,Status\n',
    );
    final items = budgetItems(projectId);
    for (int i = 0; i < items.length; i++) {
      final it = items[i];
      buffer.writeln([
        '${i + 1}',
        esc(it.divisionName),
        esc(it.title),
        esc(it.category),
        '${it.quantity}',
        '${it.unitPrice}',
        '${it.total}',
        esc(it.status.label),
      ].join(','));
    }
    final s = summary(projectId);
    buffer.writeln(',,,,,TOTAL RAB,${s.totalRab},');
    return buffer.toString();
  }

  /// Parsing CSV sederhana untuk pratinjau impor. Tidak langsung disimpan.
  /// Format kolom: Pos Anggaran, Kategori, Jumlah, Harga Satuan.
  ImportPreview parseImportCsv(String raw) {
    final rows = <BudgetItem>[];
    final errors = <String>[];
    final project = auth.activeProject;
    final division = auth.effectiveDivision;
    final user = auth.currentUser;
    if (project == null || user == null) {
      return const ImportPreview(rows: [], errors: ['Proyek belum dipilih.']);
    }
    final lines = raw
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    for (int i = 0; i < lines.length; i++) {
      final cells = lines[i].split(RegExp(r'[,;\t]')).map((c) => c.trim()).toList();
      if (i == 0 && int.tryParse(cells.length > 2 ? cells[2] : '') == null) {
        continue; // baris header
      }
      if (cells.length < 4) {
        errors.add('Baris ${i + 1}: kolom kurang dari 4.');
        continue;
      }
      final qty = int.tryParse(cells[2]);
      final price = int.tryParse(cells[3].replaceAll(RegExp(r'[^0-9]'), ''));
      if (qty == null || price == null || cells[0].isEmpty) {
        errors.add('Baris ${i + 1}: jumlah/harga tidak valid.');
        continue;
      }
      rows.add(
        BudgetItem(
          id: 'rab-imp-${DateTime.now().microsecondsSinceEpoch}-$i',
          projectId: project.id,
          divisionId: division?.id ?? '',
          divisionName: division?.name ?? 'Umum',
          title: cells[0],
          category: cells[1].isEmpty ? 'Lainnya' : cells[1],
          quantity: qty,
          unitPrice: price,
          status: BudgetItemStatus.consolidated,
          source: BudgetSource.treasurer,
          proposedBy: user.name,
          note: 'Diimpor dari spreadsheet',
        ),
      );
    }
    return ImportPreview(rows: rows, errors: errors);
  }

  void commitImport(ImportPreview preview) {
    if (preview.rows.isEmpty) return;
    _items.insertAll(0, preview.rows);
    auth.recordAudit(
      projectId: preview.rows.first.projectId,
      action: 'Mengimpor ${preview.rows.length} pos RAB dari spreadsheet',
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Data simulasi
  // ---------------------------------------------------------------------

  void _seed() {
    const pid = AuthProjectController.mainProjectId;
    final now = DateTime.now();
    _ceilings[pid] = 25000000;
    _ceilings['proj-pkkmb-2026'] = 60000000;

    BudgetItem item(
      String id,
      String divId,
      String divName,
      String title,
      String category,
      int qty,
      int price,
      BudgetItemStatus status, {
      BudgetSource source = BudgetSource.division,
      String by = 'Tari Rahmawati',
    }) {
      return BudgetItem(
        id: id,
        projectId: pid,
        divisionId: divId,
        divisionName: divName,
        title: title,
        category: category,
        quantity: qty,
        unitPrice: price,
        status: status,
        source: source,
        proposedBy: by,
      );
    }

    const acara = ('div-semnas-acara', 'Acara & Stage');
    const logpub = ('div-semnas-logpub', 'Logistik, Pubdok & Keamanan');
    const sekre = ('div-semnas-sekre', 'Sekretaris & Administrasi');
    const inti = ('div-semnas-inti', 'Inti & Operasional Lapangan');

    _items.addAll([
      item('rab-001', acara.$1, acara.$2, 'Honorarium narasumber', 'Narasumber',
          2, 1500000, BudgetItemStatus.approved, by: 'Dimas Pratama'),
      item('rab-002', logpub.$1, logpub.$2, 'Sewa sound system aula', 'Peralatan',
          1, 2750000, BudgetItemStatus.consolidated,
          source: BudgetSource.logistics, by: 'Hafiz Fayadh Ahmad'),
      item('rab-003', acara.$1, acara.$2, 'Konsumsi peserta (snack box)',
          'Konsumsi', 150, 18000, BudgetItemStatus.consolidated,
          by: 'Dimas Pratama'),
      item('rab-004', logpub.$1, logpub.$2, 'Cetak backdrop & banner',
          'Publikasi', 1, 1200000, BudgetItemStatus.proposed,
          by: 'Salsa Nadia'),
      item('rab-005', logpub.$1, logpub.$2, 'Paket P3K dasar', 'Medis', 2, 175000,
          BudgetItemStatus.consolidated, source: BudgetSource.medical,
          by: 'Hafiz Fayadh Ahmad'),
      item('rab-006', sekre.$1, sekre.$2, 'Cetak sertifikat & ID card',
          'Administrasi', 170, 6500, BudgetItemStatus.proposed,
          by: 'Nabila Putri'),
      item('rab-007', inti.$1, inti.$2, 'Konsumsi panitia hari-H', 'Konsumsi',
          40, 25000, BudgetItemStatus.consolidated,
          source: BudgetSource.treasurer),
      item('rab-008', acara.$1, acara.$2, 'Plakat apresiasi narasumber',
          'Narasumber', 2, 150000, BudgetItemStatus.rejected,
          by: 'Dimas Pratama'),
    ]);

    _reimbursements.addAll([
      ReimbursementRequest(
        id: 'reimb-001',
        projectId: pid,
        divisionId: logpub.$1,
        divisionName: logpub.$2,
        submittedByName: 'Salsa Nadia',
        title: 'Baterai mikrofon cadangan',
        purpose: 'Persediaan baterai AA untuk 4 mic nirkabel.',
        amount: 85000,
        expenseDate: now.subtract(const Duration(days: 1)),
        budgetItemId: 'rab-002',
        budgetItemTitle: 'Sewa sound system aula',
        hasReceipt: true,
        status: ReimbursementStatus.waitingTreasurer,
        createdAt: now.subtract(const Duration(hours: 20)),
      ),
      ReimbursementRequest(
        id: 'reimb-002',
        projectId: pid,
        divisionId: logpub.$1,
        divisionName: logpub.$2,
        submittedByName: 'Salsa Nadia',
        title: 'Lakban & kabel ties',
        purpose: 'Merapikan kabel di area panggung.',
        amount: 64000,
        expenseDate: now.subtract(const Duration(days: 2)),
        hasReceipt: true,
        status: ReimbursementStatus.waitingCoordinator,
        createdAt: now.subtract(const Duration(hours: 30)),
      ),
      ReimbursementRequest(
        id: 'reimb-003',
        projectId: pid,
        divisionId: acara.$1,
        divisionName: acara.$2,
        submittedByName: 'Fikri Ramadhan',
        title: 'Transport survei lokasi',
        purpose: 'Survei aula bersama pihak fakultas.',
        amount: 50000,
        expenseDate: now.subtract(const Duration(days: 4)),
        hasReceipt: true,
        status: ReimbursementStatus.paid,
        createdAt: now.subtract(const Duration(days: 4)),
      ),
      ReimbursementRequest(
        id: 'reimb-004',
        projectId: pid,
        divisionId: sekre.$1,
        divisionName: sekre.$2,
        submittedByName: 'Nabila Putri',
        title: 'Materai 10.000',
        purpose: 'Surat perjanjian sewa sound system.',
        amount: 30000,
        expenseDate: now.subtract(const Duration(days: 3)),
        hasReceipt: false,
        status: ReimbursementStatus.rejected,
        rejectionReason: 'Foto nota belum dilampirkan.',
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ]);

    _transactions.addAll([
      CashTransaction(
        id: 'tx-001',
        projectId: pid,
        title: 'Dana kegiatan fakultas',
        amount: 15000000,
        type: CashFlowType.income,
        date: now.subtract(const Duration(days: 4)),
        reference: 'SK Dekan',
      ),
      CashTransaction(
        id: 'tx-002',
        projectId: pid,
        title: 'Sponsor tahap 1',
        amount: 5000000,
        type: CashFlowType.income,
        date: now.subtract(const Duration(days: 2)),
        reference: 'Kerja sama',
      ),
      CashTransaction(
        id: 'tx-003',
        projectId: pid,
        title: 'DP sewa sound system',
        amount: 1000000,
        type: CashFlowType.expense,
        date: now.subtract(const Duration(days: 1)),
        reference: 'Vendor',
      ),
      CashTransaction(
        id: 'tx-004',
        projectId: pid,
        title: 'Reimbursement: Transport survei lokasi',
        amount: 50000,
        type: CashFlowType.expense,
        date: now.subtract(const Duration(days: 3)),
        reference: 'Fikri Ramadhan',
      ),
    ]);
  }
}

class ImportPreview {
  final List<BudgetItem> rows;
  final List<String> errors;

  const ImportPreview({required this.rows, required this.errors});

  int get total => rows.fold(0, (sum, r) => sum + r.total);
}
