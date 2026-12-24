import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/modules/ai_task_generator_page.dart';
import 'package:aiem/views/widgets/division_progress_card.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:aiem/views/widgets/task_widgets.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Tab 1 — Beranda (Command Center): Progress Dashboard proyek.
class HomeCommandView extends StatelessWidget {
  final ValueChanged<int> onNavigate;

  const HomeCommandView({super.key, required this.onNavigate});

  String _countdown(DateTime eventDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(eventDate.year, eventDate.month, eventDate.day);
    final diff = target.difference(today).inDays;
    if (diff > 0) return 'H-$diff';
    if (diff == 0) return 'HARI-H';
    return 'SELESAI';
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final auth = c.auth;
        final project = auth.activeProject!;
        final role = auth.effectiveRole;
        final myDivision = auth.effectiveDivision;
        final stats = auth.statsFor(project);
        final emergency = c.comms.activeEmergency(project.id);
        final now = DateTime.now();

        final scopeTasks = role.canViewAllProgress
            ? auth.tasksForProject(project.id)
            : (myDivision == null
                ? <TaskItem>[]
                : auth.tasksForDivision(project.id, myDivision.id));
        final attention = scopeTasks
            .where((t) => t.isOverdue(now) || t.isDueSoon(now))
            .toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
        final incoming = myDivision == null
            ? <TaskItem>[]
            : auth.incomingRequests(myDivision.id);

        final divisionsToShow = role == ProjectRole.anggotaDivisi
            ? project.divisions.where((d) => d.id == myDivision?.id).toList()
            : project.divisions;

        final live = c.rundown.liveSession(project.id);
        final next = c.rundown.nextSession(project.id);

        return ListView(
          padding: AppSpace.page,
          children: [
            if (emergency != null) ...[
              PixelCard(
                onTap: () => onNavigate(3),
                semanticLabel: 'Siaran darurat aktif',
                color: AppColors.danger,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Iconsax.danger_copy,
                        color: AppColors.white, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Siaran darurat aktif',
                              style: AppText.heading(size: 15, color: AppColors.white)),
                          const SizedBox(height: 4),
                          Text(
                            emergency.text,
                            style: const TextStyle(
                                color: AppColors.white, fontSize: 13, height: 1.35),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${emergency.senderName} • ${Fmt.relative(emergency.sentAt)}',
                            style: AppText.caption.copyWith(color: const Color(0xD9FFFFFF)),
                          ),
                        ],
                      ),
                    ),
                    if (c.comms.canResolveEmergency)
                      IconButton(
                        tooltip: 'Tandai sudah ditangani',
                        onPressed: () => c.comms.resolveEmergency(emergency.id),
                        icon: const Icon(Iconsax.tick_square_copy,
                            color: AppColors.white),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ---------------- Status acara ----------------
            _EventStatusCard(
              project: project,
              role: role,
              countdown: _countdown(project.eventDate),
              progress: stats.overallProgress,
            ),
            const SizedBox(height: 12),

            // ---------------- Sorotan Maskot SatarVen ----------------
            AiemMascotSpotlightCard(
              pose: stats.overdue > 0
                  ? MascotPose.megafon
                  : (stats.overallProgress >= 70
                      ? MascotPose.merayakan
                      : MascotPose.membawaMap),
              badge: 'SatarVen · Pendamping Proyek',
              title: stats.overdue > 0
                  ? 'Ada ${stats.overdue} tugas melewati deadline!'
                  : (stats.overallProgress >= 70
                      ? 'Mantap! Progres acara sudah ${stats.overallProgress.toStringAsFixed(0)}%'
                      : 'Yuk pantau progres ${project.name}'),
              subtitle: stats.overdue > 0
                  ? 'Ketuk untuk tanya SatarVen AI ringkasan prioritas hari ini.'
                  : '${stats.tasksDone} dari ${stats.tasksTotal} tugas selesai • Ketuk untuk buka Asisten AI SatarVen.',
              accent: stats.overdue > 0 ? AppColors.warning : AppColors.primary,
              mascotHeight: 80,
              onTap: () => onNavigate(4),
            ),
            if (role.canManageProject) ...[
              const SizedBox(height: 12),
              PixelButton(
                label: 'Generate Tugas Divisi dengan AI',
                icon: Iconsax.magic_star_copy,
                expand: true,
                onPressed: () => pushAiemPage<void>(
                  context,
                  (_) => const AiTaskGeneratorPage(),
                ),
              ),
            ],
            const SizedBox(height: 12),

            // ---------------- Kondisi hari ini ----------------
            _TodayStrip(
              items: [
                _TodayMetric(
                  value: '${stats.tasksDone}/${stats.tasksTotal}',
                  label: 'Tugas selesai',
                  icon: Iconsax.task_square_copy,
                ),
                _TodayMetric(
                  value: '${stats.overdue}',
                  label: 'Terlambat',
                  icon: Iconsax.warning_2_copy,
                  tone: stats.overdue > 0 ? AppColors.danger : null,
                ),
                _TodayMetric(
                  value: '${stats.dueSoon}',
                  label: 'Deadline ≤ 3 hari',
                  icon: Iconsax.clock_copy,
                  tone: stats.dueSoon > 0 ? AppColors.warning : null,
                ),
                _TodayMetric(
                  value: '${stats.pendingRequests}',
                  label: 'Permintaan divisi',
                  icon: Iconsax.arrow_swap_horizontal_copy,
                ),
              ],
            ),
            const SizedBox(height: AppSpace.xxl),

            // ---------------- Butuh perhatian ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress
                  ? 'Terlambat & deadline dekat di seluruh proyek'
                  : 'Terlambat & deadline dekat di divisi Anda',
              title: 'Butuh Perhatian',
              icon: Iconsax.notification_bing_copy,
              color: AppColors.danger,
              trailing: attention.isEmpty
                  ? null
                  : PixelTag(
                      label: '${attention.length} tugas',
                      color: AppColors.danger,
                    ),
            ),
            if (attention.isEmpty)
              const EmptyStateBox(
                mascot: MascotPose.merayakan,
                icon: Iconsax.tick_circle_copy,
                title: 'Semua aman',
                message: 'Tidak ada tugas terlambat atau mendekati deadline.',
              )
            else
              ...attention.take(5).map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: TaskTile(
                        task: task,
                        showDivision: role.canViewAllProgress,
                        divisionName: auth.divisionById(task.divisionId)?.name,
                        onToggle: (_) => auth.toggleTaskCompletion(task.id),
                        onTap: () => showTaskDetailSheet(context, task),
                      ),
                    ),
                  ),
            if (incoming.isNotEmpty) ...[
              const SizedBox(height: AppSpace.lg),
              PixelSectionHeader(
                kicker: 'Belum direspons divisi Anda',
                title: 'Permintaan Masuk',
                icon: Iconsax.import_1_copy,
                color: AppColors.warning,
                trailing: TextButton(
                  onPressed: () => onNavigate(1),
                  child: const Text('Lihat semua'),
                ),
              ),
              ...incoming.map(
                (task) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: TaskRequestCard(
                    task: task,
                    incoming: true,
                    canRespond: role.canManageDivisionTasks,
                  ),
                ),
              ),
            ],
            const SizedBox(height: AppSpace.lg),

            // ---------------- Rundown ----------------
            PixelSectionHeader(
              kicker: 'Rundown hari-H',
              title: live != null ? 'Sedang Berlangsung' : 'Sesi Berikutnya',
              icon: Iconsax.timer_1_copy,
              color: AppColors.primary,
              trailing: TextButton(
                onPressed: () => onNavigate(2),
                child: const Text('Buka rundown'),
              ),
            ),
            _RundownSummary(session: live ?? next, isLive: live != null),
            const SizedBox(height: AppSpace.xl),

            // ---------------- Pengajuan ----------------
            const PixelSectionHeader(
              kicker: 'Ajukan tanpa berpindah halaman',
              title: 'Pengajuan Cepat',
              icon: Iconsax.flash_1_copy,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
              child: Row(
                children: [
                  for (final type in UniversalRequestType.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: PixelButton(
                        label: type.label,
                        compact: true,
                        variant: PixelButtonVariant.secondary,
                        icon: _iconFor(type),
                        onPressed: () => UniversalActionModal.show(
                          context,
                          initialType: type,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpace.xl),

            // ---------------- Progres divisi ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress
                  ? 'Seluruh divisi • bar = tugas & deliverable selesai'
                  : (role == ProjectRole.anggotaDivisi
                      ? 'Ringkasan yang diizinkan'
                      : 'Progres proyek'),
              title: 'Progres Divisi',
              icon: Iconsax.chart_2_copy,
            ),
            PixelCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  for (var i = 0; i < divisionsToShow.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, indent: 16, endIndent: 16),
                    DivisionProgressCard(
                      division: divisionsToShow[i],
                      summary: auth.progressForDivision(divisionsToShow[i]),
                      index: project.divisions.indexOf(divisionsToShow[i]),
                      highlight: divisionsToShow[i].id == myDivision?.id,
                      asRow: true,
                      onTap: divisionsToShow[i].id == myDivision?.id
                          ? () => onNavigate(1)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
            if (stats.deliverablesOpen > 0 && role.canViewAllProgress)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    const Icon(Iconsax.flag_copy,
                        size: 16, color: AppColors.warningDeep),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${stats.deliverablesOpen} deliverable kunci belum terpenuhi',
                        style: AppText.caption.copyWith(
                          color: AppColors.warningDeep,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // ---------------- Audit log ----------------
            if (role.isLeadership) ...[
              const SizedBox(height: AppSpace.xl),
              const PixelSectionHeader(
                kicker: 'Tercatat atas nama akun asli',
                title: 'Aktivitas Terbaru',
                icon: Iconsax.clipboard_text_copy,
              ),
              _AuditList(projectId: project.id),
            ],
          ],
        );
      },
    );
  }

  IconData _iconFor(UniversalRequestType type) {
    switch (type) {
      case UniversalRequestType.letterRequest:
        return Iconsax.sms_copy;
      case UniversalRequestType.rabProposal:
        return Iconsax.receipt_text_copy;
      case UniversalRequestType.reimbursement:
        return Iconsax.receipt_2_copy;
      case UniversalRequestType.designRequest:
        return Iconsax.brush_2_copy;
      case UniversalRequestType.divisionTaskRequest:
        return Iconsax.arrow_swap_horizontal_copy;
    }
  }
}

class _RundownSummary extends StatelessWidget {
  final RundownSession? session;
  final bool isLive;

  const _RundownSummary({required this.session, required this.isLive});

  @override
  Widget build(BuildContext context) {
    final s = session;
    if (s == null) {
      return const EmptyStateBox(
        mascot: MascotPose.merayakan,
        icon: Iconsax.flag_2_copy,
        title: 'Rundown selesai',
        message: 'Seluruh sesi sudah dijalankan.',
      );
    }
    final readinessColor = s.readiness == SessionReadiness.ready
        ? AppColors.success
        : (s.readiness == SessionReadiness.issue
            ? AppColors.danger
            : AppColors.warning);
    return PixelCard(
      borderColor: isLive ? AppColors.danger : AppColors.ink,
      child: Row(
        children: [
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isLive ? AppColors.dangerSoft : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              Fmt.time(s.plannedStart),
              style: AppText.pixel(
                  size: 14,
                  color: isLive ? AppColors.dangerDeep : AppColors.navy),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLive)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 4),
                    child: PixelTag(
                      label: 'Sedang berlangsung',
                      color: AppColors.danger,
                      icon: Iconsax.record_copy,
                    ),
                  ),
                Text(s.title, style: AppText.title.copyWith(fontSize: 14.5)),
                const SizedBox(height: 2),
                Text(
                  '${s.plannedDuration.inMinutes} menit • PIC ${s.picDivision}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          PixelTag(label: s.readiness.label, color: readinessColor),
        ],
      ),
    );
  }
}

class _AuditList extends StatelessWidget {
  final String projectId;

  const _AuditList({required this.projectId});

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final logs = c.auth.auditLogs
            .where((l) => l.projectId == projectId)
            .take(5)
            .toList();
        if (logs.isEmpty) {
          return Text(
            'Belum ada aktivitas di sesi ini. Setiap aksi tercatat atas nama akun asli.',
            style: AppText.caption,
          );
        }
        return PixelCard(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
          child: Column(
            children: logs.map((log) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: log.actorUserName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            if (log.simulatedRole != null)
                              TextSpan(
                                text: ' (simulasi ${log.simulatedRole!.shortLabel})',
                                style: const TextStyle(color: AppColors.danger),
                              ),
                            TextSpan(text: ' — ${log.action}'),
                          ],
                        ),
                        style: AppText.caption.copyWith(color: AppColors.adaptiveInk),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(Fmt.relative(log.timestamp),
                        style: AppText.caption.copyWith(fontSize: 11.5)),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

/// Kartu status acara: konteks proyek aktif, countdown + tahap urgensi,
/// waktu & lokasi, serta progres keseluruhan. Satu-satunya permukaan navy
/// di Beranda — dipakai karena isinya kondisi operasional utama.
class _EventStatusCard extends StatelessWidget {
  final ProjectModel project;
  final ProjectRole role;
  final String countdown;
  final double progress;

  const _EventStatusCard({
    required this.project,
    required this.role,
    required this.countdown,
    required this.progress,
  });

  static const Color _onNavySoft = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    final level = ProgressLevel.of(progress);
    final stage = _CountdownStage.of(project.eventDate);

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppTheme.radiusHero),
      child: Container(
        decoration: BoxDecoration(
          gradient: AppColors.heroGradient,
          borderRadius: BorderRadius.circular(AppTheme.radiusHero),
          boxShadow: AppTheme.softShadow(AppColors.primary),
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CardWaveAccent(height: 108),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Beranda Proyek • ${project.templateName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.caption.copyWith(color: _onNavySoft),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x26FFFFFF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          role.shortLabel,
                          style: AppText.caption.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        countdown,
                        style: AppText.pixel(size: 32, color: AppColors.white),
                      ),
                      _StageChip(stage: stage),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _InfoLine(
                    icon: Iconsax.calendar_1_copy,
                    text: Fmt.dayDate(project.eventDate),
                  ),
                  if (project.location != null) ...[
                    const SizedBox(height: 6),
                    _InfoLine(
                      icon: Iconsax.location_copy,
                      text: project.location!,
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(height: 1, color: const Color(0x24FFFFFF)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          role == ProjectRole.anggotaDivisi
                              ? 'Progres event (ringkasan)'
                              : 'Progres keseluruhan event',
                          style: AppText.caption.copyWith(color: _onNavySoft),
                        ),
                      ),
                      _LevelChip(level: level),
                      const SizedBox(width: 10),
                      Text(
                        '${progress.toStringAsFixed(0)}%',
                        style: AppText.pixel(size: 18, color: AppColors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  PixelProgressBar(
                    value: progress / 100,
                    color: level == ProgressLevel.rendah
                        ? const Color(0xFFFFA3B1)
                        : (level == ProgressLevel.lumayan
                            ? const Color(0xFFFFD48A)
                            : const Color(0xFF7CF0DE)),
                    height: 8,
                    trackColor: const Color(0x29FFFFFF),
                    markers: const [
                      ProgressLevel.lumayanMin / 100,
                      ProgressLevel.bagusMin / 100,
                    ],
                    markerColor: AppColors.heroDeep,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ambang: <40% rendah • 40–69% lumayan • ≥70% bagus',
                    style: AppText.caption.copyWith(
                      fontSize: 11.5,
                      color: const Color(0xB3FFFFFF),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageChip extends StatelessWidget {
  final _CountdownStage stage;

  const _StageChip({required this.stage});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: stage.background,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(stage.icon, size: 14, color: stage.foreground),
          const SizedBox(width: 5),
          Text(
            stage.label,
            style: AppText.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: stage.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _LevelChip extends StatelessWidget {
  final ProgressLevel level;

  const _LevelChip({required this.level});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.softOf(level.color),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        level.label,
        style: AppText.caption.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: level.textColor,
        ),
      ),
    );
  }
}

class _InfoLine extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoLine({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xB3FFFFFF)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppText.body.copyWith(
              color: const Color(0xE6FFFFFF),
              fontSize: 13.5,
              height: 1.3,
            ),
          ),
        ),
      ],
    );
  }
}

/// Satu metrik di strip "kondisi hari ini".
class _TodayMetric {
  final String value;
  final String label;
  final IconData icon;

  /// Warna semantik bila metrik perlu perhatian; null = netral.
  final Color? tone;

  const _TodayMetric({
    required this.value,
    required this.label,
    required this.icon,
    this.tone,
  });
}

/// Strip metrik ringkas dalam satu permukaan datar (bukan empat kartu).
class _TodayStrip extends StatelessWidget {
  final List<_TodayMetric> items;

  const _TodayStrip({required this.items});

  @override
  Widget build(BuildContext context) {
    return PixelCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                const VerticalDivider(
                    width: 1, thickness: 1, color: AppColors.divider),
              Expanded(child: _metric(items[i])),
            ],
          ],
        ),
      ),
    );
  }

  Widget _metric(_TodayMetric m) {
    final tone = m.tone;
    return Semantics(
      label: '${m.label}: ${m.value}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Icon(m.icon,
                size: 18,
                color: tone == null ? AppColors.subtle : AppColors.textOf(tone)),
            const SizedBox(height: 6),
            Text(
              m.value,
              style: AppText.pixel(
                size: 18,
                color: tone == null ? AppColors.navy : AppColors.textOf(tone),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              m.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: AppText.caption.copyWith(fontSize: 11.5, height: 1.25),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tahap urgensi countdown, mengikuti ritme persiapan acara kampus:
/// lebih dari sebulan masih tahap perencanaan, H-30 masuk persiapan akhir
/// (konfirmasi vendor, narasumber, publikasi gencar), dan H-7 adalah
/// minggu terakhir (gladi, finalisasi rundown & logistik).
enum _CountdownStage {
  perencanaan('Menuju hari-H', Iconsax.calendar_1_copy, AppColors.sky,
      AppColors.navy),
  persiapanAkhir('≤ 30 hari', Iconsax.timer_1_copy, AppColors.butter,
      AppColors.warningDeep),
  mingguTerakhir('≤ 7 hari', Iconsax.warning_2_copy, AppColors.dangerSoft,
      AppColors.dangerDeep),
  hariH('Hari ini', Iconsax.flash_1_copy, AppColors.danger, AppColors.white),
  selesai('Selesai', Iconsax.tick_circle_copy, AppColors.surface,
      AppColors.muted);

  const _CountdownStage(this.label, this.icon, this.background, this.foreground);

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;

  /// Batas hari untuk tiap tahap.
  static const int persiapanAkhirDays = 30;
  static const int mingguTerakhirDays = 7;

  static _CountdownStage of(DateTime eventDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(eventDate.year, eventDate.month, eventDate.day);
    final days = target.difference(today).inDays;
    if (days < 0) return selesai;
    if (days == 0) return hariH;
    if (days <= mingguTerakhirDays) return mingguTerakhir;
    if (days <= persiapanAkhirDays) return persiapanAkhir;
    return perencanaan;
  }
}
