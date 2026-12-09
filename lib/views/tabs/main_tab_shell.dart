import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/tabs/ai_docs_vault_view.dart';
import 'package:aiem/views/tabs/chat_hub_view.dart';
import 'package:aiem/views/tabs/division_workspace_view.dart';
import 'package:aiem/views/tabs/home_command_view.dart';
import 'package:aiem/views/tabs/rundown_live_view.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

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

  static const _items = [
    _NavItem('Beranda', Iconsax.home_2_copy, AppColors.primary),
    _NavItem('Divisi Saya', Iconsax.briefcase_copy, AppColors.success),
    _NavItem('Rundown', Iconsax.timer_1_copy, AppColors.danger),
    _NavItem('Komunikasi', Iconsax.messages_2_copy, AppColors.warning),
    _NavItem('AI & Dokumen', Iconsax.magicpen_copy, AppColors.ink),
  ];

  void _goTo(int index) => setState(() => _currentIndex = index);

  void _showSimulationDialog(AiemControllers c) {
    final auth = c.auth;
    final project = auth.activeProject;
    if (project == null) return;
    final divisions = project.divisions;
    ProjectRole selectedRole = auth.effectiveRole;
    String? selectedDivisionId = auth.effectiveDivisionId ??
        (divisions.isNotEmpty ? divisions.first.id : null);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Mode Simulasi Peran'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Untuk pengujian/demo. Log audit tetap tercatat atas nama '
                      '${auth.currentUser?.name ?? "-"}.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 14),
                    MonoKicker('Peran uji'),
                    const SizedBox(height: 8),
                    ...ProjectRole.values.map((role) {
                      final active = role == selectedRole;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PixelCard(
                          onTap: () => setDialogState(() => selectedRole = role),
                          semanticLabel: role.label,
                          shadow: active ? 3 : 0,
                          shadowColor: role.color,
                          color: active ? AppColors.softOf(role.color) : AppColors.white,
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              Icon(role.icon, size: 18, color: AppColors.ink),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(role.label, style: AppText.title.copyWith(fontSize: 13)),
                                    Text(role.summary, style: AppText.caption.copyWith(fontSize: 11)),
                                  ],
                                ),
                              ),
                              if (active)
                                const Icon(Iconsax.tick_circle_copy, size: 18, color: AppColors.ink),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (divisions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
                        initialValue: selectedDivisionId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Divisi uji'),
                        items: divisions
                            .map((d) => DropdownMenuItem(
                                  value: d.id,
                                  child: DivisionMenuItemLabel(division: d, project: project),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setDialogState(() => selectedDivisionId = v);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                if (auth.isSimulationMode)
                  TextButton(
                    onPressed: () {
                      auth.toggleSimulationMode(false);
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Matikan'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                PixelButton(
                  label: 'Terapkan',
                  compact: true,
                  onPressed: () {
                    auth.setSimulatedPersona(
                      role: selectedRole,
                      divisionId: selectedDivisionId,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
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

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 76,
            titleSpacing: 6,
            leadingWidth: 68,
            leading: PixelBackButton(
              tooltip: 'Kembali ke daftar proyek',
              onPressed: auth.clearActiveProject,
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AiemBrandKicker(),
                const SizedBox(height: 4),
                Text(
                  project.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(size: 16, color: AppColors.navy),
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
                        style: AppText.caption.copyWith(fontSize: 11.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              PixelIconButton(
                tooltip: 'Mode Simulasi Peran',
                onPressed: () => _showSimulationDialog(c),
                icon: Iconsax.user_octagon_copy,
                color: auth.isSimulationMode ? AppColors.warning : AppColors.navy,
              ),
              if (role.canInviteMember) ...[
                const SizedBox(width: 8),
                PixelIconButton(
                  tooltip: 'Buat Undangan',
                  onPressed: () => CreateInviteSheet.show(context),
                  icon: Iconsax.user_add_copy,
                ),
              ],
              const SizedBox(width: 14),
            ],
          ),
          body: Column(
            children: [
              if (auth.isSimulationMode)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: const BoxDecoration(color: AppColors.warningSoft),
                  child: Text(
                    'Simulasi: ${role.label} — audit tetap atas nama ${auth.currentUser?.name ?? "-"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(color: AppColors.warningDeep, fontWeight: FontWeight.w600),
                  ),
                ),
              Expanded(
                child: GridPaperBackground(child: pages[_currentIndex]),
              ),
            ],
          ),
          bottomNavigationBar: _PixelNavBar(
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

/// Navigasi bawah: lima tujuan tetap berlabel. Tujuan aktif ditandai sumur
/// biru langit tertanam + ikon/label navy; titik merah menandai tujuan yang
/// memiliki notifikasi penting (misal siaran darurat aktif).
class _PixelNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Set<int> alerts;

  const _PixelNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
    this.alerts = const {},
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: AppColors.navy.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final active = index == currentIndex;
              final fg = active ? AppColors.navy : AppColors.muted;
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
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 56),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOut,
                                width: 52,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.sky
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(item.icon, size: 21, color: fg),
                              ),
                              if (alerts.contains(index))
                                Positioned(
                                  right: 10,
                                  top: 3,
                                  child: Container(
                                    width: 9,
                                    height: 9,
                                    decoration: BoxDecoration(
                                      color: AppColors.danger,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                          color: AppColors.white, width: 1.5),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppFonts.body,
                              fontSize: 10,
                              letterSpacing: -0.2,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: fg,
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
    );
  }
}
