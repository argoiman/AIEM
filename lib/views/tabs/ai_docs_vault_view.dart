import 'package:flutter/material.dart';
import 'package:aiem/config/api_config.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/modules/letters_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Tab 5 — Asisten AI kontekstual & Brankas Dokumen.
class AiDocsVaultView extends StatefulWidget {
  const AiDocsVaultView({super.key});

  @override
  State<AiDocsVaultView> createState() => _AiDocsVaultViewState();
}

class _AiDocsVaultViewState extends State<AiDocsVaultView> {
  bool _showVault = false;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: const BoxDecoration(
            color: AppColors.paper,
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: PixelSegmented<bool>(
            selected: _showVault,
            activeColor: AppColors.warning,
            onChanged: (v) => setState(() => _showVault = v),
            options: const [(false, 'Asisten AI'), (true, 'Brankas Dokumen')],
          ),
        ),
        Expanded(
          child: _showVault ? const _VaultPanel() : const _AssistantPanel(),
        ),
      ],
    );
  }
}

// =========================================================================
// Asisten AI
// =========================================================================

class _AssistantPanel extends StatefulWidget {
  const _AssistantPanel();

  @override
  State<_AssistantPanel> createState() => _AssistantPanelState();
}

class _AssistantPanelState extends State<_AssistantPanel> {
  final _input = TextEditingController();

  static const _suggestions = [
    'Divisi mana yang progresnya paling rendah?',
    'Tugas apa yang terlambat?',
    'Berapa sisa anggaran saat ini?',
    'Bagaimana status rundown?',
  ];

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _ask(AiemControllers c, String text) {
    if (text.trim().isEmpty) return;
    c.ai.ask(text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final thread = c.ai.thread(project.id);
        final loading = c.ai.isLoading;

        return Column(
          children: [
            Expanded(
              child: ListView(
                reverse: false,
                padding: const EdgeInsets.fromLTRB(AppSpace.screen, 16, AppSpace.screen, 16),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: AppColors.heroGradient,
                        borderRadius:
                            BorderRadius.circular(AppTheme.radiusHero),
                        boxShadow: AppTheme.softShadow(AppColors.primary),
                      ),
                      child: Stack(
                        children: [
                          const Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: CardWaveAccent(height: 80),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(
                                    Iconsax.magic_star_copy,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Asisten AIEM',
                                        style: AppText.heading(
                                          size: 16,
                                          color: AppColors.white,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Terhubung ke Backend AI Gateway sesuai hak akses peran Anda. '
                                        'Keputusan akhir tetap di tangan panitia.',
                                        style: TextStyle(
                                          fontFamily: AppFonts.body,
                                          color: Colors.white
                                              .withValues(alpha: 0.88),
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  PixelTag(
                    label: c.auth.isBackendConnected
                        ? 'Backend AI Gateway terhubung${c.ai.lastProviderUsed != null ? " (${c.ai.lastProviderUsed})" : ""}'
                        : (ApiConfig.isAiGatewayConfigured
                            ? 'AI Gateway siap (menunggu sesi backend)'
                            : 'Mode lokal • AI Gateway offline'),
                    color: c.auth.isBackendConnected
                        ? AppColors.teal
                        : AppColors.muted,
                    icon: Iconsax.cpu_copy,
                  ),
                  const SizedBox(height: 14),
                  if (thread.isEmpty) ...[
                    const Center(
                      child: AiemMascot(pose: MascotPose.berpikir, height: 132),
                    ),
                    const SizedBox(height: 10),
                    MonoKicker('Coba tanyakan'),
                    const SizedBox(height: 8),
                    ..._suggestions.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PixelCard(
                          onTap: () => _ask(c, s),
                          semanticLabel: s,
                          surface: ClaySurface.flat,
                          borderRadius: BorderRadius.circular(14),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              const Icon(Iconsax.message_question_copy, size: 18, color: AppColors.primary),
                              const SizedBox(width: 10),
                              Expanded(child: Text(s, style: AppText.body)),
                              const Icon(Iconsax.arrow_right_3_copy, size: 16, color: AppColors.subtle),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  ...thread.map((m) => _AiBubble(message: m)),
                  if (loading)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(
                        children: [
                          const AiemMascotLoading(
                            size: 56,
                            semanticLabel: 'AI menyusun jawaban',
                          ),
                          const SizedBox(width: 4),
                          MonoKicker('AI menyusun jawaban…'),
                        ],
                      ),
                    ),
                  if (thread.isNotEmpty && !loading)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => c.ai.clearThread(project.id),
                        icon: const Icon(Iconsax.refresh_copy, size: 16),
                        label: const Text('Mulai percakapan baru'),
                      ),
                    ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 6, 14, 92),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.line),
                    boxShadow: AppTheme.flatShadow,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          enabled: !loading,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (v) => _ask(c, v),
                          decoration: const InputDecoration(
                            hintText: 'Tanya tentang proyek ini…',
                            filled: false,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Material(
                        color: loading ? AppColors.surfaceMuted : AppColors.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: loading ? null : () => _ask(c, _input.text),
                          child: SizedBox(
                            width: 42,
                            height: 42,
                            child: Icon(
                              Iconsax.magic_star_copy,
                              size: 19,
                              color: loading ? AppColors.subtle : AppColors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AiBubble extends StatelessWidget {
  final AiChatMessage message;

  const _AiBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    final mine = message.fromUser;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.85),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PixelCard(
            color: mine ? AppColors.primarySoft : AppColors.white,
            shadow: 2,
            shadowColor: mine ? AppColors.primary : AppColors.warning,
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!mine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Iconsax.magic_star_copy, size: 12, color: AppColors.warningDeep),
                        const SizedBox(width: 4),
                        MonoKicker('AIEM AI', size: 9.5, color: AppColors.ink),
                        if (message.isFallback) ...[
                          const SizedBox(width: 6),
                          const PixelTag(label: 'Fallback lokal', color: AppColors.muted),
                        ],
                      ],
                    ),
                  ),
                Text(message.text, style: AppText.body.copyWith(fontSize: 13.5, height: 1.4)),
                if (message.sources.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: message.sources
                        .map((s) => PixelTag(label: s, color: AppColors.primary, icon: Iconsax.data_copy))
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =========================================================================
// Brankas Dokumen
// =========================================================================

class _VaultPanel extends StatefulWidget {
  const _VaultPanel();

  @override
  State<_VaultPanel> createState() => _VaultPanelState();
}

class _VaultPanelState extends State<_VaultPanel> {
  String _query = '';
  DocumentCategory? _category;

  static Color accessColor(DocumentAccess access) {
    switch (access) {
      case DocumentAccess.allCommittee:
        return AppColors.success;
      case DocumentAccess.coordinators:
        return AppColors.primary;
      case DocumentAccess.divisionOnly:
        return AppColors.warning;
      case DocumentAccess.restricted:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final all = c.comms.visibleDocuments(project.id);
        final hidden = c.comms.hiddenDocumentCount(project.id);
        final q = _query.toLowerCase();
        final docs = all.where((d) {
          if (_category != null && d.category != _category) return false;
          if (q.isEmpty) return true;
          return d.title.toLowerCase().contains(q) ||
              d.divisionName.toLowerCase().contains(q);
        }).toList();
        final pendingLetters = c.comms
            .letters(project.id)
            .where((l) =>
                l.status == LetterStatus.requested || l.status == LetterStatus.drafted)
            .length;

        return ListView(
          padding: AppSpace.page,
          children: [
            PixelSectionHeader(
              kicker: '${all.length} dokumen dapat diakses',
              title: 'Brankas Dokumen',
              icon: Iconsax.archive_book_copy,
              color: AppColors.warningDeep,
              trailing: PixelButton(
                label: 'Unggah',
                icon: Iconsax.document_upload_copy,
                compact: true,
                onPressed: () => _showUploadSheet(context),
              ),
            ),
            PixelCard(
              onTap: () => pushAiemPage<void>(context, (_) => const LettersPage()),
              semanticLabel: 'Persuratan',
              shadow: 3,
              child: Row(
                children: [
                  const PixelIconBox(icon: Iconsax.sms_copy, color: AppColors.primary, size: 34),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Persuratan', style: AppText.title.copyWith(fontSize: 14)),
                        Text('Permintaan → draf Sekretaris → pengesahan Ketua',
                            style: AppText.caption.copyWith(fontSize: 11.5)),
                      ],
                    ),
                  ),
                  if (pendingLetters > 0)
                    PixelTag(label: '$pendingLetters proses', color: AppColors.warning),
                  const SizedBox(width: 4),
                  const Icon(Iconsax.arrow_right_3_copy, color: AppColors.ink),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Cari judul atau divisi…',
                prefixIcon: Icon(Iconsax.search_normal_1_copy, size: 18),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('Semua', _category == null, () => setState(() => _category = null)),
                  ...DocumentCategory.values.map(
                    (cat) => _filterChip(cat.label, _category == cat,
                        () => setState(() => _category = cat)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (hidden > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PixelTag(
                  label: '$hidden dokumen disembunyikan sesuai hak akses',
                  color: AppColors.muted,
                  icon: Iconsax.lock_copy,
                ),
              ),
            if (docs.isEmpty)
              const EmptyStateBox(
                mascot: MascotPose.bingung,
                icon: Iconsax.document_text_copy,
                title: 'Tidak ada dokumen',
                message: 'Ubah kata kunci atau filter kategori.',
              )
            else
              ...docs.map(
                (d) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: PixelCard(
                    shadow: 2,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.paperDeep,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(d.fileType, style: AppText.pixel(size: 10)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(d.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.title.copyWith(fontSize: 13.5)),
                              const SizedBox(height: 3),
                              DivisionLabel(name: d.divisionName),
                              const SizedBox(height: 2),
                              Text(
                                '${d.uploadedBy} • ${Fmt.dateShort(d.uploadedAt)} • ${d.sizeLabel}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppText.caption.copyWith(fontSize: 11),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 5,
                                runSpacing: 5,
                                children: [
                                  PixelTag(label: d.category.label),
                                  PixelTag(
                                    label: d.access.label,
                                    color: accessColor(d.access),
                                    icon: d.access == DocumentAccess.restricted
                                        ? Iconsax.lock_copy
                                        : null,
                                  ),
                                  if (d.isApproved)
                                    const PixelTag(
                                      label: 'Disahkan',
                                      color: AppColors.success,
                                      icon: Iconsax.tick_square_copy,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _filterChip(String label, bool active, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Semantics(
        button: true,
        selected: active,
        child: Material(
          color: active ? AppColors.navy : AppColors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            side: BorderSide(color: active ? AppColors.navy : AppColors.line),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusControl),
            ),
            child: Container(
              constraints: const BoxConstraints(minHeight: 40),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.white : AppColors.muted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showUploadSheet(BuildContext context) {
    showPixelSheet<void>(
      context,
      kicker: 'Brankas Dokumen',
      title: 'Unggah Dokumen',
      color: AppColors.warning,
      builder: (_) => const _UploadForm(),
    );
  }
}

class _UploadForm extends StatefulWidget {
  const _UploadForm();

  @override
  State<_UploadForm> createState() => _UploadFormState();
}

class _UploadFormState extends State<_UploadForm> {
  final _title = TextEditingController();
  DocumentCategory _category = DocumentCategory.lainnya;
  DocumentAccess _access = DocumentAccess.divisionOnly;
  String _type = 'ZIP';

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _title,
          decoration: const InputDecoration(labelText: 'Judul dokumen *'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<DocumentCategory>(
          icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'Kategori'),
          items: DocumentCategory.values
              .map((cat) => DropdownMenuItem(value: cat, child: Text(cat.label)))
              .toList(),
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<DocumentAccess>(
          icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
          initialValue: _access,
          decoration: const InputDecoration(labelText: 'Hak akses'),
          items: DocumentAccess.values
              .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
              .toList(),
          onChanged: (v) => setState(() => _access = v ?? _access),
        ),
        const SizedBox(height: 12),
        MonoKicker('Jenis berkas'),
        const SizedBox(height: 8),
        PixelSegmented<String>(
          selected: _type,
          onChanged: (v) => setState(() => _type = v),
          options: const [('ZIP', 'ZIP'), ('PDF', 'PDF'), ('DOCX', 'DOCX'), ('XLSX', 'XLSX'), ('PPTX', 'PPTX'), ('PNG', 'PNG'), ('JPG', 'JPG'), ('SVG', 'SVG')], // added more filetypes to remove demo discrepancy -H
        ),
        const SizedBox(height: 8),
        Text(
          'Berkas dipilih lewat System File Picker dan disimpan ke Supabase Storage '
          'setelah backend terhubung.',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        PixelButton(
          label: 'Unggah ke Brankas',
          icon: Iconsax.document_upload_copy,
          expand: true,
          onPressed: () {
            if (_title.text.trim().isEmpty) {
              showPixelSnack(context, 'Judul dokumen wajib diisi.');
              return;
            }
            c.comms.uploadDocument(
              title: _title.text,
              category: _category,
              access: _access,
              fileType: _type,
            );
            showPixelSnack(
              context,
              'Dokumen tersimpan di Brankas.',
              mascot: MascotPose.merayakan,
            );
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
