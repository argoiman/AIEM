
import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Ringkasan progres satu divisi: identitas warna divisi, persentase
/// gabungan, bar, serta rincian progres tugas dan deliverable.
///
/// [asRow] = true menggambar baris tanpa kartu (untuk daftar berkelompok).
class DivisionProgressCard extends StatelessWidget {
  final DivisionModel division;
  final DivisionProgressSummary summary;
  final int index;
  final bool highlight;
  final bool asRow;
  final VoidCallback? onTap;

  const DivisionProgressCard({
    super.key,
    required this.division,
    required this.summary,
    this.index = 0,
    this.highlight = false,
    this.asRow = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final level = ProgressLevel.of(summary.percentage);
    final textColor = summary.hasItems ? level.textColor : AppColors.muted;
    final identity = AppColors.identityAt(index);

    final taskPercentage = summary.tasksTotal == 0
        ? 0
        : (summary.tasksCompleted / summary.tasksTotal * 100).round();

    final deliverablePercentage = summary.deliverablesTotal == 0
        ? 0
        : (summary.deliverablesCompleted /
                summary.deliverablesTotal *
                100)
            .round();

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            DivisionSwatch(color: identity, size: 10),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                division.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title.copyWith(fontSize: 14.5),
              ),
            ),
            if (highlight) ...[
              const PixelTag(
                label: 'Divisi Anda',
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
            ],
            Text(
              summary.hasItems ? summary.formattedPercentage : '—',
              style: AppText.pixel(size: 15, color: textColor),
            ),
            if (onTap != null) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.subtle,
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: PixelProgressBar(
            value: summary.hasItems ? summary.percentage / 100 : 0,
            color: AppColors.navy,
            height: 6,
            trackColor: AppColors.surfaceMuted,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Text(
            summary.hasItems
                ? '${level.label} • '
                    'Tugas ${summary.tasksCompleted}/${summary.tasksTotal} '
                    '($taskPercentage%) • '
                    'Deliverable ${summary.deliverablesCompleted}/'
                    '${summary.deliverablesTotal} '
                    '($deliverablePercentage%)'
                    '${division.coordinatorName != null ? ' • ${division.coordinatorName}' : ''}'
                : 'Belum ada tugas atau deliverable',
            style: AppText.caption.copyWith(fontSize: 12),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    if (asRow) {
      final row = Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: content,
      );

      if (onTap == null) return row;

      return Semantics(
        button: true,
        label: division.name,
        child: InkWell(
          onTap: onTap,
          child: row,
        ),
      );
    }

    return PixelCard(
      onTap: onTap,
      semanticLabel: division.name,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: content,
    );
  }
}
