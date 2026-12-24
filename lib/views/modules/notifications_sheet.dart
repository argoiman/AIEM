import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/services/local_notification_service.dart';
import 'package:aiem/views/modules/letters_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class AiemNotificationItem {
  final String id;
  final String title;
  final String subtitle;
  final String timeLabel;
  final IconData icon;
  final Color color;
  final int? targetTab;
  final bool openLetters;

  const AiemNotificationItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.icon,
    required this.color,
    this.targetTab,
    this.openLetters = false,
  });
}

/// Menghasilkan daftar notifikasi interaktif langsung dari state proyek aktif.
List<AiemNotificationItem> buildProjectNotifications(AiemControllers c) {
  final project = c.auth.activeProject;
  if (project == null) return const [];
  final items = <AiemNotificationItem>[];

  // 1. Siaran Darurat aktif
  final emergency = c.comms.activeEmergency(project.id);
  if (emergency != null) {
    items.add(
      AiemNotificationItem(
        id: 'emg-${emergency.id}',
        title: 'Siaran Darurat Aktif',
        subtitle: '${emergency.senderName}: ${emergency.text}',
        timeLabel: Fmt.timeWib(emergency.sentAt),
        icon: Iconsax.danger_copy,
        color: AppColors.danger,
        targetTab: 3,
      ),
    );
  }

  // 2. Rundown Live / Segera Mulai
  final live = c.rundown.liveSession(project.id);
  if (live != null) {
    items.add(
      AiemNotificationItem(
        id: 'live-${live.id}',
        title: 'Sesi Sedang Berlangsung (ON-AIR)',
        subtitle: '${live.title} • ${Fmt.timeWib(live.plannedStart)}',
        timeLabel: 'LIVE',
        icon: Iconsax.timer_start_copy,
        color: AppColors.primary,
        targetTab: 2,
      ),
    );
  } else {
    final next = c.rundown.nextSession(project.id);
    if (next != null) {
      items.add(
        AiemNotificationItem(
          id: 'next-${next.id}',
          title: 'Sesi Berikutnya Siap Dimulai',
          subtitle: '${next.title} • ${Fmt.timeWib(next.plannedStart)}',
          timeLabel: '${next.plannedDuration.inMinutes} mnt',
          icon: Iconsax.clock_copy,
          color: AppColors.royalBlue,
          targetTab: 2,
        ),
      );
    }
  }

  // 3. Tugas jatuh tempo / terlambat
  final tasks = c.auth.tasksForProject(project.id);
  for (final t in tasks) {
    if (t.status == TaskStatus.done) continue;
    final due = t.dueDate;
    if (due == null) continue;
    final diff = due.difference(DateTime.now()).inHours;
    if (diff < 0) {
      items.add(
        AiemNotificationItem(
          id: 'overdue-${t.id}',
          title: 'Tugas Melewati Tenggat',
          subtitle: '${t.title} • ${Fmt.dueLabel(due)}',
          timeLabel: 'Terlambat',
          icon: Iconsax.warning_2_copy,
          color: AppColors.danger,
          targetTab: 1,
        ),
      );
    } else if (diff <= 48) {
      items.add(
        AiemNotificationItem(
          id: 'soon-${t.id}',
          title: 'Tenggat Tugas Mendekat',
          subtitle: '${t.title} • ${Fmt.dueLabel(due)}',
          timeLabel: 'Segera',
          icon: Iconsax.task_square_copy,
          color: AppColors.warning,
          targetTab: 1,
        ),
      );
    }
    if (items.length >= 10) break;
  }

  // 4. Surat menunggu tindak lanjut
  final pendingLetters = c.comms
      .letters(project.id)
      .where((l) =>
          l.status == LetterStatus.requested ||
          l.status == LetterStatus.drafted)
      .take(2);
  for (final l in pendingLetters) {
    items.add(
      AiemNotificationItem(
        id: 'ltr-${l.id}',
        title: l.status == LetterStatus.requested
            ? 'Permintaan Surat Baru'
            : 'Surat Siap Disahkan',
        subtitle: '${l.title} • ${l.divisionName}',
        timeLabel: l.status.label,
        icon: Iconsax.document_text_copy,
        color: AppColors.teal,
        openLetters: true,
      ),
    );
  }

  // 5. Pesan komunikasi terbaru
  final forumMsgs = c.comms.messages(project.id, ChatRoomType.allCommittee);
  if (forumMsgs.isNotEmpty) {
    final last = forumMsgs.last;
    items.add(
      AiemNotificationItem(
        id: 'msg-${last.id}',
        title: 'Pesan Baru di Forum Panitia',
        subtitle: '${last.senderName}: ${last.text}',
        timeLabel: Fmt.timeWib(last.sentAt),
        icon: Iconsax.message_text_copy,
        color: AppColors.primary,
        targetTab: 3,
      ),
    );
  }

  return items;
}

/// Sheet Pusat Notifikasi Interaktif AIEM.
void showNotificationsSheet(
  BuildContext context, {
  required Set<String> readIds,
  required ValueChanged<String> onMarkRead,
  required VoidCallback onMarkAllRead,
  required ValueChanged<int> onNavigateTab,
}) {
  showPixelSheet<void>(
    context,
    kicker: 'Pusat Pemberitahuan',
    title: 'Notifikasi Interaktif',
    color: AppColors.primary,
    builder: (sheetCtx) => StatefulBuilder(
      builder: (context, setSheetState) {
        final c = AiemScope.of(context);
        final all = buildProjectNotifications(c);
        final unreadCount = all.where((n) => !readIds.contains(n.id)).length;

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                PixelTag(
                  label: '$unreadCount belum dibaca',
                  color: unreadCount > 0 ? AppColors.primary : AppColors.muted,
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () async {
                    final sent = await LocalNotificationService.instance.show(
                      title: 'AIEM • Notifikasi Aktif',
                      body: all.isNotEmpty
                          ? '${all.first.title}: ${all.first.subtitle}'
                          : 'Pemberitahuan real-time AIEM sudah aktif di perangkat Anda.',
                    );
                    if (context.mounted) {
                      showPixelSnack(
                        context,
                        sent
                            ? 'Notifikasi dikirim ke bilah notifikasi HP Anda!'
                            : 'Notifikasi HP aktif di perangkat Android/iOS.',
                        mascot: MascotPose.merayakan,
                      );
                    }
                  },
                  icon: const Icon(Iconsax.notification_bing_copy, size: 16),
                  label: const Text('Tes Notif HP'),
                ),
              ],
            ),
            if (unreadCount > 0)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    onMarkAllRead();
                    setSheetState(() {});
                  },
                  icon: const Icon(Iconsax.tick_circle_copy, size: 16),
                  label: const Text('Tandai semua dibaca'),
                ),
              ),
            const SizedBox(height: 10),
            if (all.isEmpty)
              const EmptyStateBox(
                mascot: MascotPose.merayakan,
                icon: Iconsax.notification_copy,
                title: 'Semua aman & terkendali',
                message: 'Belum ada pemberitahuan mendesak saat ini.',
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: all.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final item = all[index];
                    final isUnread = !readIds.contains(item.id);
                    return PixelCard(
                      padding: const EdgeInsets.all(12),
                      color: isUnread
                          ? AppColors.softOf(item.color)
                          : AppColors.adaptiveCard,
                      borderColor:
                          isUnread ? item.color : AppColors.adaptiveLine,
                      onTap: () {
                        onMarkRead(item.id);
                        Navigator.of(sheetCtx).pop();
                        if (item.openLetters) {
                          pushAiemPage(context, (_) => const LettersPage());
                        } else if (item.targetTab != null) {
                          onNavigateTab(item.targetTab!);
                        }
                      },
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PixelIconBox(
                            icon: item.icon,
                            color: item.color,
                            size: 38,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.title,
                                        style: AppText.title.copyWith(
                                          fontSize: 14.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      item.timeLabel,
                                      style: AppText.mono(
                                        size: 11,
                                        color: AppColors.textOf(item.color),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  item.subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.caption,
                                ),
                              ],
                            ),
                          ),
                          if (isUnread) ...[
                            const SizedBox(width: 6),
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.only(top: 4),
                              decoration: BoxDecoration(
                                color: item.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        );
      },
    ),
  );
}
