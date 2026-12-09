import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:pixelarticons/pixel.dart';

/// Tab 4 — Komunikasi Terpadu: lima ruang resmi dengan akses sesuai peran.
class ChatHubView extends StatelessWidget {
  const ChatHubView({super.key});

  static IconData iconFor(ChatRoomType room) {
    switch (room) {
      case ChatRoomType.allCommittee:
        return Pixel.megaphone;
      case ChatRoomType.bphCoordinators:
        return Pixel.users;
      case ChatRoomType.divisionInternal:
        return Pixel.buildingcommunity;
      case ChatRoomType.coordinatorDirect:
        return Pixel.messagereply;
      case ChatRoomType.emergency:
        return Pixel.siren;
    }
  }

  static Color colorFor(ChatRoomType room) {
    switch (room) {
      case ChatRoomType.allCommittee:
        return AppColors.primary;
      case ChatRoomType.bphCoordinators:
        return AppColors.ink;
      case ChatRoomType.divisionInternal:
        return AppColors.success;
      case ChatRoomType.coordinatorDirect:
        return AppColors.warning;
      case ChatRoomType.emergency:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final role = c.auth.effectiveRole;
        final emergency = c.comms.activeEmergency(project.id);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const PixelSectionHeader(
              kicker: 'Komunikasi terpadu',
              title: 'Chat Hub',
              icon: Pixel.messagetext,
              color: AppColors.primary,
            ),
            Text(
              'Diskusi resmi tetap terhubung dengan proyek. Ruang yang terkunci '
              'mengikuti peran Anda dan divalidasi ulang oleh RLS backend.',
              style: AppText.caption,
            ),
            const SizedBox(height: 14),
            if (emergency != null) ...[
              PixelTag(
                label: 'Ada siaran darurat aktif',
                color: AppColors.danger,
                filled: true,
                icon: Pixel.siren,
              ),
              const SizedBox(height: 12),
            ],
            ...ChatRoomType.values.map((room) {
              final allowed = room.canAccess(role);
              final last = allowed ? c.comms.lastMessage(project.id, room) : null;
              final color = colorFor(room);
              final title = room == ChatRoomType.divisionInternal
                  ? '${room.label} • ${c.auth.effectiveDivision?.name ?? "-"}'
                  : room.label;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PixelCard(
                  onTap: allowed
                      ? () => pushAiemPage<void>(
                            context,
                            (_) => ChatRoomPage(room: room),
                          )
                      : () => showPixelSnack(
                            context,
                            'Ruang ini khusus Koordinator Divisi ke atas.',
                          ),
                  semanticLabel: room.label,
                  color: allowed ? AppColors.white : AppColors.paperDeep,
                  shadowColor: allowed ? color : AppColors.line,
                  child: Row(
                    children: [
                      PixelIconBox(
                        icon: allowed ? iconFor(room) : Pixel.lock,
                        color: allowed ? color : AppColors.muted,
                        outlined: !allowed,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.title.copyWith(
                                fontSize: 14,
                                color: allowed ? AppColors.ink : AppColors.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              last != null
                                  ? '${last.senderName.split(' ').first}: ${last.text}'
                                  : (allowed ? room.description : 'Terkunci untuk peran Anda'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.caption.copyWith(fontSize: 11.5),
                            ),
                          ],
                        ),
                      ),
                      if (last != null) ...[
                        const SizedBox(width: 8),
                        Text(Fmt.time(last.sentAt),
                            style: AppText.mono(size: 9.5, letterSpacing: 0.3)),
                      ],
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: 6),
            PixelCard(
              color: AppColors.warningSoft,
              borderColor: AppColors.warningDeep,
              shadow: 0,
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Pixel.infobox, size: 18, color: AppColors.warningDeep),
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
                            icon: Pixel.message,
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
                        icon: Pixel.send,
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
        : (mine ? AppColors.primarySoft : AppColors.white);
    final shadow = emergency ? AppColors.danger : (mine ? AppColors.primary : AppColors.ink);
    final personColor = PixelAvatar.colorFor(message.senderName);

    final bubble = ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * (mine ? 0.8 : 0.72),
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: PixelCard(
            color: bg,
            shadow: 2,
            shadowColor: shadow,
            padding: const EdgeInsets.fromLTRB(11, 8, 11, 9),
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
                            text: '  ${message.senderRoleLabel.toUpperCase()}',
                            style: AppText.mono(size: 9.5, letterSpacing: 0.8),
                          ),
                        ],
                      ),
                    ),
                  ),
                Text(message.text, style: AppText.body.copyWith(fontSize: 14)),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(Fmt.time(message.sentAt),
                        style: AppText.mono(size: 9, letterSpacing: 0.3)),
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
                          icon: Pixel.check,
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
