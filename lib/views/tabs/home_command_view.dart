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
                color: AppColors.red,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.warning_amber_rounded,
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
                        icon: const Icon(Icons.check_box_outlined,
                            color: AppColors.white),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // ---------------- Hero countdown ----------------
            PixelCard(
              color: AppColors.ink,
              shadowColor: AppColors.blue,
              padding: const EdgeInsets.all(16),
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
                      PixelTag(
                        label: role.shortLabel,
                        color: role.color,
                        filled: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.yellow,
                          border: Border.all(color: AppColors.white, width: 1.5),
                        ),
                        child: Text(
                          _countdown(project.eventDate),
                          style: AppText.pixel(size: 26),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Fmt.dayDate(project.eventDate),
                              style: const TextStyle(
                                color: AppColors.white,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            if (project.location != null)
                              Text(
                                project.location!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    color: AppColors.line, fontSize: 12),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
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
                      Text(
                        '${stats.overallProgress.toStringAsFixed(0)}%',
                        style: AppText.pixel(size: 16, color: AppColors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  PixelProgressBar(
                    value: stats.overallProgress / 100,
                    color: AppColors.green,
                    segments: 24,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---------------- Stat grid ----------------
            Row(
              children: [
                Expanded(
                  child: PixelStat(
                    value: '${stats.tasksDone}/${stats.tasksTotal}',
                    label: 'Tugas selesai',
                    icon: Icons.task_alt,
                    color: AppColors.green,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.overdue}',
                    label: 'Terlambat',
                    icon: Icons.error_outline,
                    color: stats.overdue > 0 ? AppColors.red : AppColors.ink,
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
                    icon: Icons.schedule,
                    color: AppColors.yellowDeep,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: PixelStat(
                    value: '${stats.pendingRequests}',
                    label: 'Permintaan divisi',
                    icon: Icons.swap_horiz,
                    color: AppColors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // ---------------- Quick actions ----------------
            const PixelSectionHeader(
              kicker: 'Aksi cepat',
              title: 'Pengajuan',
              icon: Icons.bolt,
              color: AppColors.yellowDeep,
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
              icon: Icons.timer_outlined,
              color: AppColors.red,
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
              icon: Icons.stacked_bar_chart,
              color: AppColors.blue,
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
                  color: AppColors.yellow,
                  icon: Icons.flag_outlined,
                ),
              ),
            const SizedBox(height: 10),

            // ---------------- Butuh perhatian ----------------
            PixelSectionHeader(
              kicker: role.canViewAllProgress ? 'Seluruh proyek' : 'Divisi Anda',
              title: 'Butuh Perhatian',
              icon: Icons.notification_important_outlined,
              color: AppColors.red,
            ),
            if (attention.isEmpty)
              const EmptyStateBox(
                icon: Icons.celebration_outlined,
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
                icon: Icons.call_received,
                color: AppColors.yellowDeep,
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
                icon: Icons.history,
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
        return Icons.mail_outline;
      case UniversalRequestType.rabProposal:
        return Icons.request_quote_outlined;
      case UniversalRequestType.reimbursement:
        return Icons.receipt_long_outlined;
      case UniversalRequestType.designRequest:
        return Icons.brush_outlined;
      case UniversalRequestType.divisionTaskRequest:
        return Icons.swap_horiz;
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
        icon: Icons.flag_circle_outlined,
        title: 'Rundown selesai',
        message: 'Seluruh sesi sudah dijalankan.',
      );
    }
    return PixelCard(
      color: isLive ? AppColors.redSoft : AppColors.white,
      shadowColor: isLive ? AppColors.red : AppColors.ink,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: isLive ? AppColors.red : AppColors.paperDeep,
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
                        color: AppColors.red,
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
                ? AppColors.green
                : (s.readiness == SessionReadiness.issue
                    ? AppColors.red
                    : AppColors.yellow),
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
                      child: Container(width: 6, height: 6, color: AppColors.blue),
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
                                style: const TextStyle(color: AppColors.red),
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
