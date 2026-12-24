import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/auth/create_project_wizard.dart';
import 'package:aiem/views/auth/invite_confirm_dialog.dart';
import 'package:aiem/views/modules/admin_panel_page.dart';
import 'package:aiem/views/modules/profile_page.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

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
              if (auth.isSuperAdmin) ...[
                PixelIconButton(
                  tooltip: 'Panel Admin',
                  onPressed: () =>
                      pushAiemPage(context, (_) => const AdminPanelPage()),
                  icon: Iconsax.shield_tick_copy,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
              ],
              PixelIconButton(
                tooltip: 'Profil & Tampilan',
                onPressed: () => pushAiemPage(context, (_) => const ProfilePage()),
                icon: Iconsax.user_edit_copy,
              ),
              const SizedBox(width: 8),
              PixelIconButton(
                tooltip: 'Terima Undangan Proyek',
                onPressed: () => InviteConfirmDialog.show(context),
                icon: Iconsax.link_21_copy,
              ),
              const SizedBox(width: 8),
              PixelIconButton(
                tooltip: 'Keluar Akun',
                onPressed: auth.logout,
                icon: Iconsax.logout_copy,
              ),
              const SizedBox(width: 14),
            ],
          ),
          body: GridPaperBackground(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(AppSpace.screen, 16, AppSpace.screen, 120),
              children: [
                if (user != null)
                  // Greeting Hero Card bergaya TARALOGI dengan gelombang organik hangat.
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
                            padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          PixelAvatar(
                                            initials: user.initials,
                                            color: PixelAvatar.colorFor(user.name),
                                            size: 42,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Halo, ${user.name.split(' ').first}',
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: AppText.heading(
                                                    size: 18,
                                                    color: AppColors.white,
                                                    weight: FontWeight.w800,
                                                  ),
                                                ),
                                                Text(
                                                  user.email,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: AppText.caption.copyWith(
                                                    color: Colors.white
                                                        .withValues(alpha: 0.82),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: auth.isBackendConnected
                                                  ? AppColors.teal
                                                      .withValues(alpha: 0.35)
                                                  : Colors.white
                                                      .withValues(alpha: 0.2),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  auth.isBackendConnected
                                                      ? Iconsax.cloud_connection_copy
                                                      : Iconsax.tick_circle_copy,
                                                  size: 13,
                                                  color: Colors.white,
                                                ),
                                                const SizedBox(width: 5),
                                                Text(
                                                  auth.isBackendConnected
                                                      ? 'Terhubung'
                                                      : 'Siap',
                                                  style: AppText.caption.copyWith(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.18),
                                              borderRadius:
                                                  BorderRadius.circular(999),
                                            ),
                                            child: Text(
                                              '${auth.activeProjects.length} aktif • ${auth.archivedProjects.length} arsip',
                                              style: AppText.caption.copyWith(
                                                color: Colors.white,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const AiemMascotFloating(
                                  pose: MascotPose.menyapa,
                                  height: 76,
                                  floatDistance: 2.5,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                MonoKicker('Pilih ruang kerja'),
                const SizedBox(height: 4),
                Text('Proyek Acara', style: AppText.heading(size: 24)),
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
                    mascot: _showArchived ? MascotPose.membawaMap : MascotPose.menyapa,
                    icon: _showArchived
                        ? Iconsax.archive_book_copy
                        : Iconsax.calendar_add_copy,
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
              ],
            ),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 14, 10),
              decoration: BoxDecoration(
                color: AppColors.adaptiveCard,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(28)),
                border: AppColors.darkMode
                    ? Border(top: BorderSide(color: AppColors.darkLine))
                    : null,
                boxShadow: AppColors.darkMode
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.08),
                          blurRadius: 24,
                          offset: const Offset(0, -6),
                        ),
                      ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Buat Proyek',
                      icon: Iconsax.add_copy,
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
                      icon: Iconsax.link_21_copy,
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
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.softOf(accent),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Iconsax.calendar_1_copy,
                              size: 19, color: AppColors.textOf(accent)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MonoKicker(
                            'Proyek ${(index + 1).toString().padLeft(2, '0')} • ${project.templateName}',
                          ),
                        ),
                        PixelTag(
                          label: isActive
                              ? Fmt.dueLabel(project.eventDate)
                              : 'Arsip',
                          color: isActive ? AppColors.success : AppColors.muted,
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
                          icon: Iconsax.calendar_1_copy,
                        ),
                        PixelTag(
                          label: '${project.divisions.length} divisi',
                          icon: Iconsax.hierarchy_square_2_copy,
                        ),
                      ],
                    ),
                    if (project.location != null) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Iconsax.location_copy,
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
