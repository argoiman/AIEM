import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/finance_excel_controller.dart';
import 'package:aiem/models/finance_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/views/widgets/mascot.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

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
        return AppColors.warning;
      case BudgetItemStatus.consolidated:
        return AppColors.primary;
      case BudgetItemStatus.approved:
        return AppColors.success;
      case BudgetItemStatus.rejected:
        return AppColors.danger;
    }
  }

  static Color reimbursementColor(ReimbursementStatus s) {
    switch (s) {
      case ReimbursementStatus.waitingCoordinator:
        return AppColors.warning;
      case ReimbursementStatus.waitingTreasurer:
        return AppColors.primary;
      case ReimbursementStatus.verified:
        return AppColors.ink;
      case ReimbursementStatus.paid:
        return AppColors.success;
      case ReimbursementStatus.rejected:
        return AppColors.danger;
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
          accent: AppColors.success,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              const AiemMascotSpotlightCard(
                pose: MascotPose.membawaKalkulator,
                badge: 'Bintang · Bendahara',
                title: 'Kontrol RAB & Arus Kas',
                subtitle:
                    'Pantau pagu anggaran, verifikasi nota reimburse, dan buku kas real-time.',
                accent: AppColors.success,
                mascotHeight: 74,
              ),
              const SizedBox(height: 14),
              PixelSegmented<_FinanceTab>(
                selected: _tab,
                activeColor: AppColors.success,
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
        color: AppColors.navy,
        surface: ClaySurface.raised,
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MonoKicker('Total RAB vs pagu', color: const Color(0xB3FFFFFF)),
            const SizedBox(height: 6),
            Text(Fmt.rupiah(s.totalRab),
                style: AppText.pixel(size: 26, color: AppColors.white)),
            const SizedBox(height: 4),
            Text(
              'Pagu ${Fmt.rupiah(s.budgetCeiling)} • '
              '${s.isOverCeiling ? "melebihi" : "sisa"} ${Fmt.rupiah(s.ceilingVariance.abs())}',
              style: AppText.caption.copyWith(
                color: s.isOverCeiling
                    ? const Color(0xFFF08A80)
                    : const Color(0xD9FFFFFF),
                fontWeight: s.isOverCeiling ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 12),
            PixelProgressBar(
              value: s.budgetCeiling == 0 ? 0 : s.totalRab / s.budgetCeiling,
              color: s.isOverCeiling ? const Color(0xFFF08A80) : AppColors.sage,
              trackColor: const Color(0x24FFFFFF),
              height: 8,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      // Ringkasan angka: daftar datar dengan nominal lengkap rata kanan.
      PixelCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          children: [
            _MoneyRow(
              icon: Iconsax.tick_square_copy,
              label: 'RAB disahkan',
              value: Fmt.rupiah(s.approvedRab),
            ),
            const Divider(height: 1, indent: 48),
            _MoneyRow(
              icon: Iconsax.wallet_2_copy,
              label: 'Saldo kas',
              value: Fmt.rupiah(s.balance),
              tone: s.balance < 0 ? AppColors.danger : null,
            ),
            const Divider(height: 1, indent: 48),
            _MoneyRow(
              icon: Iconsax.trend_down_copy,
              label: 'Realisasi pengeluaran',
              value: Fmt.rupiah(s.totalExpense),
            ),
            const Divider(height: 1, indent: 48),
            _MoneyRow(
              icon: Iconsax.chart_21_copy,
              label: 'Serapan RAB',
              value: '${s.realizationPercent.toStringAsFixed(0)}%',
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.xl),
      const PixelSectionHeader(
        kicker: 'Total pos anggaran per divisi',
        title: 'Alokasi RAB',
        icon: Iconsax.chart_2_copy,
      ),
      PixelCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Column(
          children: s.perDivision.map(
            (d) => Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DivisionSwatch(
                          color: divisionColorOf(context, name: d.divisionName)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(d.divisionName,
                            style: AppText.title.copyWith(fontSize: 14)),
                      ),
                      Text(Fmt.rupiah(d.total),
                          style: AppText.pixel(size: 14, color: AppColors.ink)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  PixelProgressBar(
                    value: maxDivision == 0 ? 0 : d.total / maxDivision,
                    color: AppColors.primary,
                    trackColor: AppColors.surfaceMuted,
                    height: 6,
                  ),
                  const SizedBox(height: 4),
                  Text('${d.itemCount} pos anggaran',
                      style: AppText.caption.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ).toList(),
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
            icon: Iconsax.add_copy,
            compact: true,
            onPressed: () => UniversalActionModal.show(
              context,
              initialType: UniversalRequestType.rabProposal,
              allowTypeSwitch: false,
            ),
          ),
          PixelButton(
            label: 'Ekspor CSV',
            icon: Iconsax.document_download_copy,
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => _showExport(context, c, projectId),
          ),
          if (canManage)
            PixelButton(
              label: 'Impor',
              icon: Iconsax.document_upload_copy,
              compact: true,
              variant: PixelButtonVariant.secondary,
              onPressed: () => _showImport(context),
            ),
        ],
      ),
      if (c.finance.canApproveFinalRab && consolidated > 0) ...[
        const SizedBox(height: 12),
        PixelCard(
          color: AppColors.successSoft,
          borderColor: AppColors.success,
          shadowColor: AppColors.success,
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
          mascot: MascotPose.membawaKalkulator,
          icon: Iconsax.receipt_text_copy,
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
                        child: DivisionLabel(name: item.divisionName, trailing: item.category),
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
      color: AppColors.success,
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
              borderRadius: BorderRadius.circular(12),
            ),
            child: SingleChildScrollView(
              child: SelectableText(csv, style: AppText.mono(size: 10, color: AppColors.ink, letterSpacing: 0)),
            ),
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Salin ke Clipboard',
            icon: Iconsax.copy_copy,
            expand: true,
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
      color: AppColors.success,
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
        icon: Iconsax.receipt_2_copy,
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
          icon: Iconsax.timer_1_copy,
          color: AppColors.warningDeep,
        ),
        ...queue.map((r) => _ReimbursementCard(request: r, actionable: true)),
        const SizedBox(height: 12),
      ],
      PixelSectionHeader(
        kicker: 'Sesuai hak akses',
        title: 'Riwayat',
        icon: Iconsax.clipboard_text_copy,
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
      PixelCard(
        surface: ClaySurface.flat,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            _MoneyRow(
              icon: Iconsax.import_1_copy,
              label: 'Pemasukan',
              value: Fmt.rupiah(s.totalIncome),
              tone: AppColors.success,
            ),
            const Divider(height: 1, indent: 48),
            _MoneyRow(
              icon: Iconsax.export_3_copy,
              label: 'Pengeluaran',
              value: Fmt.rupiah(s.totalExpense),
              tone: AppColors.danger,
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      if (c.finance.canManageRab)
        PixelButton(
          label: 'Catat Transaksi',
          icon: Iconsax.add_copy,
          expand: true,
          variant: PixelButtonVariant.secondary,
          onPressed: () => showPixelSheet<void>(
            context,
            kicker: 'Buku kas',
            title: 'Catat Transaksi',
            color: AppColors.success,
            builder: (_) => const _TransactionForm(),
          ),
        ),
      const SizedBox(height: 14),
      if (tx.isNotEmpty)
        PixelCard(
          surface: ClaySurface.flat,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < tx.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 46),
                _ledgerRow(tx[i]),
              ],
            ],
          ),
        ),
    ];
  }

  Widget _ledgerRow(CashTransaction t) {
    final income = t.isIncome;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
      child: Row(
        children: [
          Icon(
            income ? Iconsax.import_1_copy : Iconsax.export_3_copy,
            size: 20,
            color: income ? AppColors.success : AppColors.danger,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.title, style: AppText.title.copyWith(fontSize: 14)),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.dateShort(t.date)}${t.reference.isEmpty ? "" : " \u2022 ${t.reference}"}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '${income ? "+" : "\u2212"}${Fmt.rupiah(t.amount)}',
            style: AppText.pixel(
              size: 14,
              color: income ? AppColors.successDeep : AppColors.dangerDeep,
            ),
          ),
        ],
      ),
    );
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
        shadowColor: actionable ? AppColors.warning : AppColors.ink,
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DivisionLabel(name: r.divisionName, trailing: r.submittedByName),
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
                  color: r.isOutsideRab ? AppColors.warning : AppColors.primary,
                ),
                PixelTag(
                  label: r.hasReceipt ? 'Nota ada' : 'Tanpa nota',
                  color: r.hasReceipt ? AppColors.success : AppColors.danger,
                  icon: Iconsax.receipt_2_copy,
                ),
                PixelTag(label: Fmt.dateShort(r.expenseDate), icon: Iconsax.calendar_1_copy),
              ],
            ),
            if (r.rejectionReason != null) ...[
              const SizedBox(height: 6),
              Text('Alasan: ${r.rejectionReason}',
                  style: AppText.caption.copyWith(color: AppColors.danger)),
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
          decoration: const InputDecoration(labelText: 'Data CSV'),
          onChanged: (_) => setState(() => _preview = null),
        ),
        const SizedBox(height: 10),
        PixelButton(
          label: 'Pratinjau',
          icon: Iconsax.eye_copy,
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
                  (e) => Text('⚠ $e', style: AppText.caption.copyWith(color: AppColors.danger)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Simpan ${preview.rows.length} Pos',
            icon: Iconsax.tick_circle_copy,
            expand: true,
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
          activeColor: _type == CashFlowType.income ? AppColors.success : AppColors.danger,
          onChanged: (t) => setState(() => _type = t),
          options: const [
            (CashFlowType.income, 'Pemasukan'),
            (CashFlowType.expense, 'Pengeluaran'),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Keterangan *'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Nominal *', prefixText: 'Rp '),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ref,
          decoration: const InputDecoration(labelText: 'Referensi (opsional)'),
        ),
        const SizedBox(height: 14),
        PixelButton(
          label: 'Simpan',
          icon: Iconsax.tick_circle_copy,
          expand: true,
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

/// Baris nominal keuangan: ikon, label, nilai lengkap rata kanan.
class _MoneyRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? tone;

  const _MoneyRow({
    required this.icon,
    required this.label,
    required this.value,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: tone ?? AppColors.muted),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: AppText.body)),
          Text(
            value,
            style: AppText.pixel(
              size: 15,
              color: tone == null ? AppColors.navy : AppColors.textOf(tone!),
            ),
          ),
        ],
      ),
    );
  }
}
