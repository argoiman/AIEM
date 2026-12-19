import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Satu baris checklist tugas.
class TaskTile extends StatelessWidget {
  final TaskItem task;
  final bool canToggle;
  final VoidCallback? onTap;
  final ValueChanged<bool?>? onToggle;
  final bool showDivision;
  final String? divisionName;

  const TaskTile({
    super.key,
    required this.task,
    this.canToggle = true,
    this.onTap,
    this.onToggle,
    this.showDivision = false,
    this.divisionName,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final overdue = task.isOverdue(now);
    final dueSoon = task.isDueSoon(now);
    final due = task.dueDate;

    // Daftar tugas = permukaan datar (padat & mudah dipindai); tugas
    // terlambat diberi garis tepi bahaya selain label "Telat".
    return PixelCard(
      onTap: onTap,
      semanticLabel: task.title,
      surface: ClaySurface.flat,
      borderColor: overdue ? AppColors.danger : AppColors.ink,
      borderRadius: BorderRadius.circular(16),
      padding: const EdgeInsets.fromLTRB(4, 4, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: task.isCompleted,
            onChanged: canToggle && !task.isPendingRequest && !task.isCancelled
                ? onToggle
                : null,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (showDivision && divisionName != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: DivisionLabel(
                        name: divisionName!,
                        divisionId: task.divisionId,
                        size: 10.5,
                      ),
                    ),
                  Text(
                    task.title,
                    style: TextStyle(
                      fontFamily: AppFonts.body,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                      decoration: task.isCompleted || task.isCancelled
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: task.isCompleted || task.isCancelled
                          ? AppColors.muted
                          : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PixelTag(label: task.status.label, color: task.status.color),
                      if (due != null && !task.isCompleted && !task.isCancelled)
                        PixelTag(
                          label: Fmt.dueLabel(due, now: now),
                          color: overdue
                              ? AppColors.danger
                              : (dueSoon ? AppColors.warning : AppColors.muted),
                          filled: overdue,
                          icon: Iconsax.clock_copy,
                        ),
                      if (task.priority == TaskPriority.high)
                        const PixelTag(
                          label: 'Prioritas',
                          color: AppColors.danger,
                          icon: Iconsax.info_circle_copy,
                        ),
                      if (task.hasReminder)
                        Icon(
                          task.reminderForWholeDivision
                              ? Iconsax.notification_bing_copy
                              : Iconsax.notification_copy,
                          size: 15,
                          color: AppColors.muted,
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Iconsax.user_copy,
                              size: 13, color: AppColors.subtle),
                          const SizedBox(width: 4),
                          Text(
                            task.assigneeName,
                            style: AppText.caption.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kartu permintaan tugas antar-divisi.
class TaskRequestCard extends StatelessWidget {
  final TaskItem task;
  final bool incoming;
  final bool canRespond;
  final String? targetDivisionName;

  const TaskRequestCard({
    super.key,
    required this.task,
    required this.incoming,
    required this.canRespond,
    this.targetDivisionName,
  });

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final due = task.dueDate;
    return PixelCard(
      borderColor: incoming && task.isPendingRequest
          ? AppColors.warning
          : AppColors.ink,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                incoming ? Iconsax.import_1_copy : Iconsax.export_3_copy,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  incoming
                      ? 'Dari ${task.requestedByDivisionName ?? "-"}'
                      : 'Ke ${targetDivisionName ?? "-"}',
                  style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
                ),
              ),
              PixelTag(label: task.status.label, color: task.status.color),
            ],
          ),
          const SizedBox(height: 6),
          Text(task.title, style: AppText.title.copyWith(fontSize: 14.5)),
          if (task.description.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(task.description, style: AppText.caption),
          ],
          if (due != null) ...[
            const SizedBox(height: 4),
            Text('Deadline ${Fmt.date(due)} (${Fmt.dueLabel(due)})',
                style: AppText.caption),
          ],
          if (task.rejectionReason != null) ...[
            const SizedBox(height: 4),
            Text('Alasan: ${task.rejectionReason}',
                style: AppText.caption.copyWith(color: AppColors.danger)),
          ],
          if (incoming && task.isPendingRequest) ...[
            const SizedBox(height: 10),
            if (canRespond)
              Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Terima',
                      icon: Iconsax.tick_circle_copy,
                      compact: true,
                      expand: true,
                      variant: PixelButtonVariant.success,
                      onPressed: () async {
                        final pic = await showPixelInputDialog(
                          context,
                          title: 'Tunjuk PIC',
                          label: 'Nama penanggung jawab',
                          initial: auth.currentUser?.name ?? '',
                          confirmLabel: 'Terima',
                        );
                        if (pic == null) return;
                        auth.respondToTaskRequest(task.id,
                            accept: true, picName: pic);
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PixelButton(
                      label: 'Tolak',
                      icon: Iconsax.close_circle_copy,
                      compact: true,
                      expand: true,
                      variant: PixelButtonVariant.secondary,
                      onPressed: () async {
                        final reason = await showPixelInputDialog(
                          context,
                          title: 'Tolak Permintaan',
                          label: 'Alasan penolakan',
                          confirmLabel: 'Tolak',
                        );
                        if (reason == null) return;
                        auth.respondToTaskRequest(task.id,
                            accept: false, reason: reason);
                      },
                    ),
                  ),
                ],
              )
            else
              Text(
                'Menunggu keputusan Koordinator divisi.',
                style: AppText.caption.copyWith(fontStyle: FontStyle.italic),
              ),
          ],
        ],
      ),
    );
  }
}

/// Detail tugas + ubah status.
Future<void> showTaskDetailSheet(BuildContext context, TaskItem initial) {
  return showPixelSheet<void>(
    context,
    kicker: initial.source.label,
    title: 'Detail Tugas',
    builder: (_) => AiemBuilder(
      builder: (context, c) {
        final task = c.auth
                .tasksForProject(initial.projectId)
                .where((t) => t.id == initial.id)
                .firstOrNull ??
            initial;
        final division = c.auth.divisionById(task.divisionId);
        final due = task.dueDate;
        final canEdit = !task.isPendingRequest && !task.isCancelled;

        Widget row(String label, String value) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 96, child: Text(label, style: AppText.caption)),
                  Expanded(child: Text(value, style: AppText.body)),
                ],
              ),
            );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(task.title, style: AppText.title.copyWith(fontSize: 17)),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(task.description, style: AppText.caption),
            ],
            const SizedBox(height: 14),
            row('Divisi', division?.name ?? '-'),
            row('PIC', task.assigneeName),
            row('Deadline',
                due == null ? 'Tanpa deadline' : '${Fmt.dayDate(due)} (${Fmt.dueLabel(due)})'),
            row('Prioritas', task.priority.label),
            if (task.requestedByDivisionName != null)
              row('Diminta oleh', task.requestedByDivisionName!),
            row('Pengingat',
                !task.hasReminder
                    ? 'Tidak aktif'
                    : (task.reminderForWholeDivision ? 'Seluruh divisi' : 'PIC saja')),
            row('Diubah', '${task.updatedBy} â€¢ ${Fmt.relative(task.updatedAt)}'),
            const SizedBox(height: 8),
            Text('Ubah status', style: AppText.title.copyWith(fontSize: 14)),
            const SizedBox(height: 8),
            if (canEdit)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: TaskStatusExtension.workflow.map((status) {
                  final selected = task.status == status;
                  return PixelCard(
                    onTap: () => c.auth.updateTaskStatus(task.id, status),
                    semanticLabel: status.label,
                    surface: ClaySurface.flat,
                    color: selected
                        ? AppColors.softOf(status.color)
                        : AppColors.white,
                    borderColor: selected ? status.color : AppColors.ink,
                    borderRadius: BorderRadius.circular(12),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (selected) ...[
                          Icon(Iconsax.tick_circle_copy,
                              size: 15, color: AppColors.textOf(status.color)),
                          const SizedBox(width: 5),
                        ],
                        Text(
                          status.label,
                          style: TextStyle(
                            fontFamily: AppFonts.body,
                            fontSize: 13,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.textOf(status.color)
                                : AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              )
            else
              Text(
                task.isPendingRequest
                    ? 'Status dapat diubah setelah permintaan diterima.'
                    : 'Tugas sudah dibatalkan.',
                style: AppText.caption,
              ),
            if (canEdit && c.auth.effectiveRole.canManageDivisionTasks) ...[
              const SizedBox(height: 16),
              PixelButton(
                label: 'Batalkan Tugas',
                icon: Iconsax.forbidden_copy,
                variant: PixelButtonVariant.secondary,
                onPressed: () async {
                  final ok = await showPixelConfirm(
                    context,
                    title: 'Batalkan tugas?',
                    message:
                        'Tugas yang dibatalkan tidak dihitung dalam progres divisi.',
                    confirmLabel: 'Batalkan',
                    variant: PixelButtonVariant.danger,
                  );
                  if (ok) c.auth.updateTaskStatus(task.id, TaskStatus.cancelled);
                },
              ),
            ],
          ],
        );
      },
    ),
  );
}

/// Form tambah tugas manual.
Future<void> showAddTaskSheet(BuildContext context, DivisionModel division) {
  return showPixelSheet<void>(
    context,
    kicker: division.name,
    title: 'Tambah Tugas',
    color: AppColors.success,
    builder: (_) => _AddTaskForm(division: division),
  );
}

class _AddTaskForm extends StatefulWidget {
  final DivisionModel division;

  const _AddTaskForm({required this.division});

  @override
  State<_AddTaskForm> createState() => _AddTaskFormState();
}

class _AddTaskFormState extends State<_AddTaskForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _desc = TextEditingController();
  TextEditingController? _pic;
  DateTime? _due = DateTime.now().add(const Duration(days: 3));
  TaskPriority _priority = TaskPriority.medium;
  bool _reminder = false;
  bool _wholeDivision = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _pic?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final pic = _pic ??= TextEditingController(text: auth.currentUser?.name ?? '');

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _title,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama tugas *',
              hintText: 'Contoh: Verifikasi daftar peserta sesi pagi',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nama tugas wajib diisi' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'Deskripsi (opsional)'),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: pic,
            decoration: const InputDecoration(
              labelText: 'Penanggung jawab (PIC)',
              prefixIcon: Icon(Iconsax.user_copy, size: 18),
            ),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _due ?? DateTime.now(),
                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) setState(() => _due = picked);
            },
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Deadline',
                prefixIcon: Icon(Iconsax.calendar_1_copy, size: 18),
              ),
              child: Text(
                _due == null ? 'Tanpa deadline' : Fmt.dayDate(_due!),
                style: AppText.body,
              ),
            ),
          ),
          const SizedBox(height: 14),
          MonoKicker('Prioritas'),
          const SizedBox(height: 8),
          PixelSegmented<TaskPriority>(
            selected: _priority,
            onChanged: (p) => setState(() => _priority = p),
            activeColor: _priority.color,
            options: TaskPriority.values.map((p) => (p, p.label)).toList(),
          ),
          const SizedBox(height: 10),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Pengingat lokal', style: TextStyle(fontSize: 13)),
            subtitle: Text('Notifikasi di perangkat sebelum deadline',
                style: AppText.caption),
            value: _reminder,
            onChanged: (v) => setState(() {
              _reminder = v;
              if (!v) _wholeDivision = false;
            }),
          ),
          if (_reminder)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Kirim ke seluruh anggota divisi',
                  style: TextStyle(fontSize: 13)),
              value: _wholeDivision,
              onChanged: (v) => setState(() => _wholeDivision = v),
            ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Simpan Tugas',
            icon: Iconsax.tick_circle_copy,
            expand: true,
            onPressed: () {
              if (!(_formKey.currentState?.validate() ?? false)) return;
              final added = auth.addTask(
                divisionId: widget.division.id,
                title: _title.text,
                description: _desc.text,
                assigneeName: pic.text,
                dueDate: _due,
                priority: _priority,
                hasReminder: _reminder,
                reminderForWholeDivision: _wholeDivision,
              );

              if (!added) {
                showPixelSnack(
                  context,
                  'Tugas gagal ditambahkan. Periksa proyek dan divisi aktif.',
                  mascot: MascotPose.sedih,
                );
                return;
              }

              showPixelSnack(
                context,
                'Tugas ditambahkan ke checklist divisi.',
                mascot: MascotPose.merayakan,
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
    );
  }
}
