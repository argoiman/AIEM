import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Tab 4 — Komunikasi Terpadu: desain modern hangat dengan hero wave
/// dan kartu ruang percakapan interaktif sesuai hak akses peran.
class ChatHubView extends StatelessWidget {
  const ChatHubView({super.key});

  static IconData iconFor(ChatRoomType room) {
    switch (room) {
      case ChatRoomType.allCommittee:
        return Iconsax.volume_high_copy;
      case ChatRoomType.bphCoordinators:
        return Iconsax.crown_1_copy;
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
      case ChatRoomType.allCommittee:
        return AppColors.primary;
      case ChatRoomType.bphCoordinators:
        return AppColors.warning;
      case ChatRoomType.divisionInternal:
        return AppColors.teal;
      case ChatRoomType.coordinatorDirect:
        return AppColors.royalBlue;
      case ChatRoomType.emergency:
        return AppColors.danger;
    }
  }

  Widget _roomCard(
    BuildContext context,
    AiemControllers c,
    ChatRoomType room,
    ProjectRole role,
    String projectId,
    bool hasActiveEmergency,
  ) {
    final allowed = room.canAccess(role);
    final last = allowed ? c.comms.lastMessage(projectId, room) : null;
    final color = colorFor(room);
    final isEmergency = room == ChatRoomType.emergency;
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
        surface: allowed ? ClaySurface.raised : ClaySurface.flat,
        color: !allowed
            ? AppColors.surface.withValues(alpha: 0.72)
            : (isEmergency && hasActiveEmergency
                ? AppColors.dangerSoft
                : AppColors.white),
        borderColor: isEmergency && hasActiveEmergency
            ? AppColors.danger
            : (allowed ? AppColors.ink : AppColors.line),
        shadow: allowed ? 2 : 0,
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: allowed
                    ? AppColors.softOf(color)
                    : AppColors.paperDeep,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: allowed
                      ? color.withValues(alpha: 0.22)
                      : AppColors.line,
                ),
              ),
              child: Icon(
                allowed ? iconFor(room) : Iconsax.lock_copy,
                size: 22,
                color: allowed ? AppColors.textOf(color) : AppColors.muted,
              ),
            ),
            const SizedBox(width: 14),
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
                            fontSize: 15,
                            color: allowed ? AppColors.ink : AppColors.muted,
                          ),
                        ),
                      ),
                      if (last != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.adaptiveSurface,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            Fmt.time(last.sentAt),
                            style: AppText.caption.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    last != null
                        ? '${last.senderName.split(' ').first}: ${last.text}'
                        : (allowed
                            ? room.description
                            : 'Terkunci untuk peran Anda'),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      color: allowed ? AppColors.ink700 : AppColors.muted,
                      height: 1.38,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: allowed ? AppColors.primarySoft : AppColors.paperDeep,
                shape: BoxShape.circle,
              ),
              child: Icon(
                allowed
                    ? Iconsax.arrow_right_3_copy
                    : Iconsax.shield_cross_copy,
                size: 16,
                color: allowed ? AppColors.primary : AppColors.muted,
              ),
            ),
          ],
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
        final accessibleCount =
            ChatRoomType.values.where((r) => r.canAccess(role)).length;

        return ListView(
          padding: AppSpace.page,
          children: [
            // Hero Banner Komunikasi dengan Wave Organik
            ClipRRect(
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
                      child: CardWaveAccent(height: 92),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Chat Hub',
                                      style: AppText.heading(
                                        size: 21,
                                        color: AppColors.white,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      'Komunikasi real-time sesuai peran panitia',
                                      style: AppText.caption.copyWith(
                                        color: Colors.white
                                            .withValues(alpha: 0.86),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const AiemMascotFloating(
                                pose: MascotPose.megafon,
                                height: 72,
                                floatDistance: 2.5,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$accessibleCount/${ChatRoomType.values.length} ruang aktif',
                                  style: AppText.caption.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: emergency != null
                                      ? AppColors.danger
                                      : AppColors.teal.withValues(alpha: 0.35),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      emergency != null
                                          ? Iconsax.danger_copy
                                          : Iconsax.shield_tick_copy,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      emergency != null
                                          ? 'Siaran darurat aktif'
                                          : 'Kondisi aman',
                                      style: AppText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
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
            const SizedBox(height: 18),
            const PixelSectionHeader(
              kicker: 'Ketuk ruang untuk mulai berkoordinasi',
              title: 'Ruang Percakapan',
              icon: Iconsax.messages_2_copy,
              color: AppColors.primary,
            ),
            for (final room in ChatRoomType.values)
              _roomCard(
                context,
                c,
                room,
                role,
                project.id,
                emergency != null,
              ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.warning.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.warning.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Iconsax.info_circle_copy,
                      size: 17,
                      color: AppColors.warningDeep,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Siaran Darurat bukan pengganti layanan darurat resmi. '
                      'Untuk kondisi gawat darurat, hubungi 112 / 119.',
                      style: AppText.caption.copyWith(
                        color: AppColors.ink700,
                        height: 1.4,
                      ),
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
      showPixelSnack(
        context,
        'Pesan tidak terkirim: akses ruang ditolak.',
        mascot: MascotPose.sedih,
      );
      return;
    }
    _input.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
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
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 4),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Iconsax.danger_copy,
                        size: 16,
                        color: AppColors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Untuk laporan kejadian lapangan. Gunakan seperlunya.',
                          style: AppText.caption.copyWith(
                            color: AppColors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 24,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const AiemMascotFloating(
                                pose: MascotPose.megafon,
                                height: 132,
                                glowColor: AppColors.royalBlue,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Belum ada pesan',
                                style: AppText.heading(size: 18),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Mulai percakapan resmi di ruang ini. Pesan tersinkronisasi secara real-time.',
                                style: AppText.body.copyWith(
                                  fontSize: 13.5,
                                  color: AppColors.muted,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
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
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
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
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _send(c),
                            decoration: InputDecoration(
                              hintText: isEmergency
                                  ? 'Laporkan kejadian & lokasi…'
                                  : 'Tulis pesan ke tim…',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 10,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Material(
                          color:
                              isEmergency ? AppColors.danger : AppColors.primary,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _send(c),
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Iconsax.send_2_copy,
                                size: 20,
                                color: AppColors.white,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emergency = message.isEmergency;
    final bg = emergency
        ? (message.isResolved
            ? (isDark ? AppColors.darkSurface : AppColors.paperDeep)
            : (isDark
                ? AppColors.danger.withValues(alpha: 0.22)
                : AppColors.dangerSoft))
        : (mine
            ? AppColors.primary
            : (isDark ? AppColors.darkCard : AppColors.white));
    final onBubble = (mine && !emergency)
        ? AppColors.white
        : (isDark ? AppColors.darkInk : AppColors.ink);
    final metaColor = (mine && !emergency)
        ? const Color(0xCCFFFFFF)
        : (isDark ? AppColors.darkMuted : AppColors.muted);
    const r = Radius.circular(20);
    const tail = Radius.circular(6);
    final personColor = PixelAvatar.colorFor(message.senderName);

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * (mine ? 0.8 : 0.72),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(15, 11, 15, 11),
          decoration: BoxDecoration(
            color: (mine && !emergency) ? null : bg,
            gradient: (mine && !emergency) ? AppColors.warmCaramelGradient : null,
            borderRadius: mine
                ? const BorderRadius.only(
                    topLeft: r,
                    topRight: r,
                    bottomLeft: r,
                    bottomRight: tail,
                  )
                : const BorderRadius.only(
                    topLeft: tail,
                    topRight: r,
                    bottomLeft: r,
                    bottomRight: r,
                  ),
            border: (mine && !emergency)
                ? null
                : Border.all(
                    color: emergency
                        ? AppColors.danger.withValues(alpha: 0.4)
                        : (isDark ? AppColors.darkLine : AppColors.line),
                  ),
            boxShadow: isDark ? null : AppTheme.flatShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!mine)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          message.senderName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.heading(
                            size: 13.5,
                            color: AppColors.textOf(personColor),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.adaptiveSurface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          message.senderRoleLabel,
                          style: AppText.caption.copyWith(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                message.text,
                style: AppText.body.copyWith(
                  fontSize: 14,
                  color: onBubble,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    Fmt.time(message.sentAt),
                    style: AppText.caption.copyWith(
                      fontSize: 10.5,
                      color: metaColor,
                    ),
                  ),
                  if (emergency) ...[
                    const SizedBox(width: 8),
                    PixelTag(
                      label: message.isResolved ? 'Ditangani' : 'Aktif',
                      color: message.isResolved
                          ? AppColors.success
                          : AppColors.danger,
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PixelAvatar(
          initials: PixelAvatar.initialsOf(message.senderName),
          color: personColor,
          size: 36,
        ),
        const SizedBox(width: 10),
        Flexible(child: bubble),
      ],
    );
  }
}
