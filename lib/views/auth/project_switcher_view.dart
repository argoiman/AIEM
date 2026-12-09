import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/create_project_wizard.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

/// Project Switcher: berpindah proyek seperti berpindah server
/// pada aplikasi komunitas (README 7.1).
class ProjectSwitcherView extends StatefulWidget {
  const ProjectSwitcherView({super.key});

  @override
  State<ProjectSwitcherView> createState() => _ProjectSwitcherViewState();
}

class _ProjectSwitcherViewState extends State<ProjectSwitcherView> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final auth = c.auth;
        final user = auth.currentUser;
        final projects =
            _showArchived ? auth.archivedProjects : auth.activeProjects;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 60,
            title: const AiemLogo(size: 24),
            actions: [
              IconButton(
                tooltip: 'Terima Undangan Proyek',
                onPressed: () => InviteConfirmDialog.show(context),
                icon: const Icon(Icons.link_rounded),
              ),
              IconButton(
                tooltip: 'Keluar Akun',
                onPressed: auth.logout,
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: GridPaperBackground(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 120),
              children: [
                if (user != null)
                  PixelCard(
                    color: AppColors.ink,
                    shadowColor: AppColors.blue,
                    child: Row(
                      children: [
                        PixelAvatar(
                          initials: user.initials,
                          color: AppColors.yellow,
                          size: 44,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              MonoKicker('Halo, panitia',
                                  color: AppColors.line),
                              const SizedBox(height: 3),
                              Text(
                                user.name,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                user.email,
                                style: const TextStyle(
                                  color: AppColors.line,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 20),
                MonoKicker('Pilih ruang kerja'),
                const SizedBox(height: 4),
                Text('PROYEK ACARA', style: AppText.pixel(size: 22)),
                const SizedBox(height: 6),
                Text(
                  'Role diatur per proyek — peran Anda bisa berbeda di setiap acara.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 14),
                PixelSegmented<bool>(
                  selected: _showArchived,
                  onChanged: (v) => setState(() => _showArchived = v),
                  options: [
                    (false, 'Aktif (${auth.activeProjects.length})'),
                    (true, 'Arsip (${auth.archivedProjects.length})'),
                  ],
                ),
                const SizedBox(height: 16),
                if (projects.isEmpty)
                  EmptyStateBox(
                    icon: _showArchived
                        ? Icons.inventory_2_outlined
                        : Icons.rocket_launch_outlined,
                    title: _showArchived
                        ? 'Belum ada arsip'
                        : 'Belum ada proyek aktif',
                    message: _showArchived
                        ? 'Proyek yang sudah selesai akan muncul di sini.'
                        : 'Buat proyek baru atau terima undangan dari Ketua / Koordinator.',
                  )
                else
                  ...List.generate(projects.length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _ProjectCard(
                        project: projects[index],
                        role: auth.roleIn(projects[index]),
                        index: index,
                        onTap: () => auth.selectProject(projects[index].id),
                      ),
                    );
                  }),
                const SizedBox(height: 4),
                PixelTag(
                  label: AppConstants.simulationNotice,
                  color: AppColors.muted,
                  icon: Icons.info_outline,
                ),
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 10),
              decoration: const BoxDecoration(
                color: AppColors.paper,
                border: Border(top: AppTheme.inkBorder),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Buat Proyek',
                      icon: Icons.add,
                      expand: true,
                      onPressed: () => pushAiemPage<void>(
                        context,
                        (_) => const CreateProjectWizard(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PixelButton(
                      label: 'Gabung',
                      icon: Icons.link_rounded,
                      variant: PixelButtonVariant.secondary,
                      expand: true,
                      onPressed: () => InviteConfirmDialog.show(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final ProjectModel project;
  final ProjectRole role;
  final int index;
  final VoidCallback onTap;

  const _ProjectCard({
    required this.project,
    required this.role,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accentAt(index);
    final isActive = project.status == ProjectStatus.active;

    return PixelCard(
      onTap: onTap,
      semanticLabel: project.name,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 10,
              decoration: BoxDecoration(
                color: accent,
                border: const Border(right: AppTheme.inkBorder),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: MonoKicker(
                            'Proyek ${(index + 1).toString().padLeft(2, '0')} • ${project.templateName}',
                          ),
                        ),
                        PixelTag(
                          label: isActive
                              ? Fmt.dueLabel(project.eventDate)
                              : 'Arsip',
                          color: isActive ? AppColors.green : AppColors.muted,
                          filled: isActive,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(project.name, style: AppText.title.copyWith(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      project.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        PixelTag(
                          label: role.label,
                          color: role.color,
                          icon: role.icon,
                        ),
                        PixelTag(
                          label: Fmt.date(project.eventDate),
                          icon: Icons.event_outlined,
                        ),
                        PixelTag(
                          label: '${project.divisions.length} divisi',
                          icon: Icons.account_tree_outlined,
                        ),
                      ],
                    ),
                    if (project.location != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.place_outlined,
                              size: 14, color: AppColors.muted),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              project.location!,
                              style: AppText.caption,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
