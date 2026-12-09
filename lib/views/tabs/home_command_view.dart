import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/division_progress_card.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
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
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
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
                          Text('Siaran darurat',
                              style: AppText.pixel(size: 13, color: AppColors.white)),
                          const SizedBox(height: 4),
                          Text(
                            emergency.text,
                            style: const TextStyle(
                                color: AppColors.white, fontSize: 13, height: 1.35),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${emergency.senderName} • ${Fmt.relative(emergency.sentAt)}',
                            style: AppText.mono(size: 9.5, color: AppColors.white),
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

            // ---------------- Hero countdown ----------------
            _HeroCountdownCard(
              project: project,
              role: role,
              countdown: _countdown(project.eventDate),
              progress: stats.overallProgress,
            ),
            const SizedBox(height: 16),

            // ---------------- Stat grid ----------------
            Row(
              children: [
                Expanded(
                  child: PixelStat(
                    value: '${stats.tasksDone}/${stats.tasksTotal}',
                    label: 'Tugas selesai',
                    icon: Iconsax.task_square_copy,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.overdue}',
                    label: 'Terlambat',
                    icon: Iconsax.warning_2_copy,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: PixelStat(
                    value: '${stats.dueSoon}',
                    label: 'Deadline ≤ 3 hari',
                    icon: Iconsax.clock_copy,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.pendingRequests}',
                    label: 'Permintaan divisi',
                    icon: Iconsax.arrow_swap_horizontal_copy,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ---------------- Quick actions ----------------
            const PixelSectionHeader(
              kicker: 'Aksi cepat',
              title: 'Pengajuan',
              icon: Iconsax.flash_1_copy,
              color: AppColors.warning,
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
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
            const SizedBox(height: 20),

            // ---------------- Rundown ----------------
            PixelSectionHeader(
              kicker: 'Rundown',
              title: live != null ? 'Sedang Berlangsung' : 'Sesi Berikutnya',
              icon: Iconsax.timer_1_copy,
              color: AppColors.danger,
              trailing: TextButton(
                onPressed: () => onNavigate(2),
                child: const Text('Buka'),
              ),
            ),
            _RundownSummary(session: live ?? next, isLive: live != null),
            const SizedBox(height: 20),

            // ---------------- Progress divisi ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress
                  ? 'Monitoring seluruh divisi'
                  : (role == ProjectRole.anggotaDivisi
                      ? 'Ringkasan yang diizinkan'
                      : 'Progres proyek'),
              title: 'Progress Divisi',
              icon: Iconsax.chart_2_copy,
              color: AppColors.primary,
            ),
            ...List.generate(divisionsToShow.length, (index) {
              final division = divisionsToShow[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DivisionProgressCard(
                  division: division,
                  summary: auth.progressForDivision(division),
                  index: project.divisions.indexOf(division),
                  highlight: division.id == myDivision?.id,
                  onTap: division.id == myDivision?.id
                      ? () => onNavigate(1)
                      : null,
                ),
              );
            }),
            if (stats.deliverablesOpen > 0 && role.canViewAllProgress)
              Padding(
                padding: const EdgeInsets.only(top: 2, bottom: 10),
                child: PixelTag(
                  label: '${stats.deliverablesOpen} deliverable kunci belum terpenuhi',
                  color: AppColors.warning,
                  icon: Iconsax.flag_copy,
                ),
              ),
            const SizedBox(height: 10),

            // ---------------- Butuh perhatian ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress ? 'Seluruh proyek' : 'Divisi Anda',
              title: 'Butuh Perhatian',
              icon: Iconsax.notification_bing_copy,
              color: AppColors.danger,
            ),
            if (attention.isEmpty)
              const EmptyStateBox(
                icon: Iconsax.cake_copy,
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
              const SizedBox(height: 12),
              PixelSectionHeader(
                kicker: 'Belum direspons',
                title: 'Permintaan Masuk',
                icon: Iconsax.import_1_copy,
                color: AppColors.warningDeep,
                trailing: TextButton(
                  onPressed: () => onNavigate(1),
                  child: const Text('Lihat'),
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

            // ---------------- Audit log ----------------
            if (role.isLeadership) ...[
              const SizedBox(height: 12),
              const PixelSectionHeader(
                kicker: 'Audit identitas',
                title: 'Aktivitas Terbaru',
                icon: Iconsax.clipboard_text_copy,
                color: AppColors.ink,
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
        icon: Iconsax.flag_2_copy,
        title: 'Rundown selesai',
        message: 'Seluruh sesi sudah dijalankan.',
      );
    }
    return PixelCard(
      color: isLive ? AppColors.dangerSoft : AppColors.white,
      shadowColor: isLive ? AppColors.danger : AppColors.ink,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: isLive ? AppColors.danger : AppColors.paperDeep,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              Fmt.time(s.plannedStart),
              style: AppText.pixel(
                  size: 14, color: isLive ? AppColors.white : AppColors.ink),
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
                        filled: true),
                  ),
                Text(s.title, style: AppText.title.copyWith(fontSize: 14)),
                Text(
                  '${s.plannedDuration.inMinutes} menit • PIC ${s.picDivision}',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          PixelTag(
            label: s.readiness.label,
            color: s.readiness == SessionReadiness.ready
                ? AppColors.success
                : (s.readiness == SessionReadiness.issue
                    ? AppColors.danger
                    : AppColors.warning),
          ),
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
          shadow: 0,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          child: Column(
            children: logs.map((log) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(width: 6, height: 6, color: AppColors.primary),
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
                        style: AppText.caption.copyWith(color: AppColors.ink),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(Fmt.relative(log.timestamp),
                        style: AppText.mono(size: 9, letterSpacing: 0.3)),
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

/// Kartu hero Beranda bergaya dasbor: kartu biru utama dengan lingkaran
/// dekoratif, countdown, info acara, dan panel putih progres keseluruhan.
class _HeroCountdownCard extends StatelessWidget {
  final ProjectModel project;
  final ProjectRole role;
  final String countdown;
  final double progress;

  const _HeroCountdownCard({
    required this.project,
    required this.role,
    required this.countdown,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final level = ProgressLevel.of(progress);
    const radius = BorderRadius.all(Radius.circular(24));

    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF1D4ED8)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _HeroCirclesPainter()),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Command Center',
                              style: AppText.heading(
                                  size: 17, color: AppColors.white),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              project.templateName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(
                                color: const Color(0xCCFFFFFF),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0x2EFFFFFF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          role.shortLabel,
                          style: const TextStyle(
                            fontFamily: AppFonts.body,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      _CountdownBlock(
                        eventDate: project.eventDate,
                        value: countdown,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HeroInfoLine(
                              icon: Iconsax.calendar_copy,
                              text: Fmt.dayDate(project.eventDate),
                              emphasize: true,
                            ),
                            if (project.location != null) ...[
                              const SizedBox(height: 8),
                              _HeroInfoLine(
                                icon: Iconsax.location_copy,
                                text: project.location!,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Panel putih progres keseluruhan.
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                role == ProjectRole.anggotaDivisi
                                    ? 'Progres event (ringkasan)'
                                    : 'Progres keseluruhan event',
                                style: AppText.caption.copyWith(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            PixelTag(label: level.label, color: level.color),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${progress.toStringAsFixed(0)}%',
                          style: AppText.heading(
                            size: 26,
                            height: 1.1,
                            color: level.textColor,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        PixelProgressBar(
                          value: progress / 100,
                          color: level.color,
                          height: 10,
                          trackColor: AppColors.line,
                          markers: const [
                            ProgressLevel.lumayanMin / 100,
                            ProgressLevel.bagusMin / 100,
                          ],
                          markerColor: AppColors.white,
                        ),
                        const SizedBox(height: 10),
                        const Wrap(
                          spacing: 14,
                          runSpacing: 4,
                          children: [
                            _LegendItem(
                                level: ProgressLevel.rendah, range: '<40%'),
                            _LegendItem(
                                level: ProgressLevel.lumayan, range: '40–69%'),
                            _LegendItem(
                                level: ProgressLevel.bagus, range: '≥70%'),
                          ],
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
    );
  }
}

/// Tahap urgensi countdown, mengikuti ritme persiapan acara kampus:
/// lebih dari sebulan masih tahap perencanaan, H-30 masuk persiapan akhir
/// (konfirmasi vendor, narasumber, publikasi gencar), dan H-7 adalah
/// minggu terakhir (gladi, finalisasi rundown & logistik).
enum _CountdownStage {
  perencanaan('Menuju hari-H', AppColors.ink),
  persiapanAkhir('≤ 30 hari', _gold),
  mingguTerakhir('≤ 7 hari', AppColors.danger),
  hariH('Hari ini!', AppColors.danger),
  selesai('Status', AppColors.muted);

  const _CountdownStage(this.label, this.color);

  final String label;

  /// Warna angka countdown di atas kotak putih.
  final Color color;

  /// Kuning tua agar angka tetap terbaca di atas putih.
  static const Color _gold = Color(0xFFCA8A04);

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

/// Blok countdown putih membulat dengan bayangan oranye #F97316; warna
/// angkanya berubah tinta → kuning (≤ H-30) → merah (≤ H-7) mendekati hari-H.
class _CountdownBlock extends StatelessWidget {
  final DateTime eventDate;
  final String value;

  const _CountdownBlock({required this.eventDate, required this.value});

  @override
  Widget build(BuildContext context) {
    final stage = _CountdownStage.of(eventDate);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 9, 14, 10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.55),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            stage.label,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: stage.color,
            ),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            style: AppText.heading(size: 28, height: 1.05, color: stage.color)
                .copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _HeroInfoLine extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool emphasize;

  const _HeroInfoLine({
    required this.icon,
    required this.text,
    this.emphasize = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: Color(0x2EFFFFFF),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 15, color: AppColors.white),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.body,
              color: emphasize ? AppColors.white : const Color(0xD9FFFFFF),
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
              fontSize: emphasize ? 13.5 : 12.5,
              height: 1.25,
            ),
          ),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final ProgressLevel level;
  final String range;

  const _LegendItem({required this.level, required this.range});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration:
              BoxDecoration(color: level.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$range ${level.label}',
          style: AppText.caption.copyWith(fontSize: 11, color: AppColors.muted),
        ),
      ],
    );
  }
}

/// Dekorasi latar kartu hero: lingkaran-lingkaran putih transparan.
class _HeroCirclesPainter extends CustomPainter {
  const _HeroCirclesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final soft = Paint()..color = const Color(0x14FFFFFF);
    final ring = Paint()
      ..color = const Color(0x1FFFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 18;
    canvas.drawCircle(Offset(size.width + 10, -10), 90, soft);
    canvas.drawCircle(Offset(size.width - 30, size.height * 0.42), 46, ring);
    canvas.drawCircle(Offset(-30, size.height * 0.55), 60, soft);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
