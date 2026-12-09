import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Tab 4 — Komunikasi Terpadu: lima ruang resmi dengan akses sesuai peran.
class ChatHubView extends StatelessWidget {
  const ChatHubView({super.key});

  static IconData iconFor(ChatRoomType room) {
    switch (room) {
      case ChatRoomType.allCommittee:
        return Iconsax.volume_high_copy;
      case ChatRoomType.bphCoordinators:
        return Iconsax.people_copy;
      case ChatRoomType.divisionInternal:
        return Iconsax.buildings_2_copy;
      case ChatRoomType.coordinatorDirect:
        return Iconsax.message_text_copy;
      case ChatRoomType.emergency:
        return Iconsax.danger_copy;
    }
  }

  static Color colorFor(ChatRoomType room) {
    switch (room) {
      // Ruang biasa memakai biru merek; merah hanya untuk siaran darurat.
      case ChatRoomType.allCommittee:
      case ChatRoomType.bphCoordinators:
      case ChatRoomType.divisionInternal:
      case ChatRoomType.coordinatorDirect:
        return AppColors.primary;
      case ChatRoomType.emergency:
        return AppColors.danger;
    }
  }

  Widget _roomRow(BuildContext context, AiemControllers c, ChatRoomType room,
      ProjectRole role, String projectId) {
    final allowed = room.canAccess(role);
    final last = allowed ? c.comms.lastMessage(projectId, room) : null;
    final color = colorFor(room);
    final title = room == ChatRoomType.divisionInternal
        ? '${room.label} • ${c.auth.effectiveDivision?.name ?? "-"}'
        : room.label;
    return Semantics(
      button: true,
      label: room.label,
      child: InkWell(
        onTap: allowed
            ? () => pushAiemPage<void>(
                  context,
                  (_) => ChatRoomPage(room: room),
                )
            : () => showPixelSnack(
                  context,
                  'Ruang ini khusus Koordinator Divisi ke atas.',
                ),
        child: Container(
          color: allowed ? null : AppColors.surface,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            children: [
              PixelIconBox(
                icon: allowed ? iconFor(room) : Iconsax.lock_copy,
                color: allowed ? color : AppColors.muted,
                outlined: !allowed,
                size: 42,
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
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title.copyWith(
                              fontSize: 14.5,
                              color: allowed ? AppColors.ink : AppColors.muted,
                            ),
                          ),
                        ),
                        if (last != null) ...[
                          const SizedBox(width: 8),
                          Text(Fmt.time(last.sentAt),
                              style: AppText.caption.copyWith(fontSize: 11.5)),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      last != null
                          ? '${last.senderName.split(' ').first}: ${last.text}'
                          : (allowed
                              ? room.description
                              : 'Terkunci untuk peran Anda'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final role = c.auth.effectiveRole;
        final emergency = c.comms.activeEmergency(project.id);

        return ListView(
          padding: AppSpace.page,
          children: [
            const PixelSectionHeader(
              kicker: 'Komunikasi terpadu',
              title: 'Chat Hub',
              icon: Iconsax.messages_2_copy,
              color: AppColors.primary,
            ),
            Text(
              'Diskusi resmi tetap terhubung dengan proyek. Ruang yang terkunci '
              'mengikuti peran Anda dan diperiksa ulang oleh server.',
              style: AppText.caption,
            ),
            const SizedBox(height: 14),
            if (emergency != null) ...[
              PixelTag(
                label: 'Ada siaran darurat aktif',
                color: AppColors.danger,
                filled: true,
                icon: Iconsax.danger_copy,
              ),
              const SizedBox(height: 12),
            ],
            PixelCard(
              padding: EdgeInsets.zero,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                child: Column(
                  children: [
                    for (final room in ChatRoomType.values) ...[
                      if (room != ChatRoomType.values.first)
                        const Divider(height: 1, indent: 68),
                      _roomRow(context, c, room, role, project.id),
                    ],
                  ],
                ),
              ),
            ),
            PixelCard(
              color: AppColors.warningSoft,
              borderColor: AppColors.warningDeep,
              shadow: 0,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Iconsax.info_circle_copy, size: 18, color: AppColors.warningDeep),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Siaran Darurat bukan pengganti layanan darurat resmi. '
                      'Untuk kondisi gawat darurat, hubungi 112 / 119.',
                      style: AppText.caption.copyWith(color: AppColors.ink),
                    ),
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

class ChatRoomPage extends StatefulWidget {
  final ChatRoomType room;

  const ChatRoomPage({super.key, required this.room});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send(AiemControllers c) async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    if (widget.room == ChatRoomType.emergency) {
      final ok = await showPixelConfirm(
        context,
        title: 'Kirim siaran darurat?',
        message:
            'Pesan akan tampil sebagai banner merah di Beranda seluruh panitia proyek ini.',
        confirmLabel: 'Kirim Siaran',
        variant: PixelButtonVariant.danger,
      );
      if (!ok) return;
    }
    final sent = c.comms.sendMessage(room: widget.room, text: text);
    if (!mounted) return;
    if (!sent) {
      showPixelSnack(context, 'Pesan tidak terkirim: akses ruang ditolak.');
      return;
    }
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final room = widget.room;
    final color = ChatHubView.colorFor(room);
    final isEmergency = room == ChatRoomType.emergency;

    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final userId = c.auth.currentUser?.id;
        final messages = c.comms.messages(project.id, room);

        return PixelPageScaffold(
          kicker: room == ChatRoomType.divisionInternal
              ? c.auth.effectiveDivision?.name ?? 'Divisi'
              : project.name,
          title: room.label,
          accent: color,
          body: Column(
            children: [
              if (isEmergency)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  color: AppColors.danger,
                  child: Text(
                    'Untuk laporan kejadian lapangan. Gunakan seperlunya.',
                    style: AppText.mono(size: 10, color: AppColors.white),
                  ),
                ),
              Expanded(
                child: messages.isEmpty
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: EmptyStateBox(
                            icon: Iconsax.message_copy,
                            title: 'Belum ada pesan',
                            message: 'Mulai percakapan resmi di ruang ini.',
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final m = messages[index];
                          return _Bubble(
                            message: m,
                            mine: m.senderId == userId,
                            canResolve: m.isEmergency &&
                                !m.isResolved &&
                                c.comms.canResolveEmergency,
                            onResolve: () => c.comms.resolveEmergency(m.id),
                          );
                        },
                      ),
              ),
              Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                decoration: const BoxDecoration(
                  color: AppColors.paper,
                  border: Border(top: AppTheme.inkBorder),
                ),
                child: SafeArea(
                  top: false,
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _input,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(c),
                          decoration: InputDecoration(
                            hintText: isEmergency
                                ? 'Laporkan kejadian & lokasi…'
                                : 'Tulis pesan…',
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PixelButton(
                        label: isEmergency ? 'Siarkan' : 'Kirim',
                        icon: Iconsax.send_2_copy,
                        compact: true,
                        variant: isEmergency
                            ? PixelButtonVariant.danger
                            : PixelButtonVariant.primary,
                        onPressed: () => _send(c),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool canResolve;
  final VoidCallback onResolve;

  const _Bubble({
    required this.message,
    required this.mine,
    required this.canResolve,
    required this.onResolve,
  });

  @override
  Widget build(BuildContext context) {
    final emergency = message.isEmergency;
    final bg = emergency
        ? (message.isResolved ? AppColors.paperDeep : AppColors.dangerSoft)
        : (mine ? AppColors.primary : AppColors.white);
    // Gelembung milik sendiri berlatar biru utama dengan teks putih.
    final onBubble = (mine && !emergency) ? AppColors.white : AppColors.ink;
    final metaColor =
        (mine && !emergency) ? const Color(0xCCFFFFFF) : AppColors.muted;
    final shadow = emergency ? AppColors.danger : (mine ? AppColors.primary : AppColors.ink);
    const r = Radius.circular(18);
    const tail = Radius.circular(6);
    final personColor = PixelAvatar.colorFor(message.senderName);

    final bubble = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * (mine ? 0.8 : 0.72),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PixelCard(
            color: bg,
            shadowColor: shadow,
            borderRadius: mine
                ? const BorderRadius.only(
                    topLeft: r, topRight: r, bottomLeft: r, bottomRight: tail)
                : const BorderRadius.only(
                    topLeft: tail, topRight: r, bottomLeft: r, bottomRight: r),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!mine)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: message.senderName,
                            style: AppText.heading(
                              size: 14,
                              color: AppColors.textOf(personColor),
                            ),
                          ),
                          TextSpan(
                            text: '  ${message.senderRoleLabel}',
                            style: AppText.caption.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                Text(message.text,
                    style: AppText.body.copyWith(fontSize: 14, color: onBubble)),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(Fmt.time(message.sentAt),
                        style: AppText.caption.copyWith(fontSize: 10.5, color: metaColor)),
                    if (emergency) ...[
                      const SizedBox(width: 8),
                      PixelTag(
                        label: message.isResolved ? 'Ditangani' : 'Aktif',
                        color: message.isResolved ? AppColors.success : AppColors.danger,
                      ),
                    ],
                    if (canResolve) ...[
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: onResolve,
                        child: const PixelTag(
                          label: 'Tandai ditangani',
                          color: AppColors.success,
                          filled: true,
                          icon: Iconsax.tick_circle_copy,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      );

    if (mine) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }
    // Pesan orang lain: avatar berwarna khas tiap orang di sebelah kiri.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PixelAvatar(
          initials: PixelAvatar.initialsOf(message.senderName),
          color: personColor,
          size: 34,
        ),
        const SizedBox(width: 8),
        Flexible(child: bubble),
      ],
    );
  }
}
