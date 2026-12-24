import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/universal_action_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/modules/ai_task_generator_page.dart';
import 'package:aiem/views/modules/finance_page.dart';
import 'package:aiem/views/modules/letters_page.dart';
import 'package:aiem/views/modules/module_placeholder_page.dart';
import 'package:aiem/views/modules/pubdok_page.dart';
import 'package:aiem/views/modules/blueprints_page.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:aiem/views/widgets/task_widgets.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

enum _WorkspaceSection { tasks, requests, modules }

/// Tab 2 — Divisi Saya (Dynamic Division Workspace).
/// Fitur yang tampil mengikuti modul aktif & tag fungsi divisi.
class DivisionWorkspaceView extends StatefulWidget {
  final ValueChanged<int> onNavigate;

  const DivisionWorkspaceView({super.key, required this.onNavigate});

  @override
  State<DivisionWorkspaceView> createState() => _DivisionWorkspaceViewState();
}

class _DivisionWorkspaceViewState extends State<DivisionWorkspaceView> {
  _WorkspaceSection _section = _WorkspaceSection.tasks;
  String? _browseDivisionId;
  bool _hideDone = false;

  void _openModule(BuildContext context, CapabilityModule module) {
    switch (module) {
      case CapabilityModule.taskChecklist:
        setState(() => _section = _WorkspaceSection.tasks);
      case CapabilityModule.financeRab:
        pushAiemPage<void>(context, (_) => const FinancePage());
      case CapabilityModule.publicationDocumentation:
        pushAiemPage<void>(context, (_) => const PubdokPage());
      case CapabilityModule.documentsLetters:
        pushAiemPage<void>(context, (_) => const LettersPage());
      case CapabilityModule.rundownCoordination:
        widget.onNavigate(2);
      case CapabilityModule.communication:
        widget.onNavigate(3);
      case CapabilityModule.blueprint2d:
        pushAiemPage<void>(context, (_) => const BlueprintPage());
      case CapabilityModule.logisticsInventory:
      case CapabilityModule.medicalP3k:
      case CapabilityModule.securityEmergency:
        pushAiemPage<void>(context, (_) => ModulePlaceholderPage(module: module));
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final auth = c.auth;
        final project = auth.activeProject!;
        final role = auth.effectiveRole;
        final ownDivision = auth.effectiveDivision;

        DivisionModel? division;
        if (_browseDivisionId != null && role.canViewAllProgress) {
          division = auth.divisionById(_browseDivisionId!);
        }
        division ??= ownDivision ??
            (project.divisions.isNotEmpty ? project.divisions.first : null);

        if (division == null) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              EmptyStateBox(
                mascot: MascotPose.bingung,
                icon: Iconsax.hierarchy_square_2_copy,
                title: 'Belum ada divisi',
                message: 'Ketua Pelaksana perlu membuat divisi terlebih dahulu.',
              ),
            ],
          );
        }

        final isOwn = division.id == ownDivision?.id;
        final summary = auth.progressForDivision(division);
        final tasks = auth.tasksForDivision(project.id, division.id)
            .where((t) => !t.isPendingRequest)
            .where((t) => !_hideDone || !(t.isCompleted || t.isCancelled))
            .toList()
          ..sort((a, b) {
            final done = (a.isCompleted ? 1 : 0).compareTo(b.isCompleted ? 1 : 0);
            if (done != 0) return done;
            final ad = a.dueDate ?? DateTime(2100);
            final bd = b.dueDate ?? DateTime(2100);
            return ad.compareTo(bd);
          });
        final incoming = auth.incomingRequests(division.id);
        final outgoing = auth.outgoingRequests(division.id);
        final canManage = role.canManageProject ||
            (isOwn && role.canManageDivisionTasks);
        final canToggle = isOwn || role.canManageProject;
        final members = project.members
            .where((m) => m.divisionId == division!.id && m.isActive)
            .toList();
        final index = project.divisions.indexOf(division);
        final accent = AppColors.identityAt(index < 0 ? 0 : index);

        return ListView(
          padding: AppSpace.page,
          children: [
            if (role.canViewAllProgress) ...[
              PixelSegmented<String>(
                selected: division.id,
                activeColor: accent,
                onChanged: (id) => setState(() => _browseDivisionId = id),
                options: project.divisions.map((d) => (d.id, d.name)).toList(),
              ),
              const SizedBox(height: 12),
            ],

            // ---------------- Header Hero dengan Wave ----------------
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
                      child: CardWaveAccent(height: 100),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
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
                                      division.isCoreLeadership
                                          ? 'Divisi Inti'
                                          : division.functionTags
                                              .map((t) => t.label)
                                              .join(' • '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.caption.copyWith(
                                        color:
                                            Colors.white.withValues(alpha: 0.78),
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      division.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppText.heading(
                                        size: 20,
                                        color: AppColors.white,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              AiemMascotFloating(
                                pose: division.isTreasury
                                    ? MascotPose.membawaKalkulator
                                    : (division
                                            .hasFunction(DivisionFunction.pubdok)
                                        ? MascotPose.membawaKamera
                                        : (division.hasFunction(
                                                DivisionFunction.acara)
                                            ? MascotPose.membawaJam
                                            : MascotPose.membawaMap)),
                                height: 68,
                                floatDistance: 2.5,
                              ),
                            ],
                          ),
                          if (isOwn) ...[
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Divisi Anda',
                                style: AppText.caption.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 6),
                          Text(
                            'Koordinator: ${division.coordinatorName ?? "belum ditunjuk"} • ${members.length} anggota',
                            style: AppText.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.82),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: PixelProgressBar(
                                  value: summary.hasItems
                                      ? summary.percentage / 100
                                      : 0,
                                  color: const Color(0xFFFFD8A8),
                                  trackColor:
                                      Colors.white.withValues(alpha: 0.22),
                                  height: 8,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                summary.hasItems
                                    ? summary.formattedPercentage
                                    : '—',
                                style: AppText.pixel(
                                  size: 16,
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tugas ${summary.tasksCompleted}/${summary.tasksTotal} • Deliverable kunci ${summary.deliverablesCompleted}/${summary.deliverablesTotal}',
                            style: AppText.caption.copyWith(
                              fontSize: 11.5,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          if (members.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: members
                                  .map(
                                    (m) => Tooltip(
                                      message: '${m.userName} • ${m.role.label}',
                                      child: PixelAvatar(
                                        initials:
                                            PixelAvatar.initialsOf(m.userName),
                                        color: PixelAvatar.colorFor(m.userName),
                                        size: 32,
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            PixelSegmented<_WorkspaceSection>(
              selected: _section,
              activeColor: AppColors.success,
              onChanged: (s) => setState(() => _section = s),
              options: [
                (_WorkspaceSection.tasks, 'Tugas (${tasks.length})'),
                (
                  _WorkspaceSection.requests,
                  'Permintaan${incoming.isEmpty ? "" : " • ${incoming.length}"}'
                ),
                (_WorkspaceSection.modules, 'Modul (${division.modules.length})'),
              ],
            ),
            const SizedBox(height: 14),
            ...switch (_section) {
              _WorkspaceSection.tasks => _buildTasks(
                  context, c, division, tasks, canManage, canToggle),
              _WorkspaceSection.requests =>
                _buildRequests(context, division, incoming, outgoing, canManage, isOwn),
              _WorkspaceSection.modules => _buildModules(context, division),
            },
          ],
        );
      },
    );
  }

  List<Widget> _buildTasks(
    BuildContext context,
    AiemControllers c,
    DivisionModel division,
    List<TaskItem> tasks,
    bool canManage,
    bool canToggle,
  ) {
    final deliverables = c.auth.deliverablesForDivision(
      division.projectId,
      division.id,
    );
    return [
      if (deliverables.isNotEmpty || (canManage && c.auth.isBackendConnected)) ...[
        PixelCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Iconsax.award_copy,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Deliverable Kunci (${deliverables.where((d) => d.isFulfilled).length}/${deliverables.length})',
                      style: AppText.title.copyWith(fontSize: 14),
                    ),
                  ),
                  if (canManage && c.auth.isBackendConnected)
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 32),
                      ),
                      onPressed: () async {
                        final title = await showPixelInputDialog(
                          context,
                          title: 'Tambah Deliverable Kunci',
                          label: 'Target output divisi',
                          hint: 'Contoh: Poster utama & kit publikasi',
                          confirmLabel: 'Tambah',
                        );
                        if (title == null || !context.mounted) return;
                        try {
                          await c.auth.createDeliverable(
                            projectId: division.projectId,
                            divisionId: division.id,
                            moduleKey: 'task_checklist',
                            title: title,
                          );
                          if (context.mounted) {
                            showPixelSnack(
                              context,
                              'Deliverable kunci ditambahkan.',
                              mascot: MascotPose.merayakan,
                            );
                          }
                        } catch (e) {
                          if (context.mounted) {
                            showPixelSnack(
                              context,
                              e.toString(),
                              mascot: MascotPose.sedih,
                            );
                          }
                        }
                      },
                      icon: const Icon(Iconsax.add_copy, size: 15),
                      label: const Text('Tambah'),
                    ),
                ],
              ),
              if (deliverables.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    'Belum ada deliverable kunci — progres dihitung 100% dari checklist tugas.',
                    style: AppText.caption,
                  ),
                )
              else
                ...deliverables.map(
                  (d) => InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: canToggle
                        ? () async {
                            try {
                              await c.auth.toggleDeliverable(
                                division.projectId,
                                division.id,
                                d,
                              );
                            } catch (e) {
                              if (context.mounted) {
                                showPixelSnack(
                                  context,
                                  e.toString(),
                                  mascot: MascotPose.sedih,
                                );
                              }
                            }
                          }
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            d.isFulfilled
                                ? Iconsax.tick_square
                                : Iconsax.stop_copy,
                            size: 20,
                            color: d.isFulfilled
                                ? AppColors.success
                                : AppColors.muted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              d.title,
                              style: AppText.body.copyWith(
                                fontSize: 13.5,
                                decoration: d.isFulfilled
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: d.isFulfilled
                                    ? AppColors.muted
                                    : AppColors.ink,
                              ),
                            ),
                          ),
                          if (canManage && c.auth.isBackendConnected)
                            IconButton(
                              tooltip: 'Hapus deliverable',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              onPressed: () async {
                                try {
                                  await c.auth.deleteDeliverable(
                                    division.projectId,
                                    division.id,
                                    d,
                                  );
                                } catch (e) {
                                  if (context.mounted) {
                                    showPixelSnack(
                                      context,
                                      e.toString(),
                                      mascot: MascotPose.sedih,
                                    );
                                  }
                                }
                              },
                              icon: const Icon(
                                Iconsax.trash_copy,
                                size: 16,
                                color: AppColors.danger,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
      Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _hideDone = !_hideDone),
              child: Row(
                children: [
                  Icon(
                    _hideDone ? Iconsax.tick_square_copy : Iconsax.stop_copy,
                    size: 18,
                    color: AppColors.ink,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Sembunyikan yang selesai',
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (c.auth.effectiveRole.canManageProject) ...[
            PixelButton(
              label: 'AI Tugas',
              icon: Iconsax.magic_star_copy,
              compact: true,
              variant: PixelButtonVariant.secondary,
              onPressed: () => pushAiemPage<void>(
                context,
                (_) => const AiTaskGeneratorPage(),
              ),
            ),
            const SizedBox(width: 8),
          ],
          if (canManage)
            PixelButton(
              label: 'Tugas',
              icon: Iconsax.add_copy,
              compact: true,
              onPressed: () => showAddTaskSheet(context, division),
            ),
        ],
      ),
      const SizedBox(height: 12),
      if (tasks.isEmpty)
        EmptyStateBox(
          mascot: MascotPose.membawaMap,
          icon: Iconsax.tick_square_copy,
          title: 'Checklist kosong',
          message: canManage
              ? 'Tambahkan tugas manual atau impor dari catatan rapat.'
              : 'Belum ada tugas untuk divisi ini.',
        )
      else
        ...tasks.map(
          (task) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TaskTile(
              task: task,
              canToggle: canToggle,
              onToggle: (_) => c.auth.toggleTaskCompletion(task.id),
              onTap: () => showTaskDetailSheet(context, task),
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildRequests(
    BuildContext context,
    DivisionModel division,
    List<TaskItem> incoming,
    List<TaskItem> outgoing,
    bool canManage,
    bool isOwn,
  ) {
    final auth = AiemScope.of(context).auth;
    return [
      Text(
        'Minta bantuan divisi lain tanpa langsung mengubah checklist mereka. '
        'Koordinator penerima memutuskan Terima (tunjuk PIC) atau Tolak (dengan alasan).',
        style: AppText.caption,
      ),
      const SizedBox(height: 12),
      if (isOwn)
        PixelButton(
          label: 'Minta Tugas ke Divisi Lain',
          icon: Iconsax.arrow_swap_horizontal_copy,
          expand: true,
          variant: PixelButtonVariant.secondary,
          onPressed: () => UniversalActionModal.show(
            context,
            initialType: UniversalRequestType.divisionTaskRequest,
            allowTypeSwitch: false,
          ),
        ),
      const SizedBox(height: 18),
      PixelSectionHeader(
        kicker: 'Menunggu keputusan',
        title: 'Masuk (${incoming.length})',
        icon: Iconsax.import_1_copy,
        color: AppColors.warningDeep,
      ),
      if (incoming.isEmpty)
        Text('Tidak ada permintaan masuk.', style: AppText.caption)
      else
        ...incoming.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TaskRequestCard(task: t, incoming: true, canRespond: canManage),
          ),
        ),
      const SizedBox(height: 16),
      PixelSectionHeader(
        kicker: 'Dari divisi ini',
        title: 'Keluar (${outgoing.length})',
        icon: Iconsax.export_3_copy,
        color: AppColors.primary,
      ),
      if (outgoing.isEmpty)
        Text('Belum pernah mengirim permintaan.', style: AppText.caption)
      else
        ...outgoing.map(
          (t) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: TaskRequestCard(
              task: t,
              incoming: false,
              canRespond: false,
              targetDivisionName: auth.divisionById(t.divisionId)?.name,
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildModules(BuildContext context, DivisionModel division) {
    if (division.modules.isEmpty) {
      return const [
        EmptyStateBox(
          mascot: MascotPose.bingung,
          icon: Iconsax.element_plus_copy,
          title: 'Belum ada modul aktif',
          message: 'Ketua dapat mengaktifkan modul saat membuat atau mengatur proyek.',
        ),
      ];
    }
    return [
      Text(
        'Modul aktif divisi ini. Fitur lain disembunyikan agar workspace tetap fokus.',
        style: AppText.caption,
      ),
      const SizedBox(height: 12),
      for (final module in division.modules) ...[
        PixelCard(
          onTap: () => _openModule(context, module),
          semanticLabel: module.label,
          surface: ClaySurface.raised,
          shadow: 2,
          padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
          child: Row(
            children: [
              PixelIconBox(icon: module.icon, color: module.color, size: 46),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.title.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      module.shortDescription,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.primarySoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Iconsax.arrow_right_3_copy,
                  size: 16,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
    ];
  }
}
