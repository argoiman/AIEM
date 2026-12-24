import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/views/modules/ai_letter_generator_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Alur persuratan: divisi meminta → Sekretaris membuat draf →
/// Ketua mengesahkan → surat otomatis masuk Brankas Dokumen.
class LettersPage extends StatelessWidget {
  const LettersPage({super.key});

  static Color statusColor(LetterStatus s) {
    switch (s) {
      case LetterStatus.requested:
        return AppColors.warning;
      case LetterStatus.drafted:
        return AppColors.primary;
      case LetterStatus.approved:
        return AppColors.success;
      case LetterStatus.revision:
        return AppColors.danger;
      case LetterStatus.rejected:
        return AppColors.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final letters = c.comms.letters(project.id);
        final canDraft = c.comms.canDraftLetters;
        final canApprove = c.comms.canApproveLetters;

        return PixelPageScaffold(
          kicker: project.name,
          title: 'Persuratan',
          accent: AppColors.primary,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              const AiemMascotSpotlightCard(
                pose: MascotPose.membawaMap,
                badge: 'SatarVen · Sekretariat',
                title: 'Alur Persuratan Resmi',
                subtitle:
                    'Ajukan surat, susun draf sekretaris, dan sahkan langsung ke Brankas Dokumen.',
                accent: AppColors.primary,
                mascotHeight: 74,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Buat Surat AI',
                      icon: Iconsax.magicpen_copy,
                      expand: true,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const AiLetterGeneratorPage(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PixelButton(
                      label: 'Minta Surat',
                      icon: Iconsax.sms_copy,
                      variant: PixelButtonVariant.secondary,
                      expand: true,
                      onPressed: () => UniversalActionModal.show(
                        context,
                        initialType: UniversalRequestType.letterRequest,
                        allowTypeSwitch: false,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final (i, step) in const [
                    'Diminta',
                    'Draf Sekretaris',
                    'Sah Ketua',
                    'Brankas',
                  ].indexed)
                    PixelTag(label: '0${i + 1} $step', color: AppColors.accentAt(i)),
                ],
              ),
              const SizedBox(height: 16),
              if (letters.isEmpty)
                const EmptyStateBox(
                  mascot: MascotPose.membawaMap,
                  icon: Iconsax.directbox_send_copy,
                  title: 'Belum ada surat',
                  message: 'Ajukan permintaan surat peminjaman, undangan, atau perizinan.',
                )
              else
                ...letters.map((l) {
                  final actions = <Widget>[
                    if (canDraft &&
                        (l.status == LetterStatus.requested ||
                            l.status == LetterStatus.revision))
                      PixelButton(
                        label: 'Draf Selesai',
                        compact: true,
                        onPressed: () =>
                            c.comms.setLetterStatus(l.id, LetterStatus.drafted),
                      ),
                    if (canApprove && l.status == LetterStatus.drafted) ...[
                      PixelButton(
                        label: 'Sahkan',
                        compact: true,
                        variant: PixelButtonVariant.success,
                        onPressed: () =>
                            c.comms.setLetterStatus(l.id, LetterStatus.approved),
                      ),
                      PixelButton(
                        label: 'Revisi',
                        compact: true,
                        variant: PixelButtonVariant.secondary,
                        onPressed: () =>
                            c.comms.setLetterStatus(l.id, LetterStatus.revision),
                      ),
                    ],
                    if (canApprove &&
                        l.status != LetterStatus.approved &&
                        l.status != LetterStatus.rejected)
                      PixelButton(
                        label: 'Tolak',
                        compact: true,
                        variant: PixelButtonVariant.secondary,
                        onPressed: () =>
                            c.comms.setLetterStatus(l.id, LetterStatus.rejected),
                      ),
                  ];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: PixelCard(
                      shadow: 2,
                      shadowColor: statusColor(l.status),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: DivisionLabel(name: l.divisionName, trailing: l.requestedBy),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: PixelTag(label: l.status.label, color: statusColor(l.status)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(l.title, style: AppText.title.copyWith(fontSize: 13.5)),
                          Text('Kepada: ${l.recipient}', style: AppText.caption),
                          if (l.purpose.isNotEmpty)
                            Text(l.purpose, style: AppText.caption.copyWith(fontSize: 11.5)),
                          const SizedBox(height: 4),
                          Text(
                            'Dibutuhkan ${Fmt.dateShort(l.neededBy)} (${Fmt.dueLabel(l.neededBy)})',
                            style: AppText.mono(size: 9.5, letterSpacing: 0.3),
                          ),
                          if (actions.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: actions),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }
}
