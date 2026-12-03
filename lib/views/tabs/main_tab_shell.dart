import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/tabs/ai_docs_vault_view.dart';
import 'package:aiem/views/tabs/chat_hub_view.dart';
import 'package:aiem/views/tabs/division_workspace_view.dart';
import 'package:aiem/views/tabs/home_command_view.dart';
import 'package:aiem/views/tabs/rundown_live_view.dart';

class MainTabShell extends StatefulWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const MainTabShell({
    super.key,
    required this.controller,
    required this.project,
  });

  @override
  State<MainTabShell> createState() => _MainTabShellState();
}

class _MainTabShellState extends State<MainTabShell> {
  int _currentIndex = 0;

  void _showSimulationDialog() {
    final divisions = widget.project.divisions;
    ProjectRole selectedRole = widget.controller.effectiveRole;
    String? selectedDivisionId = widget.controller.effectiveDivisionId ??
        (divisions.isNotEmpty ? divisions.first.id : null);

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Mode Simulasi Peran'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Identitas audit tetap tercatat atas nama ${widget.controller.currentUser?.name ?? "-"}.',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ProjectRole>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'Peran Uji'),
                    items: ProjectRole.values
                        .map(
                          (role) => DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                        )
                        .toList(),
                    onChanged: (role) {
                      if (role != null) {
                        setDialogState(() => selectedRole = role);
                      }
                    },
                  ),
                  if (divisions.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDivisionId,
                      decoration:
                          const InputDecoration(labelText: 'Divisi Uji'),
                      items: divisions
                          .map(
                            (div) => DropdownMenuItem(
                              value: div.id,
                              child: Text(div.name),
                            ),
                          )
                          .toList(),
                      onChanged: (divId) {
                        if (divId != null) {
                          setDialogState(() => selectedDivisionId = divId);
                        }
                      },
                    ),
                  ],
                ],
              ),
              actions: [
                if (widget.controller.isSimulationMode)
                  TextButton(
                    onPressed: () {
                      widget.controller.toggleSimulationMode(false);
                      Navigator.of(dialogContext).pop();
                    },
                    child: const Text('Matikan Simulasi'),
                  ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    widget.controller.setSimulatedPersona(
                      role: selectedRole,
                      divisionId: selectedDivisionId,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Terapkan'),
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
    final activeDivision = widget.controller.effectiveDivision;
    final pages = [
      HomeCommandView(
        controller: widget.controller,
        project: widget.project,
        onNavigateToDivisionTab: () => setState(() => _currentIndex = 1),
      ),
      DivisionWorkspaceView(
        controller: widget.controller,
        project: widget.project,
      ),
      RundownLiveView(
        controller: widget.controller,
        project: widget.project,
      ),
      ChatHubView(
        controller: widget.controller,
        project: widget.project,
      ),
      AiDocsVaultView(
        controller: widget.controller,
        project: widget.project,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Ganti Proyek',
          onPressed: widget.controller.clearActiveProject,
          icon: const Icon(Icons.swap_horiz),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.project.name,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            Text(
              '${widget.controller.effectiveRole.label} • ${activeDivision?.name ?? "Semua Divisi"}'
              '${widget.controller.isSimulationMode ? " [Simulasi]" : ""}',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mode Simulasi Peran',
            onPressed: _showSimulationDialog,
            icon: Icon(
              widget.controller.isSimulationMode
                  ? Icons.manage_accounts
                  : Icons.manage_accounts_outlined,
            ),
          ),
          if (widget.controller.effectiveRole.canInviteMember)
            IconButton(
              tooltip: 'Undangan Proyek',
              onPressed: () => InviteConfirmDialog.show(
                context,
                controller: widget.controller,
              ),
              icon: const Icon(Icons.person_add_alt_1_outlined),
            ),
        ],
      ),
      body: Column(
        children: [
          const Divider(),
          Expanded(child: pages[_currentIndex]),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.borderColor)),
        ),
        child: NavigationBar(
          selectedIndex: _currentIndex,
          backgroundColor: AppTheme.cardBackground,
          elevation: 0,
          onDestinationSelected: (index) {
            setState(() => _currentIndex = index);
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.work_outline),
              selectedIcon: Icon(Icons.work),
              label: 'Divisi Saya',
            ),
            NavigationDestination(
              icon: Icon(Icons.schedule_outlined),
              selectedIcon: Icon(Icons.schedule),
              label: 'Rundown',
            ),
            NavigationDestination(
              icon: Icon(Icons.forum_outlined),
              selectedIcon: Icon(Icons.forum),
              label: 'Komunikasi',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'AI & Dokumen',
            ),
          ],
        ),
      ),
    );
  }
}