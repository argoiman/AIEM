// Model modul Bendahara: RAB, reimbursement, dan buku kas (README Bagian 14).
// Semua angka final dihitung oleh kode Dart (FinanceCalculator), bukan AI.

enum BudgetItemStatus { proposed, consolidated, approved, rejected }

extension BudgetItemStatusExtension on BudgetItemStatus {
  String get label {
    switch (this) {
      case BudgetItemStatus.proposed:
        return 'Diajukan';
      case BudgetItemStatus.consolidated:
        return 'Dikonsolidasi';
      case BudgetItemStatus.approved:
        return 'Disetujui';
      case BudgetItemStatus.rejected:
        return 'Ditolak';
    }
  }
}

enum BudgetSource { division, logistics, medical, treasurer }

extension BudgetSourceExtension on BudgetSource {
  String get label {
    switch (this) {
      case BudgetSource.division:
        return 'Usulan Divisi';
      case BudgetSource.logistics:
        return 'Pengadaan Logistik';
      case BudgetSource.medical:
        return 'Kebutuhan P3K';
      case BudgetSource.treasurer:
        return 'Penyesuaian Bendahara';
    }
  }
}

class BudgetItem {
  final String id;
  final String projectId;
  final String divisionId;
  final String divisionName;
  final String title;
  final String category;
  final int quantity;
  final int unitPrice;
  final BudgetItemStatus status;
  final BudgetSource source;
  final String note;
  final String proposedBy;

  const BudgetItem({
    required this.id,
    required this.projectId,
    required this.divisionId,
    required this.divisionName,
    required this.title,
    required this.category,
    required this.quantity,
    required this.unitPrice,
    this.status = BudgetItemStatus.proposed,
    this.source = BudgetSource.division,
    this.note = '',
    required this.proposedBy,
  });

  int get total => quantity * unitPrice;

  bool get countsTowardRab => status != BudgetItemStatus.rejected;

  BudgetItem copyWith({BudgetItemStatus? status, String? note}) {
    return BudgetItem(
      id: id,
      projectId: projectId,
      divisionId: divisionId,
      divisionName: divisionName,
      title: title,
      category: category,
      quantity: quantity,
      unitPrice: unitPrice,
      status: status ?? this.status,
      source: source,
      note: note ?? this.note,
      proposedBy: proposedBy,
    );
  }
}

enum ReimbursementStatus {
  waitingCoordinator,
  waitingTreasurer,
  verified,
  paid,
  rejected,
}

extension ReimbursementStatusExtension on ReimbursementStatus {
  String get label {
    switch (this) {
      case ReimbursementStatus.waitingCoordinator:
        return 'Menunggu Koordinator';
      case ReimbursementStatus.waitingTreasurer:
        return 'Antrean Bendahara';
      case ReimbursementStatus.verified:
        return 'Terverifikasi';
      case ReimbursementStatus.paid:
        return 'Dibayarkan';
      case ReimbursementStatus.rejected:
        return 'Ditolak';
    }
  }

  bool get isOpen =>
      this == ReimbursementStatus.waitingCoordinator ||
      this == ReimbursementStatus.waitingTreasurer ||
      this == ReimbursementStatus.verified;
}

class ReimbursementRequest {
  final String id;
  final String projectId;
  final String divisionId;
  final String divisionName;
  final String submittedByName;
  final String title;
  final String purpose;
  final int amount;
  final DateTime expenseDate;
  final String? budgetItemId;
  final String? budgetItemTitle;
  final bool hasReceipt;
  final ReimbursementStatus status;
  final String? rejectionReason;
  final DateTime createdAt;

  const ReimbursementRequest({
    required this.id,
    required this.projectId,
    required this.divisionId,
    required this.divisionName,
    required this.submittedByName,
    required this.title,
    required this.purpose,
    required this.amount,
    required this.expenseDate,
    this.budgetItemId,
    this.budgetItemTitle,
    this.hasReceipt = false,
    required this.status,
    this.rejectionReason,
    required this.createdAt,
  });

  bool get isOutsideRab => budgetItemId == null;

  ReimbursementRequest copyWith({
    ReimbursementStatus? status,
    String? rejectionReason,
  }) {
    return ReimbursementRequest(
      id: id,
      projectId: projectId,
      divisionId: divisionId,
      divisionName: divisionName,
      submittedByName: submittedByName,
      title: title,
      purpose: purpose,
      amount: amount,
      expenseDate: expenseDate,
      budgetItemId: budgetItemId,
      budgetItemTitle: budgetItemTitle,
      hasReceipt: hasReceipt,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      createdAt: createdAt,
    );
  }
}

enum CashFlowType { income, expense }

class CashTransaction {
  final String id;
  final String projectId;
  final String title;
  final int amount;
  final CashFlowType type;
  final DateTime date;
  final String reference;

  const CashTransaction({
    required this.id,
    required this.projectId,
    required this.title,
    required this.amount,
    required this.type,
    required this.date,
    this.reference = '',
  });

  bool get isIncome => type == CashFlowType.income;
}

class DivisionBudgetLine {
  final String divisionName;
  final int total;
  final int itemCount;

  const DivisionBudgetLine({
    required this.divisionName,
    required this.total,
    required this.itemCount,
  });
}

class FinanceSummary {
  final int totalRab;
  final int approvedRab;
  final int budgetCeiling;
  final int totalIncome;
  final int totalExpense;
  final List<DivisionBudgetLine> perDivision;

  const FinanceSummary({
    required this.totalRab,
    required this.approvedRab,
    required this.budgetCeiling,
    required this.totalIncome,
    required this.totalExpense,
    required this.perDivision,
  });

  /// Positif = masih di bawah pagu, negatif = melampaui pagu.
  int get ceilingVariance => budgetCeiling - totalRab;

  int get balance => totalIncome - totalExpense;

  bool get isOverCeiling => ceilingVariance < 0;

  /// Realisasi anggaran = pengeluaran / RAB. Aman dari pembagian nol.
  double get realizationPercent {
    if (totalRab <= 0) return 0;
    return (totalExpense / totalRab * 100).clamp(0.0, 999.0);
  }
}

class FinanceCalculator {
  FinanceCalculator._();

  static FinanceSummary summarize({
    required List<BudgetItem> items,
    required List<CashTransaction> transactions,
    required int budgetCeiling,
  }) {
    int totalRab = 0;
    int approved = 0;
    final perDivision = <String, List<int>>{};

    for (final item in items) {
      if (!item.countsTowardRab) continue;
      totalRab += item.total;
      if (item.status == BudgetItemStatus.approved) approved += item.total;
      final entry = perDivision.putIfAbsent(item.divisionName, () => [0, 0]);
      entry[0] += item.total;
      entry[1] += 1;
    }

    int income = 0;
    int expense = 0;
    for (final tx in transactions) {
      if (tx.isIncome) {
        income += tx.amount;
      } else {
        expense += tx.amount;
      }
    }

    final lines = perDivision.entries
        .map(
          (e) => DivisionBudgetLine(
            divisionName: e.key,
            total: e.value[0],
            itemCount: e.value[1],
          ),
        )
        .toList()
      ..sort((a, b) => b.total.compareTo(a.total));

    return FinanceSummary(
      totalRab: totalRab,
      approvedRab: approved,
      budgetCeiling: budgetCeiling,
      totalIncome: income,
      totalExpense: expense,
      perDivision: lines,
    );
  }

  /// Aturan README 14.4: di luar RAB atau melebihi sisa pos anggaran
  /// wajib disetujui Koordinator Divisi lebih dulu.
  static bool requiresCoordinatorApproval({
    required int amount,
    BudgetItem? budgetItem,
    int alreadyClaimed = 0,
  }) {
    if (budgetItem == null) return true;
    if (budgetItem.status == BudgetItemStatus.rejected) return true;
    final remaining = budgetItem.total - alreadyClaimed;
    return amount > remaining;
  }
}
