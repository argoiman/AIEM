import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/finance_excel_controller.dart';
import 'package:aiem/models/finance_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';

enum _FinanceTab { summary, rab, reimbursement, cashbook }

/// Modul Keuangan & RAB (README Bagian 14). Semua angka dihitung Dart.
class FinancePage extends StatefulWidget {
  const FinancePage({super.key});

  @override
  State<FinancePage> createState() => _FinancePageState();
}

class _FinancePageState extends State<FinancePage> {
  _FinanceTab _tab = _FinanceTab.summary;

  static Color budgetStatusColor(BudgetItemStatus s) {
    switch (s) {
      case BudgetItemStatus.proposed:
        return AppColors.yellow;
      case BudgetItemStatus.consolidated:
        return AppColors.blue;
      case BudgetItemStatus.approved:
        return AppColors.green;
      case BudgetItemStatus.rejected:
        return AppColors.red;
    }
  }

  static Color reimbursementColor(ReimbursementStatus s) {
    switch (s) {
      case ReimbursementStatus.waitingCoordinator:
        return AppColors.yellow;
      case ReimbursementStatus.waitingTreasurer:
        return AppColors.blue;
      case ReimbursementStatus.verified:
        return AppColors.ink;
      case ReimbursementStatus.paid:
        return AppColors.green;
      case ReimbursementStatus.rejected:
        return AppColors.red;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final queue = c.finance.actionQueue(project.id);
        return PixelPageScaffold(
          kicker: project.name,
          title: 'Keuangan & RAB',
          accent: AppColors.green,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              PixelSegmented<_FinanceTab>(
                selected: _tab,
                activeColor: AppColors.green,
                onChanged: (t) => setState(() => _tab = t),
                options: [
                  (_FinanceTab.summary, 'Ringkasan'),
                  (_FinanceTab.rab, 'RAB'),
                  (
                    _FinanceTab.reimbursement,
                    'Reimburse${queue.isEmpty ? "" : " • ${queue.length}"}'
                  ),
                  (_FinanceTab.cashbook, 'Buku Kas'),
                ],
              ),
              const SizedBox(height: 16),
              ...switch (_tab) {
                _FinanceTab.summary => _summary(c, project.id),
                _FinanceTab.rab => _rab(context, c, project.id),
                _FinanceTab.reimbursement => _reimbursements(context, c, project.id),
                _FinanceTab.cashbook => _cashbook(context, c, project.id),
              },
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------
  List<Widget> _summary(AiemControllers c, String projectId) {
    final s = c.finance.summary(projectId);
    final maxDivision = s.perDivision.isEmpty
        ? 1
        : s.perDivision.map((d) => d.total).reduce((a, b) => a > b ? a : b);
    return [
      PixelCard(
        color: AppColors.ink,
        shadowColor: s.isOverCeiling ? AppColors.red : AppColors.green,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MonoKicker('Total RAB vs pagu', color: AppColors.line),
            const SizedBox(height: 6),
            Text(Fmt.rupiah(s.totalRab),
                style: AppText.pixel(size: 22, color: AppColors.white)),
            const SizedBox(height: 4),
            Text(
              'Pagu ${Fmt.rupiah(s.budgetCeiling)} • '
              '${s.isOverCeiling ? "melebihi" : "sisa"} ${Fmt.rupiah(s.ceilingVariance.abs())}',
              style: TextStyle(
                color: s.isOverCeiling ? AppColors.red : AppColors.line,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            PixelProgressBar(
              value: s.budgetCeiling == 0 ? 0 : s.totalRab / s.budgetCeiling,
              color: s.isOverCeiling ? AppColors.red : AppColors.green,
              segments: 24,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: PixelStat(
              value: Fmt.rupiahShort(s.approvedRab),
              label: 'RAB disahkan',
              icon: Icons.verified_outlined,
              color: AppColors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PixelStat(
              value: Fmt.rupiahShort(s.balance),
              label: 'Saldo kas',
              icon: Icons.account_balance_wallet_outlined,
              color: s.balance < 0 ? AppColors.red : AppColors.blue,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(
            child: PixelStat(
              value: Fmt.rupiahShort(s.totalExpense),
              label: 'Realisasi',
              icon: Icons.trending_down,
              color: AppColors.red,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PixelStat(
              value: '${s.realizationPercent.toStringAsFixed(0)}%',
              label: 'Serapan RAB',
              icon: Icons.donut_large,
              color: AppColors.ink,
            ),
          ),
        ],
      ),
      const SizedBox(height: 18),
      const PixelSectionHeader(
        kicker: 'Per divisi',
        title: 'Alokasi RAB',
        icon: Icons.stacked_bar_chart,
        color: AppColors.green,
      ),
      ...s.perDivision.map(
        (d) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(d.divisionName,
                        style: AppText.title.copyWith(fontSize: 13)),
                  ),
                  Text(Fmt.rupiah(d.total), style: AppText.mono(size: 10.5, color: AppColors.ink)),
                ],
              ),
              const SizedBox(height: 5),
              PixelProgressBar(
                value: maxDivision == 0 ? 0 : d.total / maxDivision,
                color: AppColors.green,
                height: 9,
              ),
              const SizedBox(height: 2),
              Text('${d.itemCount} pos anggaran', style: AppText.caption.copyWith(fontSize: 11)),
            ],
          ),
        ),
      ),
    ];
  }

  // ---------------------------------------------------------------------
  List<Widget> _rab(BuildContext context, AiemControllers c, String projectId) {
    final items = c.finance.budgetItems(projectId);
    final canManage = c.finance.canManageRab;
    final consolidated =
        items.where((i) => i.status == BudgetItemStatus.consolidated).length;

    return [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PixelButton(
            label: 'Usulkan Pos',
            icon: Icons.add,
            compact: true,
            onPressed: () => UniversalActionModal.show(
              context,
              initialType: UniversalRequestType.rabProposal,
              allowTypeSwitch: false,
            ),
          ),
          PixelButton(
            label: 'Ekspor CSV',
            icon: Icons.download_outlined,
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => _showExport(context, c, projectId),
          ),
          if (canManage)
            PixelButton(
              label: 'Impor',
              icon: Icons.upload_outlined,
              compact: true,
              variant: PixelButtonVariant.secondary,
              onPressed: () => _showImport(context),
            ),
        ],
      ),
      if (c.finance.canApproveFinalRab && consolidated > 0) ...[
        const SizedBox(height: 12),
        PixelCard(
          color: AppColors.greenSoft,
          borderColor: AppColors.green,
          shadowColor: AppColors.green,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$consolidated pos sudah dikonsolidasi Bendahara dan menunggu pengesahan Ketua.',
                  style: AppText.caption.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 8),
              PixelButton(
                label: 'Sahkan',
                compact: true,
                variant: PixelButtonVariant.success,
                onPressed: () async {
                  final ok = await showPixelConfirm(
                    context,
                    title: 'Sahkan RAB final?',
                    message: 'Seluruh pos berstatus "Dikonsolidasi" akan disahkan.',
                    confirmLabel: 'Sahkan',
                    variant: PixelButtonVariant.success,
                  );
                  if (ok) c.finance.approveConsolidated(projectId);
                },
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 14),
      if (items.isEmpty)
        const EmptyStateBox(
          icon: Icons.request_quote_outlined,
          title: 'RAB kosong',
          message: 'Divisi mengusulkan pos anggaran; Bendahara mengonsolidasi.',
        )
      else
        ...items.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PixelCard(
              shadow: 2,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MonoKicker('${item.divisionName} • ${item.category}', size: 9.5),
                      ),
                      PixelTag(label: item.status.label, color: budgetStatusColor(item.status)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(item.title, style: AppText.title.copyWith(fontSize: 13.5)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item.quantity} × ${Fmt.rupiah(item.unitPrice)} • ${item.source.label}',
                          style: AppText.caption.copyWith(fontSize: 11.5),
                        ),
                      ),
                      Text(Fmt.rupiah(item.total), style: AppText.pixel(size: 12)),
                    ],
                  ),
                  if (canManage && item.status == BudgetItemStatus.proposed) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: PixelButton(
                            label: 'Konsolidasi',
                            compact: true,
                            expand: true,
                            onPressed: () => c.finance
                                .setBudgetStatus(item.id, BudgetItemStatus.consolidated),
                          ),
                        ),
                        const SizedBox(width: 8),
                        PixelButton(
                          label: 'Tolak',
                          compact: true,
                          variant: PixelButtonVariant.secondary,
                          onPressed: () => c.finance
                              .setBudgetStatus(item.id, BudgetItemStatus.rejected),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
    ];
  }

  void _showExport(BuildContext context, AiemControllers c, String projectId) {
    final csv = c.finance.exportRabCsv(projectId);
    showPixelSheet<void>(
      context,
      kicker: 'Spreadsheet',
      title: 'Ekspor RAB (CSV)',
      color: AppColors.green,
      builder: (sheetContext) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Salin lalu tempel ke Excel / Google Sheets. Total dihitung ulang oleh aplikasi.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 260),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.paperDeep,
              border: Border.all(color: AppColors.ink, width: 1.2),
            ),
            child: SingleChildScrollView(
              child: SelectableText(csv, style: AppText.mono(size: 10, color: AppColors.ink, letterSpacing: 0)),
            ),
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Salin ke Clipboard',
            icon: Icons.copy,
            expand: true,
            variant: PixelButtonVariant.success,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: csv));
              if (sheetContext.mounted) {
                showPixelSnack(sheetContext, 'CSV RAB disalin.');
              }
            },
          ),
        ],
      ),
    );
  }

  void _showImport(BuildContext context) {
    showPixelSheet<void>(
      context,
      kicker: 'Spreadsheet',
      title: 'Impor RAB',
      color: AppColors.green,
      builder: (_) => const _ImportForm(),
    );
  }

  // ---------------------------------------------------------------------
  List<Widget> _reimbursements(BuildContext context, AiemControllers c, String projectId) {
    final queue = c.finance.actionQueue(projectId);
    final all = c.finance.visibleReimbursements(projectId);
    final others = all.where((r) => !queue.contains(r)).toList();

    return [
      PixelButton(
        label: 'Ajukan Reimbursement',
        icon: Icons.receipt_long_outlined,
        expand: true,
        onPressed: () => UniversalActionModal.show(
          context,
          initialType: UniversalRequestType.reimbursement,
          allowTypeSwitch: false,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        'Sesuai pos RAB → langsung ke Bendahara. Di luar RAB / melebihi pagu → Koordinator dulu.',
        style: AppText.caption,
      ),
      const SizedBox(height: 16),
      if (queue.isNotEmpty) ...[
        PixelSectionHeader(
          kicker: 'Perlu tindakan Anda',
          title: 'Antrean (${queue.length})',
          icon: Icons.pending_actions,
          color: AppColors.yellowDeep,
        ),
        ...queue.map((r) => _ReimbursementCard(request: r, actionable: true)),
        const SizedBox(height: 12),
      ],
      PixelSectionHeader(
        kicker: 'Sesuai hak akses',
        title: 'Riwayat',
        icon: Icons.history,
        color: AppColors.ink,
      ),
      if (others.isEmpty)
        Text('Belum ada pengajuan lain.', style: AppText.caption)
      else
        ...others.map((r) => _ReimbursementCard(request: r, actionable: false)),
    ];
  }

  // ---------------------------------------------------------------------
  List<Widget> _cashbook(BuildContext context, AiemControllers c, String projectId) {
    final tx = c.finance.transactions(projectId);
    final s = c.finance.summary(projectId);
    return [
      Row(
        children: [
          Expanded(
            child: PixelStat(
              value: Fmt.rupiahShort(s.totalIncome),
              label: 'Pemasukan',
              icon: Icons.south_west,
              color: AppColors.green,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: PixelStat(
              value: Fmt.rupiahShort(s.totalExpense),
              label: 'Pengeluaran',
              icon: Icons.north_east,
              color: AppColors.red,
            ),
          ),
        ],
      ),
      const SizedBox(height: 12),
      if (c.finance.canManageRab)
        PixelButton(
          label: 'Catat Transaksi',
          icon: Icons.add,
          expand: true,
          variant: PixelButtonVariant.secondary,
          onPressed: () => showPixelSheet<void>(
            context,
            kicker: 'Buku kas',
            title: 'Catat Transaksi',
            color: AppColors.green,
            builder: (_) => const _TransactionForm(),
          ),
        ),
      const SizedBox(height: 14),
      ...tx.map(
        (t) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PixelCard(
            shadow: 2,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  t.isIncome ? Icons.south_west : Icons.north_east,
                  size: 18,
                  color: t.isIncome ? AppColors.green : AppColors.red,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.title, style: AppText.title.copyWith(fontSize: 13)),
                      Text(
                        '${Fmt.dateShort(t.date)}${t.reference.isEmpty ? "" : " • ${t.reference}"}',
                        style: AppText.caption.copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${t.isIncome ? "+" : "−"}${Fmt.rupiah(t.amount)}',
                  style: AppText.mono(
                    size: 11,
                    weight: FontWeight.w700,
                    color: t.isIncome ? AppColors.green : AppColors.red,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }
}

class _ReimbursementCard extends StatelessWidget {
  final ReimbursementRequest request;
  final bool actionable;

  const _ReimbursementCard({required this.request, required this.actionable});

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    final r = request;
    final color = _FinancePageState.reimbursementColor(r.status);

    Future<void> reject() async {
      final reason = await showPixelInputDialog(
        context,
        title: 'Tolak Reimbursement',
        label: 'Alasan penolakan',
        confirmLabel: 'Tolak',
      );
      if (reason == null) return;
      if (r.status == ReimbursementStatus.waitingCoordinator) {
        c.finance.coordinatorDecision(r.id, approve: false, reason: reason);
      } else {
        c.finance.rejectReimbursement(r.id, reason);
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PixelCard(
        shadow: actionable ? 3 : 2,
        shadowColor: actionable ? AppColors.yellow : AppColors.ink,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: MonoKicker('${r.divisionName} • ${r.submittedByName}', size: 9.5),
                ),
                PixelTag(label: r.status.label, color: color),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(r.title, style: AppText.title.copyWith(fontSize: 13.5))),
                Text(Fmt.rupiah(r.amount), style: AppText.pixel(size: 12)),
              ],
            ),
            const SizedBox(height: 4),
            Text(r.purpose, style: AppText.caption.copyWith(fontSize: 11.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 5,
              runSpacing: 5,
              children: [
                PixelTag(
                  label: r.isOutsideRab ? 'Di luar RAB' : 'Pos: ${r.budgetItemTitle ?? "-"}',
                  color: r.isOutsideRab ? AppColors.yellow : AppColors.blue,
                ),
                PixelTag(
                  label: r.hasReceipt ? 'Nota ada' : 'Tanpa nota',
                  color: r.hasReceipt ? AppColors.green : AppColors.red,
                  icon: Icons.receipt_outlined,
                ),
                PixelTag(label: Fmt.dateShort(r.expenseDate), icon: Icons.event_outlined),
              ],
            ),
            if (r.rejectionReason != null) ...[
              const SizedBox(height: 6),
              Text('Alasan: ${r.rejectionReason}',
                  style: AppText.caption.copyWith(color: AppColors.red)),
            ],
            if (actionable) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: switch (r.status) {
                      ReimbursementStatus.waitingCoordinator => PixelButton(
                          label: 'Setujui → Bendahara',
                          compact: true,
                          expand: true,
                          variant: PixelButtonVariant.success,
                          onPressed: () =>
                              c.finance.coordinatorDecision(r.id, approve: true),
                        ),
                      ReimbursementStatus.waitingTreasurer => PixelButton(
                          label: 'Verifikasi Nota',
                          compact: true,
                          expand: true,
                          onPressed: () => c.finance.treasurerVerify(r.id),
                        ),
                      ReimbursementStatus.verified => PixelButton(
                          label: 'Tandai Dibayar',
                          compact: true,
                          expand: true,
                          variant: PixelButtonVariant.success,
                          onPressed: () => c.finance.markPaid(r.id),
                        ),
                      _ => const SizedBox.shrink(),
                    },
                  ),
                  if (r.status != ReimbursementStatus.verified) ...[
                    const SizedBox(width: 8),
                    PixelButton(
                      label: 'Tolak',
                      compact: true,
                      variant: PixelButtonVariant.secondary,
                      onPressed: reject,
                    ),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ImportForm extends StatefulWidget {
  const _ImportForm();

  @override
  State<_ImportForm> createState() => _ImportFormState();
}

class _ImportFormState extends State<_ImportForm> {
  final _raw = TextEditingController(
    text: 'Pos Anggaran,Kategori,Jumlah,Harga Satuan\nAir mineral panitia,Konsumsi,5,45000',
  );
  ImportPreview? _preview;

  @override
  void dispose() {
    _raw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    final preview = _preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tempel isi spreadsheet (kolom: Pos Anggaran, Kategori, Jumlah, Harga Satuan). '
          'Data dipratinjau dulu sebelum disimpan.',
          style: AppText.caption,
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _raw,
          maxLines: 6,
          style: AppText.mono(size: 11, color: AppColors.ink, letterSpacing: 0),
          decoration: const InputDecoration(labelText: 'DATA CSV'),
          onChanged: (_) => setState(() => _preview = null),
        ),
        const SizedBox(height: 10),
        PixelButton(
          label: 'Pratinjau',
          icon: Icons.preview_outlined,
          variant: PixelButtonVariant.secondary,
          expand: true,
          onPressed: () => setState(() => _preview = c.finance.parseImportCsv(_raw.text)),
        ),
        if (preview != null) ...[
          const SizedBox(height: 12),
          PixelCard(
            shadow: 0,
            color: AppColors.paperDeep,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MonoKicker('${preview.rows.length} baris valid • total ${Fmt.rupiah(preview.total)}'),
                const SizedBox(height: 6),
                ...preview.rows.map(
                  (r) => Text('• ${r.title} — ${r.quantity} × ${Fmt.rupiah(r.unitPrice)}',
                      style: AppText.caption.copyWith(color: AppColors.ink)),
                ),
                ...preview.errors.map(
                  (e) => Text('⚠ $e', style: AppText.caption.copyWith(color: AppColors.red)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Simpan ${preview.rows.length} Pos',
            icon: Icons.check,
            expand: true,
            variant: PixelButtonVariant.success,
            onPressed: preview.rows.isEmpty
                ? null
                : () {
                    c.finance.commitImport(preview);
                    showPixelSnack(context, 'Pos RAB diimpor.');
                    Navigator.of(context).pop();
                  },
          ),
        ],
      ],
    );
  }
}

class _TransactionForm extends StatefulWidget {
  const _TransactionForm();

  @override
  State<_TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<_TransactionForm> {
  final _title = TextEditingController();
  final _amount = TextEditingController();
  final _ref = TextEditingController();
  CashFlowType _type = CashFlowType.income;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    _ref.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelSegmented<CashFlowType>(
          selected: _type,
          activeColor: _type == CashFlowType.income ? AppColors.green : AppColors.red,
          onChanged: (t) => setState(() => _type = t),
          options: const [
            (CashFlowType.income, 'Pemasukan'),
            (CashFlowType.expense, 'Pengeluaran'),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'KETERANGAN *'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'NOMINAL *', prefixText: 'Rp '),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ref,
          decoration: const InputDecoration(labelText: 'REFERENSI (OPSIONAL)'),
        ),
        const SizedBox(height: 14),
        PixelButton(
          label: 'Simpan',
          icon: Icons.check,
          expand: true,
          variant: PixelButtonVariant.success,
          onPressed: () {
            final amount = Fmt.digitsToInt(_amount.text);
            if (_title.text.trim().isEmpty || amount <= 0) {
              showPixelSnack(context, 'Keterangan dan nominal wajib diisi.');
              return;
            }
            c.finance.addTransaction(
              title: _title.text,
              amount: amount,
              type: _type,
              reference: _ref.text,
            );
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
