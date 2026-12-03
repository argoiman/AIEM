import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';

class DivisionProgressCard extends StatelessWidget {
  final DivisionModel division;
  final DivisionProgressSummary summary;
  final VoidCallback? onTap;

  const DivisionProgressCard({
    super.key,
    required this.division,
    required this.summary,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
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
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Text(
                  summary.formattedPercentage,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Koordinator: ${division.coordinatorName ?? "Belum ditetapkan"}',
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
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tugas: ${summary.tasksCompleted}/${summary.tasksTotal} selesai',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  'Deliverable: ${summary.deliverablesCompleted}/${summary.deliverablesTotal}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}