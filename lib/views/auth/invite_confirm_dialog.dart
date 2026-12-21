import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/division_label.dart';

/// Dialog konfirmasi undangan (README 9.2). Penerima wajib memeriksa
/// proyek, peran, dan divisi sebelum menekan "Terima Join".
class InviteConfirmDialog extends StatefulWidget {
  final String? initialToken;

  const InviteConfirmDialog({super.key, this.initialToken});

  static Future<void> show(BuildContext context, {String? initialToken}) {
    return showDialog<void>(
      context: context,
      builder: (_) => InviteConfirmDialog(initialToken: initialToken),
    );
  }

  @override
  State<InviteConfirmDialog> createState() => _InviteConfirmDialogState();
}

class _InviteConfirmDialogState extends State<InviteConfirmDialog> {
  TextEditingController? _tokenController;
  String? _errorMessage;

  TextEditingController _tokenFor(BuildContext context) {
    return _tokenController ??= TextEditingController(
      text: widget.initialToken ??
          (AiemScope.of(context).auth.availableSampleInvites.isNotEmpty
              ? AiemScope.of(context).auth.availableSampleInvites.first.token
              : ''),
    );
  }

  @override
  void dispose() {
    _tokenController?.dispose();
    super.dispose();
  }

  void _handleAcceptJoin() {
    final auth = AiemScope.of(context).auth;
    final result = auth.acceptInviteToken(_tokenController?.text ?? '');
    if (result.isValid) {
      showPixelSnack(
        context,
        'Berhasil bergabung ke proyek melalui undangan.',
        mascot: MascotPose.merayakan,
      );
      Navigator.of(context).pop();
      return;
    }
    setState(() => _errorMessage = result.errorMessage);
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final tokenController = _tokenFor(context);
    final preview = auth.findInviteByToken(tokenController.text);

    return AlertDialog(
      title: const Text('Terima undangan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tempel token dari tautan undangan, lalu periksa detailnya sebelum bergabung.',
              style: AppText.caption,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: tokenController,
              textCapitalization: TextCapitalization.characters,
              style: AppText.mono(size: 13, color: AppColors.ink),
              decoration: const InputDecoration(
                labelText: 'Token undangan',
                hintText: 'AIEM-KOOR-ACARA-2026',
              ),
              onChanged: (_) => setState(() => _errorMessage = null),
            ),
            if (auth.availableSampleInvites.isNotEmpty) ...[
              const SizedBox(height: 10),
              MonoKicker('Token uji (ketuk untuk mengisi)', size: 9.5),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: auth.availableSampleInvites.map((invite) {
                  return GestureDetector(
                    onTap: () => setState(() {
                      tokenController.text = invite.token;
                      _errorMessage = null;
                    }),
                    child: PixelTag(label: invite.token, color: AppColors.primary),
                  );
                }).toList(),
              ),
            ],
            if (preview != null) ...[
              const SizedBox(height: 14),
              PixelCard(
                shadow: 3,
                shadowColor: preview.targetRole.color,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MonoKicker('Undangan dari ${preview.invitedByName}', size: 9.5),
                    const SizedBox(height: 4),
                    Text(preview.projectName, style: AppText.title),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        PixelTag(
                          label: preview.targetRole.label,
                          color: preview.targetRole.color,
                          icon: preview.targetRole.icon,
                        ),
                        PixelTag(
                          label: preview.divisionName,
                          icon: Iconsax.hierarchy_square_2_copy,
                        ),
                        PixelTag(
                          label: 'Berlaku s.d. ${Fmt.dateTime(preview.expiresAt)}',
                          icon: Iconsax.clock_copy,
                          color: AppColors.muted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              PixelCard(
                color: AppColors.dangerSoft,
                borderColor: AppColors.danger,
                shadow: 0,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    const Icon(Iconsax.warning_2_copy,
                        color: AppColors.danger, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: AppText.caption.copyWith(color: AppColors.danger),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        PixelButton(
          label: 'Terima Join',
          compact: true,
          onPressed: _handleAcceptJoin,
        ),
      ],
    );
  }
}

/// Lembar pembuatan tautan undangan berjenjang:
/// Ketua → Koordinator Divisi, Koordinator → Anggota divisinya.
class CreateInviteSheet extends StatefulWidget {
  const CreateInviteSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showPixelSheet<void>(
      context,
      kicker: 'Undangan berjenjang',
      title: 'Buat Tautan Undangan',
      color: AppColors.success,
      builder: (_) => const CreateInviteSheet(),
    );
  }

  @override
  State<CreateInviteSheet> createState() => _CreateInviteSheetState();
}

class _CreateInviteSheetState extends State<CreateInviteSheet> {
  ProjectRole? _role;
  String? _divisionId;
  String? _createdToken;

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final project = auth.activeProject;
    if (project == null) return const SizedBox.shrink();
    final myRole = auth.effectiveRole;

    final allowedRoles = <ProjectRole>[
      if (myRole.canInviteCoordinator) ProjectRole.koordinatorDivisi,
      if (myRole.canInviteMember) ProjectRole.anggotaDivisi,
    ];
    if (allowedRoles.isEmpty) {
      return const EmptyStateBox(
        mascot: MascotPose.sedih,
        icon: Iconsax.lock_copy,
        title: 'Tidak memiliki akses',
        message: 'Hanya Ketua dan Koordinator Divisi yang dapat membuat undangan.',
      );
    }

    final role = _role ?? allowedRoles.first;
    // Koordinator hanya boleh mengundang ke divisinya sendiri.
    final divisions = myRole == ProjectRole.koordinatorDivisi
        ? project.divisions
            .where((d) => d.id == auth.effectiveDivisionId)
            .toList()
        : project.divisions;
    if (divisions.isEmpty) {
      return const EmptyStateBox(
        mascot: MascotPose.bingung,
        icon: Iconsax.hierarchy_square_2_copy,
        title: 'Divisi tidak ditemukan',
        message: 'Anda belum terdaftar di divisi mana pun pada proyek ini.',
      );
    }
    final divisionId = (_divisionId != null &&
            divisions.any((d) => d.id == _divisionId))
        ? _divisionId!
        : divisions.first.id;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MonoKicker('Peran tujuan'),
        const SizedBox(height: 8),
        PixelSegmented<ProjectRole>(
          selected: role,
          onChanged: (r) => setState(() {
            _role = r;
            _createdToken = null;
          }),
          options: allowedRoles.map((r) => (r, r.label)).toList(),
        ),
        const SizedBox(height: 14),
        DropdownButtonFormField<String>(
          icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
          initialValue: divisionId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Divisi tujuan'),
          items: divisions
              .map((d) => DropdownMenuItem(
                value: d.id,
                child: DivisionMenuItemLabel(division: d, project: project),
              ))
              .toList(),
          onChanged: (v) => setState(() {
            _divisionId = v;
            _createdToken = null;
          }),
        ),
        const SizedBox(height: 10),
        Text(
          'Tautan berlaku 2 hari, terikat pada divisi tujuan, dan tidak dapat menaikkan hak menjadi Ketua.',
          style: AppText.caption,
        ),
        const SizedBox(height: 16),
        if (_createdToken != null) ...[
          PixelCard(
            color: AppColors.successSoft,
            borderColor: AppColors.success,
            shadowColor: AppColors.success,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MonoKicker('Token dibuat', color: AppColors.success),
                const SizedBox(height: 4),
                SelectableText(
                  _createdToken!,
                  style: AppText.pixel(size: 18, color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                Text('aiem.app/invite/${_createdToken!}', style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        PixelButton(
          label: 'Buat Tautan',
          icon: Iconsax.link_21_copy,
          expand: true,
          onPressed: () {
            final invite = auth.createInviteToken(
              projectId: project.id,
              targetRole: role,
              divisionId: divisionId,
            );
            setState(() => _createdToken = invite.token);
          },
        ),
      ],
    );
  }
}
