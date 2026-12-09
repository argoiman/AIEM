import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/division_progress_card.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/task_widgets.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:pixelarticons/pixel.dart';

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
                    const Icon(Pixel.siren,
                        color: AppColors.white, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SIARAN DARURAT',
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
                        icon: const Icon(Pixel.checkboxon,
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
                    icon: Pixel.checkdouble,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.overdue}',
                    label: 'Terlambat',
                    icon: Pixel.squarealert,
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
                    icon: Pixel.clock,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.pendingRequests}',
                    label: 'Permintaan divisi',
                    icon: Pixel.sorthorizontal,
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
              icon: Pixel.zap,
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
              icon: Pixel.hourglass,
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
              icon: Pixel.chartbarbig,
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
                  icon: Pixel.flag,
                ),
              ),
            const SizedBox(height: 10),

            // ---------------- Butuh perhatian ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress ? 'Seluruh proyek' : 'Divisi Anda',
              title: 'Butuh Perhatian',
              icon: Pixel.bellring,
              color: AppColors.danger,
            ),
            if (attention.isEmpty)
              const EmptyStateBox(
                icon: Pixel.partypopper,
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
                icon: Pixel.cornerdownleft,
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
                icon: Pixel.script,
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
        return Pixel.mail;
      case UniversalRequestType.rabProposal:
        return Pixel.invoice;
      case UniversalRequestType.reimbursement:
        return Pixel.receipt;
      case UniversalRequestType.designRequest:
        return Pixel.brush;
      case UniversalRequestType.divisionTaskRequest:
        return Pixel.sorthorizontal;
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
        icon: Pixel.goal,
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
              border: Border.all(color: AppColors.ink, width: 1.2),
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

/// Kartu hero Beranda: countdown, info acara, dan progres keseluruhan
/// dengan dekorasi piksel (grid samar, gugus piksel, dan tangga piksel).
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

    return PixelCard(
      color: AppColors.ink,
      shadowColor: AppColors.primary,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _HeroPixelPainter()),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: MonoKicker(
                            'Command Center • ${project.templateName}',
                            color: AppColors.line,
                          ),
                        ),
                        const SizedBox(width: 8),
                        PixelTag(
                          label: role.shortLabel,
                          color: role.color,
                          filled: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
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
                                icon: Pixel.calendar2,
                                text: Fmt.dayDate(project.eventDate),
                                emphasize: true,
                              ),
                              if (project.location != null) ...[
                                const SizedBox(height: 6),
                                _HeroInfoLine(
                                  icon: Pixel.mappin,
                                  text: project.location!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const DashedDivider(color: Color(0x40FFFFFF)),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: MonoKicker(
                            role == ProjectRole.anggotaDivisi
                                ? 'Progres event (ringkasan)'
                                : 'Progres keseluruhan event',
                            color: AppColors.line,
                          ),
                        ),
                        const SizedBox(width: 8),
                        PixelTag(
                          label: level.label,
                          color: level.color,
                          filled: true,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${progress.toStringAsFixed(0)}%',
                          style: AppText.pixel(size: 16, color: level.color),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PixelProgressBar(
                      value: progress / 100,
                      color: level.color,
                      segments: 24,
                      markers: const [
                        ProgressLevel.lumayanMin / 100,
                        ProgressLevel.bagusMin / 100,
                      ],
                      markerColor: AppColors.white,
                    ),
                    const SizedBox(height: 10),
                    const Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _LegendItem(level: ProgressLevel.rendah, range: '<40%'),
                        _LegendItem(
                            level: ProgressLevel.lumayan, range: '40–69%'),
                        _LegendItem(level: ProgressLevel.bagus, range: '≥70%'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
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

/// Blok countdown putih dengan bayangan keras oranye; warna angkanya
/// berubah tinta → kuning (≤ H-30) → merah (≤ H-7) mendekati hari-H.
class _CountdownBlock extends StatelessWidget {
  final DateTime eventDate;
  final String value;

  const _CountdownBlock({required this.eventDate, required this.value});

  @override
  Widget build(BuildContext context) {
    final stage = _CountdownStage.of(eventDate);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border.all(color: AppColors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: AppColors.accent, offset: Offset(4, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          MonoKicker(stage.label, color: stage.color, size: 8.5),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppText.heading(size: 28, height: 1.05, color: stage.color),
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
          padding: const EdgeInsets.all(3),
          color: emphasize ? AppColors.primary : const Color(0x26FFFFFF),
          child: Icon(icon, size: 12, color: AppColors.white),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.body,
              color: emphasize ? AppColors.white : AppColors.line,
              fontWeight: emphasize ? FontWeight.w600 : FontWeight.w400,
              fontSize: emphasize ? 13.5 : 12,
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
        Container(width: 8, height: 8, color: level.color),
        const SizedBox(width: 5),
        Text(
          '$range ${level.label}',
          style: AppText.mono(size: 9, color: AppColors.line, letterSpacing: 0.4),
        ),
      ],
    );
  }
}

/// Dekorasi latar kartu hero: grid samar, gugus piksel di kanan atas,
/// dan tangga piksel di kanan bawah.
class _HeroPixelPainter extends CustomPainter {
  const _HeroPixelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const cell = 12.0;
    final grid = Paint()
      ..color = const Color(0x0DFFFFFF)
      ..strokeWidth = 1;
    for (var x = cell; x < size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var y = cell; y < size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    void pixel(double col, double row, Color color, {required bool fromRight, required bool fromBottom}) {
      final x = fromRight ? size.width - (col + 1) * cell : col * cell;
      final y = fromBottom ? size.height - (row + 1) * cell : row * cell;
      canvas.drawRect(
        Rect.fromLTWH(x + 1, y + 1, cell - 2, cell - 2),
        Paint()..color = color,
      );
    }

    // Gugus piksel abu-abu kecil di kanan atas, di bawah tag peran
    // (senada dengan tangga piksel di kanan bawah).
    const cluster = [(0.0, 4.0), (1.0, 4.0), (0.0, 5.0), (2.0, 5.0)];
    for (final (col, row) in cluster) {
      pixel(col, row, const Color(0x1AFFFFFF),
          fromRight: true, fromBottom: false);
    }

    // Tangga piksel di kanan bawah.
    for (var step = 0; step < 4; step++) {
      for (var h = 0; h <= step; h++) {
        pixel(3.0 - step, h.toDouble(), const Color(0x1AFFFFFF),
            fromRight: true, fromBottom: true);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
