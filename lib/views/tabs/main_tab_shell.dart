import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/modules/notifications_sheet.dart';
import 'package:aiem/views/modules/profile_page.dart';
import 'package:aiem/views/tabs/ai_docs_vault_view.dart';
import 'package:aiem/views/tabs/chat_hub_view.dart';
import 'package:aiem/views/tabs/division_workspace_view.dart';
import 'package:aiem/views/tabs/home_command_view.dart';
import 'package:aiem/views/tabs/rundown_live_view.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class MainTabShell extends StatefulWidget {
  const MainTabShell({super.key});

  @override
  State<MainTabShell> createState() => _MainTabShellState();
}

class _NavItem {
  final String label;
  final IconData icon;
  final Color color;

  const _NavItem(this.label, this.icon, this.color);
}

class _MainTabShellState extends State<MainTabShell> {
  int _currentIndex = 0;
  final Set<String> _readNotifIds = {};

  static const _items = [
    _NavItem('Beranda', Iconsax.home_2_copy, AppColors.primary),
    _NavItem('Divisi Saya', Iconsax.briefcase_copy, AppColors.success),
    _NavItem('Rundown', Iconsax.timer_1_copy, AppColors.danger),
    _NavItem('Komunikasi', Iconsax.messages_2_copy, AppColors.warning),
    _NavItem('AI & Dokumen', Iconsax.magicpen_copy, AppColors.ink),
  ];

  void _goTo(int index) => setState(() => _currentIndex = index);

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return AiemBuilder(
      builder: (context, c) {
        final auth = c.auth;
        final project = auth.activeProject;
        if (project == null) return const SizedBox.shrink();
        final role = auth.effectiveRole;
        final division = auth.effectiveDivision;

        final pages = [
          HomeCommandView(onNavigate: _goTo),
          DivisionWorkspaceView(onNavigate: _goTo),
          const RundownLiveView(),
          const ChatHubView(),
          const AiDocsVaultView(),
        ];

        final notifs = buildProjectNotifications(c);
        final unreadNotifs =
            notifs.where((n) => !_readNotifIds.contains(n.id)).length;
        final user = auth.currentUser;

        return Scaffold(
          extendBody: true,
          backgroundColor: AppColors.adaptivePaper,
          appBar: AppBar(
            backgroundColor: AppColors.adaptivePaper,
            toolbarHeight: 74,
            titleSpacing: 6,
            leadingWidth: 68,
            leading: PixelBackButton(
              tooltip: auth.isSuperAdmin
                  ? 'Kembali ke Panel Admin'
                  : 'Kembali ke daftar proyek',
              onPressed: auth.clearActiveProject,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AiemBrandKicker(),
                const SizedBox(height: 3),
                Text(
                  project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(size: 16.5, color: AppColors.ink),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: role.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '${role.shortLabel} • ${division?.name ?? "Semua Divisi"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.caption.copyWith(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              // Tombol Notifikasi Interaktif dengan badge jumlah belum dibaca
              Stack(
                clipBehavior: Clip.none,
                children: [
                  PixelIconButton(
                    tooltip: 'Notifikasi',
                    size: 40,
                    onPressed: () => showNotificationsSheet(
                      context,
                      readIds: _readNotifIds,
                      onMarkRead: (id) =>
                          setState(() => _readNotifIds.add(id)),
                      onMarkAllRead: () => setState(() {
                        for (final n in notifs) {
                          _readNotifIds.add(n.id);
                        }
                      }),
                      onNavigateTab: _goTo,
                    ),
                    icon: Iconsax.notification_copy,
                  ),
                  if (unreadNotifs > 0)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: AppColors.adaptivePaper,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          unreadNotifs > 9 ? '9+' : '$unreadNotifs',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 6),
              if (role.canInviteMember) ...[
                PixelIconButton(
                  tooltip: 'Buat Undangan',
                  size: 40,
                  onPressed: () => CreateInviteSheet.show(context),
                  icon: Iconsax.user_add_copy,
                ),
                const SizedBox(width: 6),
              ],
              // Tombol Profil (foto profil / inisial)
              Tooltip(
                message: 'Profil & Tampilan',
                child: GestureDetector(
                  onTap: () => pushAiemPage(context, (_) => const ProfilePage()),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: PixelAvatar.colorFor(user?.id ?? user?.name ?? 'U'),
                      border: Border.all(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: c.prefs.hasAvatarFile
                        ? Image.file(
                            File(c.prefs.avatarPath!),
                            fit: BoxFit.cover,
                          )
                        : Center(
                            child: Text(
                              PixelAvatar.initialsOf(user?.name ?? 'U'),
                              style: const TextStyle(
                                fontFamily: AppFonts.body,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
          ),
          body: GridPaperBackground(child: pages[_currentIndex]),
          bottomNavigationBar: _FloatingNavBar(
            items: _items,
            currentIndex: _currentIndex,
            onSelect: _goTo,
            alerts: {
              if (c.comms.activeEmergency(project.id) != null) 3,
            },
          ),
        );
      },
    );
  }
}

/// Floating Bottom Navigation bergaya kapsul khas TARALOGI:
/// Permukaan putih mengambang dengan pil aktif violet (#635BFF) + bayangan lembut.
class _FloatingNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Set<int> alerts;

  const _FloatingNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.alerts = const {},
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Container(
              height: 70,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.adaptiveCard.withValues(alpha: 0.96),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.adaptiveLine),
                boxShadow: AppColors.darkMode ? null : AppTheme.floatingShadow,
              ),
              child: Row(
                children: List.generate(items.length, (index) {
                  final item = items[index];
                  final active = index == currentIndex;
                  final fg =
                      active ? AppColors.white : AppColors.adaptiveMuted;
                  return Expanded(
                    child: Semantics(
                      button: true,
                      selected: active,
                      label: alerts.contains(index)
                          ? '${item.label}, ada pemberitahuan penting'
                          : item.label,
                      child: GestureDetector(
                        key: ValueKey('nav-$index'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onSelect(index),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: active
                                ? AppColors.primary
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: active
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.34),
                                      blurRadius: 16,
                                      offset: const Offset(0, 5),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 6,
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(item.icon, size: 20, color: fg),
                                    const SizedBox(height: 3),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: AppFonts.body,
                                        fontSize: 10,
                                        letterSpacing: -0.2,
                                        fontWeight: active
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: fg,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (alerts.contains(index))
                                Positioned(
                                  right: 12,
                                  top: 8,
                                  child: Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: AppColors.danger,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: AppColors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
