import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/division_progress_card.dart';
import 'package:aiem/views/widgets/universal_action_modal.dart';

class HomeCommandView extends StatelessWidget {
  final AuthProjectController controller;
  final ProjectModel project;
  final VoidCallback onNavigateToDivisionTab;

  const HomeCommandView({
    super.key,
    required this.controller,
    required this.project,
    required this.onNavigateToDivisionTab,
  });

  String _countdownLabel(DateTime eventDate) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(eventDate.year, eventDate.month, eventDate.day);
    final diff = target.difference(today).inDays;

    if (diff > 0) return 'H-$diff menuju pelaksanaan';
    if (diff == 0) return 'Hari pelaksanaan acara (Hari-H)';
    return 'Selesai (${diff.abs()} hari lalu)';
  }

  @override
  Widget build(BuildContext context) {
    final requests = controller.requestsForProject(project.id);
    final logs = controller.auditLogs
        .where((log) => log.projectId == project.id)
        .take(5)
        .toList();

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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _countdownLabel(project.eventDate),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Text(
                    project.templateName,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                project.description,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              const Divider(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _metricCell(
                      label: 'Total Divisi',
                      value: '${project.divisions.length}',
                    ),
                  ),
                  Expanded(
                    child: _metricCell(
                      label: 'Anggota Terdaftar',
                      value: '${project.members.length}',
                    ),
                  ),
                  Expanded(
                    child: _metricCell(
                      label: 'Status Siaran',
                      value: 'Normal',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => UniversalActionModal.show(
                  context,
                  controller: controller,
                  initialType: UniversalRequestType.letterRequest,
                ),
                child: const Text('Ajukan Surat'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => UniversalActionModal.show(
                  context,
                  controller: controller,
                  initialType: UniversalRequestType.reimbursement,
                ),
                child: const Text('Reimbursement'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Text(
          'Progress Seluruh Divisi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...project.divisions.map((division) {
          final summary = controller.progressForDivision(division);
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: DivisionProgressCard(
              division: division,
              summary: summary,
              onTap: onNavigateToDivisionTab,
            ),
          );
        }),
        const SizedBox(height: 12),
        const Text(
          'Antrean Pengajuan Lintas Divisi',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        if (requests.isEmpty)
          const Text(
            'Belum ada pengajuan surat, RAB, atau reimbursement.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          )
        else
          ...requests.take(4).map(
                (req) => Container(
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              req.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          Text(
                            req.type.label,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${req.divisionName} • ${req.statusLabel}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        if (logs.isNotEmpty) ...[
          const SizedBox(height: 12),
          const Text(
            'Log Aktivitas & Audit Identitas',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: logs
                  .map(
                    (log) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        '• [${log.actorUserName}${log.simulatedRole != null ? " (Simulasi: ${log.simulatedRole!.label})" : ""}] ${log.action}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricCell({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}