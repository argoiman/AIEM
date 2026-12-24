import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/finance_model.dart';
import 'package:aiem/models/pubdok_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Komponen aksi universal (README 11.3). Satu komponen reusable, tetapi
/// field yang tampil mengikuti konfigurasi jenis aksi sehingga setiap
/// formulir tetap sesuai kebutuhan datanya.
class UniversalActionModal extends StatefulWidget {
  final UniversalRequestType initialType;
  final bool allowTypeSwitch;

  const UniversalActionModal({
    super.key,
    this.initialType = UniversalRequestType.letterRequest,
    this.allowTypeSwitch = true,
  });

  static Future<void> show(
    BuildContext context, {
    UniversalRequestType initialType = UniversalRequestType.letterRequest,
    bool allowTypeSwitch = true,
  }) {
    return showPixelSheet<void>(
      context,
      kicker: 'Aksi universal',
      title: 'Pengajuan Baru',
      color: AppColors.warning,
      builder: (_) => UniversalActionModal(
        initialType: initialType,
        allowTypeSwitch: allowTypeSwitch,
      ),
    );
  }

  @override
  State<UniversalActionModal> createState() => _UniversalActionModalState();
}

class _UniversalActionModalState extends State<UniversalActionModal> {
  final _formKey = GlobalKey<FormState>();
  late UniversalRequestType _type;
  final Map<String, TextEditingController> _text = {};
  DateTime? _date;
  DesignAssetType _asset = DesignAssetType.poster;
  String? _budgetItemId;
  String? _targetDivisionId;
  bool _receiptAttached = false;
  String? _formError;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
    _resetFor(_type);
  }

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetFor(UniversalRequestType type) {
    for (final c in _text.values) {
      c.dispose();
    }
    _text.clear();
    _date = DateTime.now().add(const Duration(days: 3));
    _budgetItemId = null;
    _targetDivisionId = null;
    _receiptAttached = false;
    _formError = null;
    if (type == UniversalRequestType.reimbursement) {
      _date = DateTime.now();
    }
  }

  TextEditingController _controllerFor(ActionFieldSpec spec) {
    return _text.putIfAbsent(
      spec.key,
      () => TextEditingController(
        text: spec.kind == ActionFieldKind.number ? '1' : '',
      ),
    );
  }

  String _value(String key) => _text[key]?.text.trim() ?? '';

  void _submit(AiemControllers c) {
    setState(() => _formError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final fields = _type.fields;
    final needsDate = fields.any((f) => f.kind == ActionFieldKind.date && f.required);
    if (needsDate && _date == null) {
      setState(() => _formError = 'Tanggal wajib dipilih.');
      return;
    }
    if (fields.any((f) => f.kind == ActionFieldKind.receipt && f.required) &&
        !_receiptAttached) {
      setState(() => _formError = 'Foto nota wajib dilampirkan sebagai bukti.');
      return;
    }
    if (fields.any((f) => f.kind == ActionFieldKind.division) &&
        _targetDivisionId == null) {
      setState(() => _formError = 'Pilih divisi tujuan.');
      return;
    }

    String message;
    switch (_type) {
      case UniversalRequestType.letterRequest:
        c.comms.submitLetterRequest(
          title: _value('title'),
          recipient: _value('recipient'),
          purpose: _value('description'),
          neededBy: _date!,
        );
        message = 'Permintaan surat dikirim ke Sekretaris.';
      case UniversalRequestType.rabProposal:
        c.finance.proposeBudgetItem(
          title: _value('title'),
          category: _value('category'),
          quantity: Fmt.digitsToInt(_value('quantity')),
          unitPrice: Fmt.digitsToInt(_value('amount')),
          note: _value('description'),
        );
        message = 'Usulan RAB masuk antrean konsolidasi Bendahara.';
      case UniversalRequestType.reimbursement:
        final status = c.finance.submitReimbursement(
          title: _value('title'),
          purpose: _value('description'),
          amount: Fmt.digitsToInt(_value('amount')),
          expenseDate: _date!,
          budgetItemId: _budgetItemId,
          hasReceipt: _receiptAttached,
        );
        message = status == ReimbursementStatus.waitingCoordinator
            ? 'Di luar RAB / melebihi pagu → menunggu persetujuan Koordinator.'
            : 'Sesuai pos RAB → langsung masuk antrean Bendahara.';
      case UniversalRequestType.designRequest:
        c.pubdok.submitDesignRequest(
          type: _asset,
          title: _value('title'),
          brief: _value('description'),
          deadline: _date!,
        );
        message = 'Request desain masuk antrean Pubdok.';
      case UniversalRequestType.divisionTaskRequest:
        c.auth.requestTaskFromDivision(
          targetDivisionId: _targetDivisionId!,
          title: _value('title'),
          description: _value('description'),
          dueDate: _date,
        );
        message = 'Permintaan terkirim. Status: Diminta.';
    }

    showPixelSnack(context, message, mascot: MascotPose.merayakan);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    final user = c.auth.currentUser;
    final division = c.auth.effectiveDivision;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.allowTypeSwitch) ...[
            MonoKicker('Jenis pengajuan'),
            const SizedBox(height: 8),
            PixelSegmented<UniversalRequestType>(
              selected: _type,
              activeColor: AppColors.warning,
              onChanged: (t) => setState(() {
                _type = t;
                _resetFor(t);
              }),
              options: UniversalRequestType.values
                  .map((t) => (t, t.label))
                  .toList(),
            ),
            const SizedBox(height: 14),
          ],
          PixelCard(
            color: AppColors.paperDeep,
            shadow: 0,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PixelTag(label: _type.kicker, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Pengaju: ${user?.name ?? "-"} • ${division?.name ?? "Umum"}',
                        style: AppText.caption.copyWith(fontSize: 11),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(_type.flowNote, style: AppText.caption.copyWith(color: AppColors.adaptiveInk)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ..._type.fields.map(
            (spec) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildField(c, spec),
            ),
          ),
          if (_formError != null) ...[
            Text(_formError!, style: AppText.caption.copyWith(color: AppColors.danger)),
            const SizedBox(height: 10),
          ],
          PixelButton(
            label: _type.submitLabel,
            trailingIcon: Iconsax.send_2_copy,
            expand: true,
            onPressed: () => _submit(c),
          ),
        ],
      ),
    );
  }

  Widget _buildField(AiemControllers c, ActionFieldSpec spec) {
    final label = '${spec.label}${spec.required ? ' *' : ''}';
    switch (spec.kind) {
      case ActionFieldKind.text:
      case ActionFieldKind.multiline:
      case ActionFieldKind.number:
      case ActionFieldKind.money:
        final numeric = spec.kind == ActionFieldKind.number ||
            spec.kind == ActionFieldKind.money;
        return TextFormField(
          controller: _controllerFor(spec),
          maxLines: spec.kind == ActionFieldKind.multiline ? 3 : 1,
          keyboardType: numeric ? TextInputType.number : TextInputType.text,
          decoration: InputDecoration(
            labelText: label,
            hintText: spec.hint,
            prefixText: spec.kind == ActionFieldKind.money ? 'Rp ' : null,
          ),
          onChanged: spec.kind == ActionFieldKind.money
              ? (_) => setState(() {})
              : null,
          validator: (value) {
            final v = value?.trim() ?? '';
            if (spec.required && v.isEmpty) return '${spec.label} wajib diisi';
            if (numeric && v.isNotEmpty && Fmt.digitsToInt(v) <= 0) {
              return 'Masukkan angka yang valid';
            }
            return null;
          },
        );

      case ActionFieldKind.date:
        return InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _date ?? DateTime.now(),
              firstDate: DateTime.now().subtract(const Duration(days: 60)),
              lastDate: DateTime.now().add(const Duration(days: 365)),
            );
            if (picked != null) setState(() => _date = picked);
          },
          child: InputDecorator(
            decoration: InputDecoration(
              labelText: label,
              prefixIcon: const Icon(Iconsax.calendar_1_copy, size: 18),
            ),
            child: Text(
              _date == null ? 'Pilih tanggal' : Fmt.dayDate(_date!),
              style: AppText.body,
            ),
          ),
        );

      case ActionFieldKind.division:
        final project = c.auth.activeProject;
        final ownId = c.auth.effectiveDivisionId;
        final options = project?.divisions.where((d) => d.id != ownId).toList() ?? [];
        return DropdownButtonFormField<String>(
          icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
          initialValue: _targetDivisionId,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: options
              .map((d) => DropdownMenuItem(
                value: d.id,
                child: DivisionMenuItemLabel(division: d, project: project!),
              ))
              .toList(),
          onChanged: (v) => setState(() => _targetDivisionId = v),
        );

      case ActionFieldKind.assetType:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MonoKicker(spec.label),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: DesignAssetType.values.map((t) {
                final active = t == _asset;
                return GestureDetector(
                  onTap: () => setState(() => _asset = t),
                  child: PixelTag(
                    label: t.label,
                    color: active ? AppColors.danger : AppColors.muted,
                    filled: active,
                  ),
                );
              }).toList(),
            ),
          ],
        );

      case ActionFieldKind.budgetItem:
        final project = c.auth.activeProject;
        final items = project == null
            ? <BudgetItem>[]
            : c.finance
                .budgetItems(project.id)
                .where((i) => i.status != BudgetItemStatus.rejected)
                .toList();
        BudgetItem? selected;
        for (final i in items) {
          if (i.id == _budgetItemId) selected = i;
        }
        final amount = Fmt.digitsToInt(_value('amount'));
        final needsCoordinator = FinanceCalculator.requiresCoordinatorApproval(
          amount: amount,
          budgetItem: selected,
          alreadyClaimed: selected == null ? 0 : c.finance.claimedAgainst(selected.id),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String?>(
              icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
              initialValue: _budgetItemId,
              isExpanded: true,
              decoration: InputDecoration(labelText: label),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Di luar RAB'),
                ),
                ...items.map(
                  (i) => DropdownMenuItem<String?>(
                    value: i.id,
                    child: Text(
                      '${i.title} • sisa ${Fmt.rupiahShort(i.total - c.finance.claimedAgainst(i.id))}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _budgetItemId = v),
            ),
            const SizedBox(height: 6),
            PixelTag(
              label: needsCoordinator
                  ? 'Perlu persetujuan koordinator'
                  : 'Langsung ke Bendahara',
              color: needsCoordinator ? AppColors.warning : AppColors.success,
              icon: needsCoordinator ? Iconsax.user_search_copy : Iconsax.flash_1_copy,
            ),
          ],
        );

      case ActionFieldKind.receipt:
        return PixelCard(
          onTap: () => setState(() => _receiptAttached = !_receiptAttached),
          semanticLabel: 'Lampirkan foto nota',
          color: _receiptAttached ? AppColors.successSoft : AppColors.white,
          shadow: 2,
          shadowColor: _receiptAttached ? AppColors.success : AppColors.ink,
          child: Row(
            children: [
              PixelIconBox(
                icon: _receiptAttached ? Iconsax.tick_circle_copy : Iconsax.camera_copy,
                color: _receiptAttached ? AppColors.success : AppColors.primary,
                size: 34,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _receiptAttached ? 'nota_${DateTime.now().day}.jpg terlampir' : 'Lampirkan foto nota *',
                      style: AppText.title.copyWith(fontSize: 13),
                    ),
                    Text(
                      'System Photo Picker • tersimpan di Supabase Storage',
                      style: AppText.caption.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
    }
  }
}
