import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/pubdok_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/views/widgets/mascot.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

enum _PubdokTab { design, shots, calendar, captions }

/// Modul Publikasi & Dokumentasi (README Bagian 16).
class PubdokPage extends StatefulWidget {
  const PubdokPage({super.key});

  @override
  State<PubdokPage> createState() => _PubdokPageState();
}

class _PubdokPageState extends State<PubdokPage> {
  _PubdokTab _tab = _PubdokTab.design;

  static Color designColor(DesignRequestStatus s) {
    switch (s) {
      case DesignRequestStatus.queued:
        return AppColors.muted;
      case DesignRequestStatus.inProgress:
        return AppColors.primary;
      case DesignRequestStatus.waitingRevision:
        return AppColors.warning;
      case DesignRequestStatus.done:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        return PixelPageScaffold(
          kicker: project.name,
          title: 'Publikasi & Dokumentasi',
          accent: AppColors.danger,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              const AiemMascotSpotlightCard(
                pose: MascotPose.membawaKamera,
                badge: 'Bintang · Pubdok',
                title: 'Studio Kreatif & Dokumentasi',
                subtitle:
                    'Kelola antrean desain, shot-list hari-H, kalender konten, dan caption AI.',
                accent: AppColors.danger,
                mascotHeight: 74,
              ),
              const SizedBox(height: 14),
              PixelSegmented<_PubdokTab>(
                selected: _tab,
                activeColor: AppColors.danger,
                onChanged: (t) => setState(() => _tab = t),
                options: const [
                  (_PubdokTab.design, 'Antrean Desain'),
                  (_PubdokTab.shots, 'Shot-list'),
                  (_PubdokTab.calendar, 'Kalender'),
                  (_PubdokTab.captions, 'Caption AI'),
                ],
              ),
              if (!c.pubdok.canManage) ...[
                const SizedBox(height: 10),
                const PixelTag(
                  label: 'Mode lihat • dikelola divisi Pubdok',
                  color: AppColors.muted,
                  icon: Iconsax.eye_copy,
                ),
              ],
              const SizedBox(height: 16),
              ...switch (_tab) {
                _PubdokTab.design => _design(context, c, project.id),
                _PubdokTab.shots => _shots(context, c, project.id),
                _PubdokTab.calendar => _calendar(context, c, project.id),
                _PubdokTab.captions => _captions(context, c, project.id),
              },
            ],
          ),
        );
      },
    );
  }

  List<Widget> _design(BuildContext context, AiemControllers c, String projectId) {
    final requests = c.pubdok.designRequests(projectId);
    final canManage = c.pubdok.canManage;
    return [
      PixelButton(
        label: 'Request Desain',
        icon: Iconsax.brush_2_copy,
        expand: true,
        onPressed: () => UniversalActionModal.show(
          context,
          initialType: UniversalRequestType.designRequest,
          allowTypeSwitch: false,
        ),
      ),
      const SizedBox(height: 14),
      if (requests.isEmpty)
        const EmptyStateBox(
          mascot: MascotPose.membawaKamera,
          icon: Iconsax.color_swatch_copy,
          title: 'Antrean kosong',
          message: 'Divisi lain dapat mengajukan poster, twibbon, atau sertifikat.',
        )
      else
        ...requests.map((r) {
          final next = r.status.next;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PixelCard(
              shadow: 2,
              shadowColor: r.status == DesignRequestStatus.done
                  ? AppColors.success
                  : AppColors.ink,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      PixelTag(label: r.type.label, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: MonoKicker(r.requesterDivision, size: 9.5),
                      ),
                      PixelTag(label: r.status.label, color: designColor(r.status)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(r.title, style: AppText.title.copyWith(fontSize: 13.5)),
                  if (r.brief.isNotEmpty)
                    Text(r.brief, style: AppText.caption.copyWith(fontSize: 11.5)),
                  const SizedBox(height: 4),
                  Text(
                    'Deadline ${Fmt.dateShort(r.deadline)} (${Fmt.dueLabel(r.deadline)}) • ${r.requesterName}',
                    style: AppText.mono(size: 9.5, letterSpacing: 0.3),
                  ),
                  if (r.resultLink != null) ...[
                    const SizedBox(height: 4),
                    Text('Hasil: ${r.resultLink}',
                        style: AppText.caption.copyWith(color: AppColors.primary)),
                  ],
                  if (canManage && (next != null || r.resultLink == null)) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (next != null)
                          Expanded(
                            child: PixelButton(
                              label: '→ ${next.label}',
                              compact: true,
                              expand: true,
                              onPressed: () => c.pubdok.advanceDesignStatus(r.id),
                            ),
                          ),
                        if (next != null) const SizedBox(width: 8),
                        PixelButton(
                          label: 'Tautan',
                          icon: Iconsax.link_21_copy,
                          compact: true,
                          variant: PixelButtonVariant.secondary,
                          onPressed: () async {
                            final link = await showPixelInputDialog(
                              context,
                              title: 'Tautan Hasil Desain',
                              label: 'URL Drive / Canva',
                              initial: r.resultLink ?? '',
                            );
                            if (link != null) c.pubdok.setDesignResult(r.id, link);
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
    ];
  }

  List<Widget> _shots(BuildContext context, AiemControllers c, String projectId) {
    final shots = c.pubdok.shotList(projectId);
    final done = shots.where((s) => s.isCaptured).length;
    final canManage = c.pubdok.canManage;
    return [
      Row(
        children: [
          Expanded(
            child: PixelProgressBar(
              value: shots.isEmpty ? 0 : done / shots.length,
              color: ProgressLevel.of(
                      shots.isEmpty ? 0 : done / shots.length * 100)
                  .color,
            ),
          ),
          const SizedBox(width: 10),
          Text('$done/${shots.length}', style: AppText.pixel(size: 13)),
        ],
      ),
      const SizedBox(height: 12),
      if (canManage)
        PixelButton(
          label: 'Tambah Momen',
          icon: Iconsax.camera_copy,
          compact: true,
          variant: PixelButtonVariant.secondary,
          onPressed: () async {
            final session = await showPixelInputDialog(
              context,
              title: 'Sesi',
              label: 'Nama sesi, contoh: Pembukaan',
              confirmLabel: 'Lanjut',
            );
            if (session == null || !context.mounted) return;
            final moment = await showPixelInputDialog(
              context,
              title: 'Momen',
              label: 'Contoh: Foto narasumber menerima plakat',
            );
            if (moment == null) return;
            c.pubdok.addShot(sessionTitle: session, moment: moment);
          },
        ),
      const SizedBox(height: 12),
      ...shots.map(
        (s) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PixelCard(
            shadow: 2,
            color: s.isCaptured ? AppColors.paperDeep : AppColors.white,
            padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
            child: Row(
              children: [
                Checkbox(
                  value: s.isCaptured,
                  onChanged: canManage ? (_) => c.pubdok.toggleShot(s.id) : null,
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MonoKicker(s.sessionTitle, size: 9),
                        Text(
                          s.moment,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: s.isCaptured ? AppColors.muted : AppColors.ink,
                            decoration: s.isCaptured ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (s.capturedBy != null)
                          Text('oleh ${s.capturedBy}', style: AppText.caption.copyWith(fontSize: 11)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _calendar(BuildContext context, AiemControllers c, String projectId) {
    final items = c.pubdok.schedule(projectId);
    final canManage = c.pubdok.canManage;
    return [
      Text(
        'Teaser → buka pendaftaran → pengingat H-1 → live report → pasca-acara. '
        'Tautan unggahan dicatat sebagai bukti publikasi.',
        style: AppText.caption,
      ),
      const SizedBox(height: 12),
      ...items.map(
        (p) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PixelCard(
            shadow: 2,
            shadowColor: p.isPublished ? AppColors.success : AppColors.ink,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 50,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: p.isPublished ? AppColors.success : AppColors.paperDeep,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(
                        '${p.scheduledAt.day}',
                        style: AppText.pixel(
                            size: 16,
                            color: p.isPublished ? AppColors.white : AppColors.ink),
                      ),
                      Text(
                        Fmt.dateShort(p.scheduledAt).split(' ').length > 1
                            ? Fmt.dateShort(p.scheduledAt).split(' ')[1]
                            : '',
                        style: AppText.mono(
                            size: 9,
                            color: p.isPublished ? AppColors.white : AppColors.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MonoKicker('${p.phase.label} • ${p.platform.label}', size: 9),
                      Text(p.title, style: AppText.title.copyWith(fontSize: 13)),
                      Text(
                        p.isPublished ? p.link! : 'Belum dipublikasikan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(
                          fontSize: 11,
                          color: p.isPublished ? AppColors.primary : AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canManage && !p.isPublished)
                  IconButton(
                    tooltip: 'Catat tautan publikasi',
                    icon: const Icon(Iconsax.link_21_copy, color: AppColors.ink),
                    onPressed: () async {
                      final link = await showPixelInputDialog(
                        context,
                        title: 'Tautan Publikasi',
                        label: 'URL unggahan',
                      );
                      if (link != null) c.pubdok.setPublishedLink(p.id, link);
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  List<Widget> _captions(BuildContext context, AiemControllers c, String projectId) {
    final drafts = c.pubdok.captions(projectId);
    final canManage = c.pubdok.canManage;
    final loading = c.ai.isLoading;
    return [
      PixelCard(
        color: AppColors.navy,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Draf caption dengan AI',
                style: AppText.pixel(size: 13, color: AppColors.white)),
            const SizedBox(height: 4),
            const Text(
              'AI hanya membuat draf. Tim Pubdok wajib meninjau dan menyetujui sebelum dipublikasikan.',
              style: TextStyle(color: AppColors.line, fontSize: 12),
            ),
            if (canManage) ...[
              const SizedBox(height: 12),
              PixelButton(
                label: loading ? 'Menyusun…' : 'Buat Draf Caption',
                icon: Iconsax.magic_star_copy,
                expand: true,
                onPressed: loading
                    ? null
                    : () async {
                        final purpose = await showPixelInputDialog(
                          context,
                          title: 'Tujuan Caption',
                          label: 'Contoh: teaser pendaftaran dibuka',
                          confirmLabel: 'Buat',
                        );
                        if (purpose != null) await c.ai.draftCaption(purpose);
                      },
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (drafts.isEmpty)
        const EmptyStateBox(
          mascot: MascotPose.megafon,
          icon: Iconsax.textalign_left_copy,
          title: 'Belum ada draf',
          message: 'Draf caption & rilis pers akan muncul di sini.',
        )
      else
        ...drafts.map(
          (d) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PixelCard(
              shadow: 2,
              shadowColor: d.approved ? AppColors.success : AppColors.warning,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: MonoKicker(d.purpose, size: 9.5)),
                      if (d.generatedByAi)
                        const PixelTag(label: 'Draf AI', color: AppColors.warning, icon: Iconsax.magic_star_copy),
                      const SizedBox(width: 5),
                      PixelTag(
                        label: d.approved ? 'Disetujui' : 'Perlu review',
                        color: d.approved ? AppColors.success : AppColors.muted,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(d.text, style: AppText.body.copyWith(fontSize: 13, height: 1.4)),
                  if (canManage && !d.approved) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        PixelButton(
                          label: 'Edit',
                          icon: Iconsax.edit_2_copy,
                          compact: true,
                          variant: PixelButtonVariant.secondary,
                          onPressed: () async {
                            final text = await showPixelInputDialog(
                              context,
                              title: 'Edit Caption',
                              label: 'Isi caption',
                              initial: d.text,
                            );
                            if (text != null) c.pubdok.updateCaption(d.id, text);
                          },
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: PixelButton(
                            label: 'Setujui',
                            icon: Iconsax.tick_circle_copy,
                            compact: true,
                            expand: true,
                            variant: PixelButtonVariant.success,
                            onPressed: () => c.pubdok.approveCaption(d.id),
                          ),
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
}
