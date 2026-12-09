import 'package:flutter/material.dart';
import 'package:aiem/config/api_config.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/modules/letters_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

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
            activeColor: AppColors.yellow,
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                children: [
                  PixelCard(
                    color: AppColors.ink,
                    shadowColor: AppColors.yellow,
                    child: Row(
                      children: [
                        const PixelIconBox(
                          icon: Icons.auto_awesome,
                          color: AppColors.yellow,
                          iconColor: AppColors.ink,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('ASISTEN AIEM',
                                  style: AppText.pixel(size: 15, color: AppColors.white)),
                              const SizedBox(height: 3),
                              Text(
                                'Menjawab dari data proyek yang boleh Anda akses. '
                                'AI memberi saran — keputusan tetap di tangan panitia.',
                                style: const TextStyle(color: AppColors.line, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  PixelTag(
                    label: ApiConfig.isAiGatewayConfigured
                        ? 'AI Gateway terhubung'
                        : 'Mode lokal • AI Gateway belum dikonfigurasi',
                    color: ApiConfig.isAiGatewayConfigured
                        ? AppColors.green
                        : AppColors.muted,
                    icon: Icons.hub_outlined,
                  ),
                  const SizedBox(height: 14),
                  if (thread.isEmpty) ...[
                    MonoKicker('Coba tanyakan'),
                    const SizedBox(height: 8),
                    ..._suggestions.map(
                      (s) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PixelCard(
                          onTap: () => _ask(c, s),
                          semanticLabel: s,
                          shadow: 2,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Row(
                            children: [
                              const Icon(Icons.north_east, size: 14, color: AppColors.blue),
                              const SizedBox(width: 8),
                              Expanded(child: Text(s, style: AppText.body.copyWith(fontSize: 13))),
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
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 8),
                          MonoKicker('AI menyusun jawaban…'),
                        ],
                      ),
                    ),
                  if (thread.isNotEmpty && !loading)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: () => c.ai.clearThread(project.id),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Mulai percakapan baru'),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              decoration: const BoxDecoration(
                color: AppColors.paper,
                border: Border(top: AppTheme.inkBorder),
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
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PixelButton(
                    label: 'Tanya',
                    icon: Icons.auto_awesome,
                    compact: true,
                    variant: PixelButtonVariant.dark,
                    onPressed: loading ? null : () => _ask(c, _input.text),
                  ),
                ],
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
            color: mine ? AppColors.blueSoft : AppColors.white,
            shadow: 2,
            shadowColor: mine ? AppColors.blue : AppColors.yellow,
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
                        const Icon(Icons.auto_awesome, size: 12, color: AppColors.yellowDeep),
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
                        .map((s) => PixelTag(label: s, color: AppColors.blue, icon: Icons.dataset_outlined))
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
        return AppColors.green;
      case DocumentAccess.coordinators:
        return AppColors.blue;
      case DocumentAccess.divisionOnly:
        return AppColors.yellow;
      case DocumentAccess.restricted:
        return AppColors.red;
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            PixelSectionHeader(
              kicker: '${all.length} dokumen dapat diakses',
              title: 'Brankas Dokumen',
              icon: Icons.inventory_2_outlined,
              color: AppColors.yellowDeep,
              trailing: PixelButton(
                label: 'Unggah',
                icon: Icons.upload_file,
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
                  const PixelIconBox(icon: Icons.mail_outline, color: AppColors.blue, size: 34),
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
                    PixelTag(label: '$pendingLetters proses', color: AppColors.yellow, filled: true),
                  const SizedBox(width: 4),
                  const Icon(Icons.chevron_right, color: AppColors.ink),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Cari judul atau divisi…',
                prefixIcon: Icon(Icons.search, size: 18),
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
                  icon: Icons.lock_outline,
                ),
              ),
            if (docs.isEmpty)
              const EmptyStateBox(
                icon: Icons.find_in_page_outlined,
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
                            border: Border.all(color: AppColors.ink, width: 1.2),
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
                              Text(
                                '${d.divisionName} • ${d.uploadedBy} • ${Fmt.dateShort(d.uploadedAt)} • ${d.sizeLabel}',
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
                                        ? Icons.lock_outline
                                        : null,
                                  ),
                                  if (d.isApproved)
                                    const PixelTag(
                                      label: 'Disahkan',
                                      color: AppColors.green,
                                      icon: Icons.verified_outlined,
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
      padding: const EdgeInsets.only(right: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: active ? AppColors.ink : AppColors.white,
            border: Border.all(color: active ? AppColors.ink : AppColors.line, width: 1.2),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: active ? AppColors.white : AppColors.muted,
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
      color: AppColors.yellow,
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
  String _type = 'PDF';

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
          decoration: const InputDecoration(labelText: 'JUDUL DOKUMEN *'),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<DocumentCategory>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'KATEGORI'),
          items: DocumentCategory.values
              .map((cat) => DropdownMenuItem(value: cat, child: Text(cat.label)))
              .toList(),
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<DocumentAccess>(
          initialValue: _access,
          decoration: const InputDecoration(labelText: 'HAK AKSES'),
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
          options: const [('PDF', 'PDF'), ('DOCX', 'DOCX'), ('XLSX', 'XLSX'), ('JPG', 'JPG')],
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
          icon: Icons.upload_file,
          expand: true,
          variant: PixelButtonVariant.success,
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
            showPixelSnack(context, 'Dokumen tersimpan di Brankas.');
            Navigator.of(context).pop();
          },
        ),
      ],
    );
  }
}
