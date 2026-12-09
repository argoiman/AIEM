import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/division_label.dart';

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

  @override
  Widget build(BuildContext context) {
    final level = ProgressLevel.of(summary.percentage);
    final textColor = summary.hasItems ? level.textColor : AppColors.muted;
    return PixelCard(
      onTap: onTap,
      semanticLabel: division.name,
      // Bayangan keras memakai warna khas divisi agar mudah dibedakan.
      shadow: 4,
      shadowColor: AppColors.identityAt(index),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DivisionSwatch(color: AppColors.identityAt(index), size: 12),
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
                const PixelTag(label: 'Divisi Anda', color: AppColors.primary),
                const SizedBox(width: 6),
              ],
              Text(
                summary.hasItems ? summary.formattedPercentage : '—',
                style: AppText.pixel(size: 14, color: textColor),
              ),
            ],
          ),
          const SizedBox(height: 8),
          PixelProgressBar(
            value: summary.hasItems ? summary.percentage / 100 : 0,
            // Bar progres divisi memakai warna teks utama (#1E293B).
            color: AppColors.ink,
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
