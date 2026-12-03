import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/create_project_wizard.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';

class ProjectSwitcherView extends StatefulWidget {
  final AuthProjectController controller;

  const ProjectSwitcherView({
    super.key,
    required this.controller,
  });

  @override
  State<ProjectSwitcherView> createState() => _ProjectSwitcherViewState();
}

class _ProjectSwitcherViewState extends State<ProjectSwitcherView> {
  bool _showArchived = false;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  ProjectRole _userRoleInProject(ProjectModel project) {
    final userId = widget.controller.currentUser?.id;
    for (final member in project.members) {
      if (member.userId == userId) {
        return member.role;
      }
    }
    return ProjectRole.anggotaDivisi;
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.controller.currentUser;
    final projects = _showArchived
        ? widget.controller.archivedProjects
        : widget.controller.activeProjects;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Proyek Acara'),
        actions: [
          IconButton(
            tooltip: 'Terima Undangan Proyek',
            onPressed: () => InviteConfirmDialog.show(
              context,
              controller: widget.controller,
            ),
            icon: const Icon(Icons.link),
          ),
          IconButton(
            tooltip: 'Keluar Akun',
            onPressed: widget.controller.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: AppTheme.cardBackground,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (user != null)
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        child: Text(user.initials),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              '${user.email} • ${AppConstants.simulationNotice}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    ChoiceChip(
                      label: Text(
                        'Proyek Aktif (${widget.controller.activeProjects.length})',
                      ),
                      selected: !_showArchived,
                      onSelected: (_) => setState(() => _showArchived = false),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(
                        'Arsip Proyek (${widget.controller.archivedProjects.length})',
                      ),
                      selected: _showArchived,
                      onSelected: (_) => setState(() => _showArchived = true),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: projects.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        _showArchived
                            ? 'Belum ada proyek yang selesai atau diarsipkan.'
                            : 'Belum ada proyek aktif. Buat proyek baru atau terima undangan.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: projects.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final project = projects[index];
                      final role = _userRoleInProject(project);
                      return InkWell(
                        onTap: () => widget.controller.selectProject(project.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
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
                                      project.name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: project.status ==
                                              ProjectStatus.active
                                          ? AppTheme.secondaryColor
                                              .withValues(alpha: 0.12)
                                          : AppTheme.surfaceBackground,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: AppTheme.borderColor,
                                      ),
                                    ),
                                    child: Text(
                                      project.status.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: project.status ==
                                                ProjectStatus.active
                                            ? AppTheme.secondaryColor
                                            : AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                project.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 12,
                                runSpacing: 6,
                                children: [
                                  _metaBadge(
                                    Icons.badge_outlined,
                                    role.label,
                                  ),
                                  _metaBadge(
                                    Icons.event_outlined,
                                    _formatDate(project.eventDate),
                                  ),
                                  _metaBadge(
                                    Icons.account_tree_outlined,
                                    '${project.divisions.length} Divisi',
                                  ),
                                  if (project.location != null)
                                    _metaBadge(
                                      Icons.place_outlined,
                                      project.location!,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CreateProjectWizard(
                controller: widget.controller,
              ),
            ),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Buat Proyek Baru'),
      ),
    );
  }

  Widget _metaBadge(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppTheme.textSecondary),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}