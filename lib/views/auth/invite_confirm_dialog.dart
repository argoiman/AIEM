import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class InviteConfirmDialog extends StatefulWidget {
  final AuthProjectController controller;
  final String? initialToken;

  const InviteConfirmDialog({
    super.key,
    required this.controller,
    this.initialToken,
  });

  static Future<void> show(
    BuildContext context, {
    required AuthProjectController controller,
    String? initialToken,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => InviteConfirmDialog(
        controller: controller,
        initialToken: initialToken,
      ),
    );
  }

  @override
  State<InviteConfirmDialog> createState() => _InviteConfirmDialogState();
}

class _InviteConfirmDialogState extends State<InviteConfirmDialog> {
  late final TextEditingController _tokenController;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(
      text: widget.initialToken ??
          (widget.controller.availableSampleInvites.isNotEmpty
              ? widget.controller.availableSampleInvites.first.token
              : ''),
    );
  }

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  void _handleAcceptJoin() {
    final result = widget.controller.acceptInviteToken(_tokenController.text);
    if (result.isValid) {
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Berhasil bergabung ke proyek melalui undangan.'),
        ),
      );
      return;
    }

    setState(() {
      _isError = true;
      _statusMessage = result.errorMessage;
    });
  }

  @override
  Widget build(BuildContext context) {
    final previewInvite =
        widget.controller.findInviteByToken(_tokenController.text);

    return AlertDialog(
      title: const Text('Konfirmasi Undangan Proyek'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Masukkan atau periksa token undangan sebelum bergabung ke ruang kerja proyek:',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _tokenController,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Token Undangan',
                hintText: 'Contoh: AIEM-KOOR-ACARA-2026',
              ),
              onChanged: (_) {
                setState(() {
                  _statusMessage = null;
                  _isError = false;
                });
              },
            ),
            const SizedBox(height: 10),
            if (widget.controller.availableSampleInvites.isNotEmpty) ...[
              const Text(
                'Token uji tersedia (ketuk untuk mengisi):',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: widget.controller.availableSampleInvites
                    .map(
                      (invite) => ActionChip(
                        label: Text(
                          invite.token,
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          setState(() {
                            _tokenController.text = invite.token;
                            _statusMessage = null;
                            _isError = false;
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
            ],
            if (previewInvite != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      previewInvite.projectName,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Peran: ${previewInvite.targetRole.label}'),
                    Text('Divisi: ${previewInvite.divisionName}'),
                    Text('Pengundang: ${previewInvite.invitedByName}'),
                  ],
                ),
              ),
            if (_statusMessage != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: _isError
                      ? const Color(0xFFFEF2F2)
                      : const Color(0xFFF0FDF4),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _isError
                        ? const Color(0xFFFECACA)
                        : const Color(0xFFBBF7D0),
                  ),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    fontSize: 12,
                    color: _isError
                        ? const Color(0xFFB91C1C)
                        : const Color(0xFF15803D),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _handleAcceptJoin,
          child: const Text('Terima Join'),
        ),
      ],
    );
  }
}