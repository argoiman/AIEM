import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';

/// Warna divisi pada proyek aktif (atau [project] bila diberikan).
Color divisionColorOf(
  BuildContext context, {
  String? id,
  String? name,
  ProjectModel? project,
}) {
  final p = project ?? AiemScope.of(context).auth.activeProject;
  return p?.divisionColor(id: id, name: name) ?? AppColors.muted;
}

/// Kotak warna kecil penanda divisi.
class DivisionSwatch extends StatelessWidget {
  final Color color;
  final double size;

  const DivisionSwatch({super.key, required this.color, this.size = 9});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Label divisi: kotak warna khas divisi + nama divisi berwarna,
/// opsional diikuti keterangan tambahan (misal pengaju atau kategori).
class DivisionLabel extends StatelessWidget {
  final String name;
  final String? divisionId;
  final String? trailing;
  final double size;
  final ProjectModel? project;

  const DivisionLabel({
    super.key,
    required this.name,
    this.divisionId,
    this.trailing,
    this.size = 9.5,
    this.project,
  });

  @override
  Widget build(BuildContext context) {
    final color = divisionColorOf(
      context,
      id: divisionId,
      name: name,
      project: project,
    );
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 5),
              child: DivisionSwatch(color: color, size: size),
            ),
          ),
          TextSpan(
            text: name,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: size + 1.5,
              color: AppColors.textOf(color),
              fontWeight: FontWeight.w600,
            ),
          ),
          if (trailing != null)
            TextSpan(
              text: ' • ${trailing!}',
              style: TextStyle(
                fontFamily: AppFonts.body,
                fontSize: size + 1.5,
                color: AppColors.muted,
              ),
            ),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// Isi item dropdown divisi: kotak warna + nama.
class DivisionMenuItemLabel extends StatelessWidget {
  final DivisionModel division;
  final ProjectModel project;

  const DivisionMenuItemLabel({
    super.key,
    required this.division,
    required this.project,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DivisionSwatch(color: project.divisionColor(id: division.id)),
        const SizedBox(width: 8),
        Flexible(child: Text(division.name, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
