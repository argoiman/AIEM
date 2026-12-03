import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/auth/login_view.dart';
import 'package:aiem/views/auth/project_switcher_view.dart';

class AIEMApp extends StatefulWidget {
  final AuthProjectController? controller;

  const AIEMApp({
    super.key,
    this.controller,
  });

  @override
  State<AIEMApp> createState() => _AIEMAppState();
}

class _AIEMAppState extends State<AIEMApp> {
  late final AuthProjectController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AuthProjectController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${AppConstants.appName} - ${AppConstants.appFullName}',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.isAuthenticated) {
            return LoginView(controller: _controller);
          }

          final activeProject = _controller.activeProject;
          if (activeProject == null) {
            return ProjectSwitcherView(controller: _controller);
          }

          return _Day1ActiveProjectPreview(
            controller: _controller,
            project: activeProject,
          );
        },
      ),
    );
  }
}

class _Day1ActiveProjectPreview extends StatelessWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const _Day1ActiveProjectPreview({
    required this.controller,
    required this.project,
  });

  void _showGenerateInviteSheet(BuildContext context) {
    if (project.divisions.isEmpty) return;

    ProjectRole selectedRole =
        controller.effectiveRole == ProjectRole.ketuaPelaksana
            ? ProjectRole.koordinatorDivisi
            : ProjectRole.anggotaDivisi;
    String selectedDivisionId = controller.effectiveDivisionId ??
        project.divisions.first.id;

    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final allowedRoles =
                controller.effectiveRole == ProjectRole.ketuaPelaksana
                    ? const [
                        ProjectRole.koordinatorDivisi,
                        ProjectRole.anggotaDivisi,
                      ]
                    : const [ProjectRole.anggotaDivisi];

            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Buat Tautan / Token Undangan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ProjectRole>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: 'Peran Tujuan'),
                    items: allowedRoles
                        .map(
                          (role) => DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedRole = value);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedDivisionId,
                    decoration:
                        const InputDecoration(labelText: 'Divisi Tujuan'),
                    items: project.divisions
                        .map(
                          (div) => DropdownMenuItem(
                            value: div.id,
                            child: Text(div.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setModalState(() => selectedDivisionId = value);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      final created = controller.createInviteToken(
                        projectId: project.id,
                        targetRole: selectedRole,
                        divisionId: selectedDivisionId,
                      );
                      Navigator.of(sheetContext).pop();
                      InviteConfirmDialog.show(
                        context,
                        controller: controller,
                        initialToken: created.token,
                      );
                    },
                    child: const Text('Buat & Uji Token Undangan'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeDivision = controller.effectiveDivision;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Ganti Proyek',
          onPressed: controller.clearActiveProject,
          icon: const Icon(Icons.swap_horiz),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              project.name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            Text(
              '${controller.effectiveRole.label} • ${activeDivision?.name ?? "Semua Divisi"}',
              style: const TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          if (controller.effectiveRole.canInviteMember)
            IconButton(
              tooltip: 'Buat Undangan',
              onPressed: () => _showGenerateInviteSheet(context),
              icon: const Icon(Icons.person_add_alt_1_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mode Simulasi Peran',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Switch(
                      value: controller.isSimulationMode,
                      onChanged: controller.toggleSimulationMode,
                    ),
                  ],
                ),
                Text(
                  'Akun asli tercatat: ${controller.currentUser?.name ?? "-"} (identitas audit tetap dipertahankan).',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                if (controller.isSimulationMode) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<ProjectRole>(
                    initialValue: controller.effectiveRole,
                    decoration: const InputDecoration(
                      labelText: 'Uji Tampilan Sebagai Peran',
                    ),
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
                        controller.setSimulatedPersona(
                          role: role,
                          divisionId: controller.effectiveDivisionId,
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Daftar Divisi, Modul Aktif & Progress',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...project.divisions.map((division) {
            final summary = controller.progressForDivision(division);
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.cardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          division.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Text(
                        summary.formattedPercentage,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: summary.hasItems ? summary.percentage / 100.0 : 0.0,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tugas: ${summary.tasksCompleted}/${summary.tasksTotal} • Deliverable: ${summary.deliverablesCompleted}/${summary.deliverablesTotal}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: division.modules
                        .map(
                          (mod) => Chip(
                            label: Text(
                              mod.label,
                              style: const TextStyle(fontSize: 11),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}