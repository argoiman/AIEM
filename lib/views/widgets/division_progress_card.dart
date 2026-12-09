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
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Ikon bulat berwarna khas divisi agar mudah dibedakan.
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.softOf(AppColors.identityAt(index)),
                  shape: BoxShape.circle,
                ),
                child: DivisionSwatch(
                    color: AppColors.identityAt(index), size: 12),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  division.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.title.copyWith(fontSize: 14),
                ),
              ),
              if (highlight) ...[
                const PixelTag(label: 'Divisi Anda', color: AppColors.primary),
                const SizedBox(width: 6),
              ],
              Text(
                summary.hasItems ? summary.formattedPercentage : '—',
                style: AppText.heading(size: 15, color: textColor, weight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PixelProgressBar(
            value: summary.hasItems ? summary.percentage / 100 : 0,
            // Bar progres divisi memakai warna teks utama (#1E293B).
            color: AppColors.ink,
            height: 8,
            trackColor: AppColors.line,
          ),
          const SizedBox(height: 8),
          Text(
            summary.hasItems
                ? 'Tugas ${summary.tasksCompleted}/${summary.tasksTotal} • Deliverable ${summary.deliverablesCompleted}/${summary.deliverablesTotal}'
                    '${division.coordinatorName != null ? ' • ${division.coordinatorName}' : ''}'
                : 'Belum ada tugas atau deliverable',
            style: AppText.caption.copyWith(fontSize: 11.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
