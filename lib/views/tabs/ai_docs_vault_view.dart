import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class AiDocsVaultView extends StatefulWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const AiDocsVaultView({
    super.key,
    required this.controller,
    required this.project,
  });

  @override
  State<AiDocsVaultView> createState() => _AiDocsVaultViewState();
}

class _AiDocsVaultViewState extends State<AiDocsVaultView> {
  final _questionController = TextEditingController();
  String _aiResponse =
      'Asisten AI siap menjawab pertanyaan berdasarkan data proyek "${""}" dan hak akses peran Anda.';

  @override
  void initState() {
    super.initState();
    _aiResponse =
        'Asisten AI siap menjawab pertanyaan berdasarkan data proyek "${widget.project.name}" (${widget.controller.effectiveRole.label}).';
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  void _askContextualAi() {
    final q = _questionController.text.trim().toLowerCase();
    if (q.isEmpty) return;

    final isProjectRelated = q.contains('proyek') ||
        q.contains('acara') ||
        q.contains('divisi') ||
        q.contains('tugas') ||
        q.contains('progress') ||
        q.contains('rundown') ||
        q.contains('rab') ||
        q.contains('surat');

    setState(() {
      if (!isProjectRelated) {
        _aiResponse =
            'Permintaan ditolak: Asisten AI AIEM hanya menjawab pertanyaan yang berkaitan dengan data proyek "${widget.project.name}" sesuai hak akses Anda.';
      } else {
        final activeDiv = widget.controller.effectiveDivision;
        final divInfo = activeDiv != null
            ? 'Divisi aktif Anda (${activeDiv.name}) memiliki progres ${widget.controller.progressForDivision(activeDiv).formattedPercentage}.'
            : 'Anda memiliki akses pemantauan lintas divisi.';
        _aiResponse =
            '[Simulasi Konteks Proyek] Proyek "${widget.project.name}" memiliki ${widget.project.divisions.length} divisi aktif. $divInfo Koneksi ke Supabase Edge Function /ai-gateway akan diaktifkan pada Tahap 6.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.controller.effectiveRole;
    final canViewRestrictedDocs = role == ProjectRole.ketuaPelaksana ||
        role == ProjectRole.koorlap ||
        role == ProjectRole.koordinatorDivisi;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Asisten AI Kontekstual',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Konteks dibatasi untuk ${widget.project.name} • Peran: ${role.label}',
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _questionController,
                decoration: const InputDecoration(
                  hintText: 'Tanya progres divisi, tugas, atau status acara...',
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: _askContextualAi,
              child: const Text('Tanya'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Text(
            _aiResponse,
            style: const TextStyle(fontSize: 13, height: 1.4),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Brankas Dokumen Proyek',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        _docTile(
          title: 'Notulensi Rapat Perdana Kepanitiaan',
          category: 'Notulensi • Publik Panitia',
          accessible: true,
        ),
        _docTile(
          title: 'Konsep Acara & Rundown Umum',
          category: 'Acara • Publik Panitia',
          accessible: true,
        ),
        _docTile(
          title: 'Draf Konsolidasi RAB & Lampiran Nota',
          category: 'Keuangan • Akses Terbatas',
          accessible: canViewRestrictedDocs,
        ),
      ],
    );
  }

  Widget _docTile({
    required String title,
    required String category,
    required bool accessible,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            accessible ? 'Tersedia' : 'Terkunci',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accessible
                  ? AppTheme.secondaryColor
                  : AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}