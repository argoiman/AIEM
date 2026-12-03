import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';

class DivisionWorkspaceView extends StatelessWidget {
  final AuthProjectController controller;
  final ProjectModel project;

  const DivisionWorkspaceView({
    super.key,
    required this.controller,
    required this.project,
  });

  Future<void> _showAddTaskDialog(
    BuildContext context,
    DivisionModel division,
  ) async {
    final titleController = TextEditingController();
    final picController = TextEditingController(
      text: controller.currentUser?.name ?? '',
    );
    bool hasReminder = false;
    bool forWholeDivision = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text('Tambah Tugas — ${division.name}'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      autofocus: true,
                      decoration: const InputDecoration(
                        labelText: 'Nama Tugas *',
                        hintText: 'Contoh: Verifikasi daftar peserta sesi pagi',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: picController,
                      decoration: const InputDecoration(
                        labelText: 'Penanggung Jawab (PIC)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Aktifkan pengingat lokal',
                        style: TextStyle(fontSize: 13),
                      ),
                      value: hasReminder,
                      onChanged: (val) {
                        setDialogState(() {
                          hasReminder = val ?? false;
                          if (!hasReminder) forWholeDivision = false;
                        });
                      },
                    ),
                    if (hasReminder)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Kirim pengingat ke seluruh anggota divisi',
                          style: TextStyle(fontSize: 13),
                        ),
                        value: forWholeDivision,
                        onChanged: (val) {
                          setDialogState(() {
                            forWholeDivision = val ?? false;
                          });
                        },
                      ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: () {
                    if (titleController.text.trim().isEmpty) return;
                    controller.addTask(
                      divisionId: division.id,
                      title: titleController.text,
                      assigneeName: picController.text,
                      hasReminder: hasReminder,
                      reminderForWholeDivision: forWholeDivision,
                    );
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Simpan Tugas'),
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
    final division = controller.effectiveDivision;
    if (division == null) {
      return const Center(
        child: Text('Divisi aktif tidak ditemukan pada proyek ini.'),
      );
    }

    final tasks = controller.tasksForDivision(project.id, division.id);
    final summary = controller.progressForDivision(division);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.cardBackground,
            borderRadius: BorderRadius.circular(8),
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
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    summary.formattedPercentage,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'Peran Anda: ${controller.effectiveRole.label} • Modul aktif: ${division.modules.length}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: summary.hasItems ? summary.percentage / 100.0 : 0.0,
                minHeight: 6,
                backgroundColor: AppTheme.surfaceBackground,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: division.modules
                    .map(
                      (module) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceBackground,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        child: Text(
                          module.label,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _showAddTaskDialog(context, division),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Tugas'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => UniversalActionModal.show(
                  context,
                  controller: controller,
                  initialType: division.modules.contains(
                    CapabilityModule.financeRab,
                  )
                      ? UniversalRequestType.rabProposal
                      : UniversalRequestType.letterRequest,
                ),
                child: const Text('Pengajuan Baru'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Checklist Tugas Divisi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (tasks.isEmpty)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: const Text(
              'Belum ada tugas untuk divisi ini. Gunakan tombol "Tambah Tugas" atau tunggu publikasi notulensi rapat.',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          )
        else
          ...tasks.map((task) => _buildTaskRow(task)),
        const SizedBox(height: 18),
        const Text(
          'Modul Kerja Terpasang pada Divisi Ini',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...division.modules
            .where((m) => m != CapabilityModule.taskChecklist)
            .map(
              (module) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      module.label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      module.shortDescription,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  Widget _buildTaskRow(TaskItem task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: task.isCompleted,
            onChanged: (_) => controller.toggleTaskCompletion(task.id),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      decoration: task.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                      color: task.isCompleted
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'PIC: ${task.assigneeName} • ${task.status.label} • ${task.source.label}'
                    '${task.hasReminder ? (task.reminderForWholeDivision ? " • Alarm Divisi" : " • Alarm PIC") : ""}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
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