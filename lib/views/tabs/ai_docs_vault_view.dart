import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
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
    Theme.of(context);
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          decoration: BoxDecoration(
            color: AppColors.adaptivePaper,
            border: Border(bottom: BorderSide(color: AppColors.adaptiveLine)),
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
                                const AiemMascotFloating(
                                  pose: MascotPose.berpikir,
                                  height: 68,
                                  floatDistance: 2.5,
                                ),
                                const SizedBox(width: 10),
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
                                        'SatarVen AI terhubung langsung ke Backend AI Gateway '
                                        'khusus untuk operasional proyek AIEM aktif Anda.',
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
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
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
                      if (c.auth.isBackendConnected)
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            await c.ai.loadHistory(project.id);
                            if (context.mounted) {
                              showPixelSnack(
                                context,
                                'Riwayat percakapan SatarVen disinkronkan.',
                                mascot: MascotPose.merayakan,
                              );
                            }
                          },
                          child: PixelTag(
                            label: 'Riwayat (${(thread.length / 2).ceil()})',
                            color: AppColors.primary,
                            icon: Iconsax.clock_copy,
                          ),
                        ),
                    ],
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
                    color: AppColors.adaptiveCard,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.adaptiveLine),
                    boxShadow: AppColors.darkMode ? null : AppTheme.flatShadow,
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
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AiemMascotAvatar(
                          pose: MascotPose.berpikir,
                          size: 24,
                        ),
                        const SizedBox(width: 6),
                        MonoKicker('SatarVen · AIEM AI', size: 9.5, color: AppColors.ink),
                        if (message.isFallback) ...[
                          const SizedBox(width: 6),
                          const PixelTag(label: 'Failover AI', color: AppColors.teal),
                        ],
                      ],
                    ),
                  ),
                if (mine)
                  Text(
                    message.text,
                    style: AppText.body.copyWith(fontSize: 13.5, height: 1.45),
                  )
                else
                  _FormattedAiText(raw: message.text),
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

/// Merender jawaban teks SatarVen AI agar selalu bersih dan rapi di layar mobile:
/// mendukung judul, poin bullet, daftar bernomor, teks tebal (**bold**),
/// serta membersihkan tag <br> atau tabel Markdown mentah jika muncul.
class _FormattedAiText extends StatelessWidget {
  final String raw;

  const _FormattedAiText({required this.raw});

  List<InlineSpan> _parseInline(String text, TextStyle base) {
    final spans = <InlineSpan>[];
    final reg = RegExp(r'\*\*(.+?)\*\*');
    int last = 0;
    for (final m in reg.allMatches(text)) {
      if (m.start > last) {
        spans.add(TextSpan(text: text.substring(last, m.start), style: base));
      }
      spans.add(
        TextSpan(
          text: m.group(1),
          style: base.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.adaptiveInk,
          ),
        ),
      );
      last = m.end;
    }
    if (last < text.length) {
      spans.add(TextSpan(text: text.substring(last), style: base));
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    final normalized = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll('\r\n', '\n')
        .trim();

    final baseStyle = AppText.body.copyWith(fontSize: 13.5, height: 1.48);
    final lines = normalized.split('\n');
    final widgets = <Widget>[];

    for (final rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        if (widgets.isNotEmpty) widgets.add(const SizedBox(height: 6));
        continue;
      }
      // Lewati garis pemisah tabel markdown |---|---|
      if (RegExp(r'^\|?[\s\-:]+\|[\s\-:|]+$').hasMatch(line)) {
        continue;
      }

      // Konversi baris tabel "| Kunci | Nilai |" menjadi bullet rapi
      if (line.startsWith('|') && line.endsWith('|')) {
        final cells = line
            .substring(1, line.length - 1)
            .split('|')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (cells.isEmpty) continue;
        final lowerFirst = cells.first.toLowerCase();
        if (lowerFirst == 'item' || lowerFirst == 'kolom' || lowerFirst == 'aspek') {
          continue;
        }
        final formatted = cells.length >= 2
            ? '**${cells.first.replaceAll('**', '')}:** ${cells.sublist(1).join(' — ')}'
            : cells.first;
        widgets.add(_buildBullet(formatted, baseStyle));
        continue;
      }

      // Heading (# / ## / ###)
      final headingMatch = RegExp(r'^#{1,4}\s+(.+)$').firstMatch(line);
      if (headingMatch != null) {
        widgets.add(
          Padding(
            padding: EdgeInsets.only(top: widgets.isEmpty ? 0 : 8, bottom: 4),
            child: Text(
              headingMatch.group(1)!.replaceAll('**', ''),
              style: AppText.title.copyWith(
                fontSize: 14.5,
                color: AppColors.adaptiveInk,
              ),
            ),
          ),
        );
        continue;
      }

      // Bullet point (•, -, *)
      final bulletMatch = RegExp(r'^[•\-\*]\s+(.+)$').firstMatch(line);
      if (bulletMatch != null) {
        widgets.add(_buildBullet(bulletMatch.group(1)!, baseStyle));
        continue;
      }

      // Daftar bernomor (1. ...)
      final numMatch = RegExp(r'^(\d+\.)\s+(.+)$').firstMatch(line);
      if (numMatch != null) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    numMatch.group(1)!,
                    style: baseStyle.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      children: _parseInline(numMatch.group(2)!, baseStyle),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        continue;
      }

      // Paragraf biasa dengan dukungan **bold**
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: RichText(
            text: TextSpan(children: _parseInline(line, baseStyle)),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  Widget _buildBullet(String content, TextStyle baseStyle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7, right: 8, left: 2),
            child: Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          Expanded(
            child: RichText(
              text: TextSpan(children: _parseInline(content, baseStyle)),
            ),
          ),
        ],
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
                  Icon(Iconsax.arrow_right_3_copy, color: AppColors.adaptiveInk),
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
                    onTap: c.auth.isBackendConnected
                        ? () async {
                            try {
                              showPixelSnack(
                                context,
                                'Mengunduh "${d.title}"…',
                              );
                              final file =
                                  await c.comms.downloadDocumentFile(d);
                              if (!context.mounted) return;
                              showPixelSnack(
                                context,
                                'Tersimpan di ${file.path}',
                                mascot: MascotPose.merayakan,
                              );
                              await OpenFilex.open(file.path);
                            } catch (e) {
                              if (!context.mounted) return;
                              showPixelSnack(
                                context,
                                e.toString().replaceFirst('Exception: ', ''),
                                mascot: MascotPose.sedih,
                              );
                            }
                          }
                        : null,
                    semanticLabel: 'Unduh ${d.title}',
                    shadow: 2,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveSurface,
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
  String? _pickedName;
  Uint8List? _pickedBytes;
  bool _uploading = false;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }

  Future<void> _pickFile() async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const [
          'pdf',
          'docx',
          'xlsx',
          'csv',
          'pptx',
          'png',
          'jpg',
          'jpeg',
          'webp',
          'svg',
          'zip',
        ],
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedName = picked.name;
        _pickedBytes = bytes;
        if (_title.text.trim().isEmpty) {
          _title.text = picked.name;
        }
      });
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        'Gagal memilih berkas: $e',
        mascot: MascotPose.sedih,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AiemScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _title,
          enabled: !_uploading,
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
          onChanged: _uploading
              ? null
              : (v) => setState(() => _category = v ?? _category),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<DocumentAccess>(
          icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
          initialValue: _access,
          decoration: const InputDecoration(labelText: 'Hak akses'),
          items: DocumentAccess.values
              .map((a) => DropdownMenuItem(value: a, child: Text(a.label)))
              .toList(),
          onChanged: _uploading
              ? null
              : (v) => setState(() => _access = v ?? _access),
        ),
        const SizedBox(height: 12),
        PixelButton(
          label: _pickedName == null
              ? 'Pilih Berkas dari Perangkat *'
              : 'Ganti Berkas',
          icon: Iconsax.folder_open_copy,
          variant: PixelButtonVariant.secondary,
          expand: true,
          onPressed: _uploading ? null : _pickFile,
        ),
        if (_pickedName != null && _pickedBytes != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Iconsax.document_text_copy,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$_pickedName (${_formatSize(_pickedBytes!.length)})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          const SizedBox(height: 6),
          Text(
            'Format didukung: PDF, DOCX, XLSX, CSV, PPTX, PNG, JPG, SVG, ZIP (maks. 10 MB).',
            style: AppText.caption,
          ),
        ],
        const SizedBox(height: 16),
        PixelButton(
          label: _uploading ? 'Mengunggah…' : 'Unggah ke Brankas',
          icon: Iconsax.document_upload_copy,
          expand: true,
          onPressed: _uploading
              ? null
              : () async {
                  if (_title.text.trim().isEmpty) {
                    showPixelSnack(context, 'Judul dokumen wajib diisi.');
                    return;
                  }
                  if (c.auth.isBackendConnected &&
                      (_pickedBytes == null || _pickedName == null)) {
                    showPixelSnack(
                      context,
                      'Pilih berkas fisik dari perangkat terlebih dahulu.',
                      mascot: MascotPose.bingung,
                    );
                    return;
                  }
                  setState(() => _uploading = true);
                  try {
                    if (_pickedBytes != null && _pickedName != null) {
                      await c.comms.uploadPhysicalDocument(
                        title: _title.text.trim(),
                        category: _category,
                        access: _access,
                        filename: _pickedName!,
                        bytes: _pickedBytes!,
                      );
                    } else {
                      c.comms.uploadDocument(
                        title: _title.text.trim(),
                        category: _category,
                        access: _access,
                        fileType: 'PDF',
                      );
                    }
                    if (!context.mounted) return;
                    showPixelSnack(
                      context,
                      'Dokumen berhasil diunggah ke Brankas!',
                      mascot: MascotPose.merayakan,
                    );
                    Navigator.of(context).pop();
                  } catch (e) {
                    if (!context.mounted) return;
                    showPixelSnack(
                      context,
                      e.toString().replaceFirst('Exception: ', ''),
                      mascot: MascotPose.sedih,
                    );
                  } finally {
                    if (mounted) setState(() => _uploading = false);
                  }
                },
        ),
      ],
    );
  }
}
