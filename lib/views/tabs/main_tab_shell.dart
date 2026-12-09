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
import 'package:pixelarticons/pixel.dart';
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
    _NavItem('Beranda', Pixel.home, AppColors.primary),
    _NavItem('Divisi Saya', Pixel.briefcase, AppColors.success),
    _NavItem('Rundown', Pixel.hourglass, AppColors.danger),
    _NavItem('Komunikasi', Pixel.messagetext, AppColors.warning),
    _NavItem('AI & Dokumen', Pixel.sparkle, AppColors.ink),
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
              title: const Text('MODE SIMULASI PERAN'),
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
                                const Icon(Pixel.check, size: 18, color: AppColors.ink),
                            ],
                          ),
                        ),
                      );
                    }),
                    if (divisions.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        icon: const Icon(Pixel.chevrondown, size: 20),
                        initialValue: selectedDivisionId,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'DIVISI UJI'),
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
            toolbarHeight: 74,
            titleSpacing: 4,
            leadingWidth: 64,
            leading: PixelBackButton(
              tooltip: 'Kembali ke daftar proyek',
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
                  style: AppText.title.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Container(width: 8, height: 8, color: role.color),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        '${role.shortLabel.toUpperCase()} • ${division?.name ?? "Semua Divisi"}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.mono(size: 9.5, letterSpacing: 0.6),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Mode Simulasi Peran',
                onPressed: () => _showSimulationDialog(c),
                icon: Icon(
                  auth.isSimulationMode
                      ? Pixel.spotlight
                      : Pixel.spotlight,
                  color: auth.isSimulationMode ? AppColors.danger : AppColors.ink,
                ),
              ),
              if (role.canInviteMember)
                IconButton(
                  tooltip: 'Buat Undangan',
                  onPressed: () => CreateInviteSheet.show(context),
                  icon: const Icon(Pixel.userplus),
                ),
            ],
          ),
          body: Column(
            children: [
              if (auth.isSimulationMode)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: const BoxDecoration(
                    color: AppColors.warning,
                    border: Border(bottom: AppTheme.inkBorder),
                  ),
                  child: Text(
                    'SIMULASI: ${role.label.toUpperCase()} — audit tetap atas nama ${auth.currentUser?.name ?? "-"}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.mono(size: 9.5, color: AppColors.ink, weight: FontWeight.w700),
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
          ),
        );
      },
    );
  }
}

class _PixelNavBar extends StatelessWidget {
  final List<_NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const _PixelNavBar({
    required this.items,
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(top: BorderSide(color: AppColors.ink, width: 2)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
          child: Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final active = index == currentIndex;
              final fg = active
                  ? AppColors.onAccent(item.color)
                  : AppColors.ink;
              return Expanded(
                child: Semantics(
                  button: true,
                  selected: active,
                  label: item.label,
                  child: GestureDetector(
                    key: ValueKey('nav-$index'),
                    behavior: HitTestBehavior.opaque,
                    onTap: () => onSelect(index),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 120),
                          width: 44,
                          height: 30,
                          decoration: BoxDecoration(
                            color: active ? item.color : Colors.transparent,
                            border: Border.all(
                              color: active ? AppColors.ink : Colors.transparent,
                              width: 1.5,
                            ),
                            boxShadow: active
                                ? const [
                                    BoxShadow(
                                      color: AppColors.ink,
                                      offset: Offset(2, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Icon(item.icon, size: 19, color: fg),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                            color: active ? AppColors.ink : AppColors.muted,
                          ),
                        ),
                      ],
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
