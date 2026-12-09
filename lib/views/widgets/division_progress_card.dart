import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

class DivisionProgressCard extends StatelessWidget {
  final DivisionModel division;
  final DivisionProgressSummary summary;
  final int index;
  final bool highlight;
  final VoidCallback? onTap;

  const DivisionProgressCard({
    super.key,
    required this.division,
    required this.summary,
    this.index = 0,
    this.highlight = false,
    this.onTap,
  });

  Color get _progressColor {
    if (!summary.hasItems) return AppColors.muted;
    if (summary.percentage >= 75) return AppColors.green;
    if (summary.percentage >= 40) return AppColors.blue;
    return AppColors.red;
  }

  @override
  Widget build(BuildContext context) {
    final color = _progressColor;
    return PixelCard(
      onTap: onTap,
      semanticLabel: division.name,
      shadow: 3,
      shadowColor: highlight ? AppColors.blue : AppColors.ink,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                color: AppColors.accentAt(index),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  division.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 13.5),
                ),
              ),
              if (highlight) ...[
                const PixelTag(label: 'Divisi Anda', color: AppColors.blue),
                const SizedBox(width: 6),
              ],
              Text(
                summary.hasItems ? summary.formattedPercentage : '—',
                style: AppText.pixel(size: 14, color: color),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PixelProgressBar(
            value: summary.hasItems ? summary.percentage / 100 : 0,
            color: color,
            height: 10,
          ),
          const SizedBox(height: 6),
          Text(
            summary.hasItems
                ? 'Tugas ${summary.tasksCompleted}/${summary.tasksTotal} • Deliverable ${summary.deliverablesCompleted}/${summary.deliverablesTotal}'
                    '${division.coordinatorName != null ? ' • ${division.coordinatorName}' : ''}'
                : 'Belum ada tugas atau deliverable',
            style: AppText.mono(size: 10, letterSpacing: 0.3),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
