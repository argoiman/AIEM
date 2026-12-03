import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';

class UniversalActionModal extends StatefulWidget {
  final AuthProjectController controller;
  final UniversalRequestType initialType;

  const UniversalActionModal({
    super.key,
    required this.controller,
    this.initialType = UniversalRequestType.letterRequest,
  });

  static Future<void> show(
    BuildContext context, {
    required AuthProjectController controller,
    UniversalRequestType initialType = UniversalRequestType.letterRequest,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
      ),
      builder: (_) => UniversalActionModal(
        controller: controller,
        initialType: initialType,
      ),
    );
  }

  @override
  State<UniversalActionModal> createState() => _UniversalActionModalState();
}

class _UniversalActionModalState extends State<UniversalActionModal> {
  final _formKey = GlobalKey<FormState>();
  late UniversalRequestType _selectedType;
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedType = widget.initialType;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  bool get _requiresAmount =>
      _selectedType == UniversalRequestType.rabProposal ||
      _selectedType == UniversalRequestType.reimbursement;

  void _handleSubmit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final int? parsedAmount = _requiresAmount
        ? int.tryParse(_amountController.text.replaceAll(RegExp(r'[^0-9]'), ''))
        : null;

    widget.controller.submitUniversalRequest(
      type: _selectedType,
      title: _titleController.text,
      description: _descriptionController.text,
      amount: parsedAmount,
    );

    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_selectedType.label} berhasil dikirim.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final divisionName = widget.controller.effectiveDivision?.name ?? 'Umum';

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pengajuan Lintas Divisi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Text(
                'Pengaju: ${widget.controller.currentUser?.name ?? "-"} ($divisionName)',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<UniversalRequestType>(
                initialValue: _selectedType,
                decoration: const InputDecoration(labelText: 'Jenis Pengajuan'),
                items: UniversalRequestType.values
                    .map(
                      (type) => DropdownMenuItem(
                        value: type,
                        child: Text(type.label),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedType = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'Judul / Perihal *',
                  hintText: _selectedType.titleHint,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Judul pengajuan wajib diisi';
                  }
                  return null;
                },
              ),
              if (_requiresAmount) ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rupiah) *',
                    hintText: 'Contoh: 250000',
                  ),
                  validator: (value) {
                    final digits =
                        (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
                    final amount = int.tryParse(digits);
                    if (amount == null || amount <= 0) {
                      return 'Masukkan nominal yang valid';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Rincian / Keterangan *',
                  hintText: 'Tujuan, spesifikasi, atau catatan verifikasi',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Rincian pengajuan wajib diisi';
                  }
                  return null;
                },
              ),
              if (_selectedType == UniversalRequestType.reimbursement) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: const Text(
                    'Lampiran nota (System Photo Picker) akan terhubung pada tahap integrasi Supabase Storage.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _handleSubmit,
                child: Text('Kirim ${_selectedType.label}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}