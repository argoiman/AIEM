import 'dart:async';

import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/rundown_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/modules/ai_rundown_generator_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Tab 3 — Rundown & F1 Delta Timing (README 17 & 23).
/// Koorlap mengendalikan live; Ketua dapat override; peran lain hanya melihat.
class RundownLiveView extends StatefulWidget {
  const RundownLiveView({super.key});

  @override
  State<RundownLiveView> createState() => _RundownLiveViewState();
}

class _RundownLiveViewState extends State<RundownLiveView> {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  bool _crewView = true;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _finish(AiemControllers c, RundownSession session) async {
    final delta = c.rundown.finishSession(session.id);
    if (delta == null || !mounted) return;
    showPixelSnack(
      context,
      'Sesi selesai • selisih ${Fmt.delta(delta)}',
      mascot: MascotPose.merayakan,
    );
    if (delta.inMinutes.abs() >= 1) {
      final shift = Duration(minutes: delta.inMinutes);
      final ok = await showPixelConfirm(
        context,
        title: 'Geser sesi berikutnya?',
        message:
            'Sesi "${session.title}" ${delta.isNegative ? "lebih cepat" : "terlambat"} '
            '${delta.inMinutes.abs()} menit. Geser jadwal sesi berikutnya sebesar '
            '${shift.isNegative ? "" : "+"}${shift.inMinutes} menit? '
            'Perubahan tercatat di Riwayat Perubahan Jadwal.',
        confirmLabel: 'Geser',
        variant: PixelButtonVariant.warning,
      );
      if (ok) {
        c.rundown.shiftFollowing(
          afterSessionId: session.id,
          shift: shift,
          reason: 'Penyesuaian sesi "${session.title}"',
        );
      }
    }
  }

  Future<void> _manualShift(AiemControllers c, RundownSession anchor) async {
    final minutes = await showPixelInputDialog(
      context,
      title: 'Geser Jadwal',
      label: 'Menit',
      confirmLabel: 'Lanjut',
      description: 'Negatif = maju & Positif = mundur.\nContoh: -5 akan memajukan 5 menit ke seluruh sesi selanjutnya.', // yeah -H
    );
    if (minutes == null || !mounted) return;
    final value = int.tryParse(minutes.replaceAll(' ', ''));
    if (value == null || value == 0) {
      showPixelSnack(context, 'Masukkan angka menit yang valid.');
      return;
    }
    final reason = await showPixelInputDialog(
      context,
      title: 'Alasan Perubahan',
      label: 'Alasan',
      confirmLabel: 'Geser',
      description: 'Contoh: narasumber terlambat',
    );
    if (reason == null || !mounted) return;
    final count = c.rundown.shiftFollowing(
      afterSessionId: anchor.id,
      shift: Duration(minutes: value),
      reason: reason,
    );
    showPixelSnack(context, '$count sesi digeser ${value > 0 ? "+" : ""}$value menit.');
  }

  void _showAddSessionSheet(AiemControllers c) {
    final project = c.auth.activeProject;
    if (project == null) return;
    final titleCtrl = TextEditingController();
    final timeCtrl = TextEditingController(text: '08:00');
    final durCtrl = TextEditingController(text: '45');
    final publicCtrl = TextEditingController();
    final crewCtrl = TextEditingController();
    String category = 'speaker';
    bool saving = false;

    const categories = [
      ('registration', 'Registrasi'),
      ('ceremony', 'Seremonial'),
      ('speaker', 'Materi / Narasumber'),
      ('break', 'Istirahat / Ishoma'),
      ('other', 'Lainnya'),
    ];

    showPixelSheet<void>(
      context,
      kicker: 'Jadwal WIB (UTC+7)',
      title: 'Tambah Sesi Rundown',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Sesi *',
                hintText: 'Contoh: Keynote Session — AI Engineering',
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Kategori Sesi'),
              items: categories
                  .map((e) => DropdownMenuItem(value: e.$1, child: Text(e.$2)))
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheetState(() => category = v);
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: timeCtrl,
                    keyboardType: TextInputType.datetime,
                    decoration: const InputDecoration(
                      labelText: 'Jam Mulai (WIB) *',
                      hintText: '08:00',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: durCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Durasi (menit) *',
                      hintText: '45',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: publicCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Umum (opsional)',
                hintText: 'Info untuk seluruh panitia & peserta',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: crewCtrl,
              decoration: const InputDecoration(
                labelText: 'Catatan Panitia Inti (opsional)',
                hintText: 'Cue teknis backstage / operator / MC',
              ),
            ),
            const SizedBox(height: 18),
            PixelButton(
              label: saving ? 'Menyimpan…' : 'Simpan Sesi (WIB)',
              icon: Iconsax.clock_copy,
              expand: true,
              onPressed: saving
                  ? null
                  : () async {
                      final title = titleCtrl.text.trim();
                      final parts = timeCtrl.text.trim().split(':');
                      final hh = parts.isNotEmpty ? int.tryParse(parts[0]) : null;
                      final mm = parts.length > 1 ? int.tryParse(parts[1]) : 0;
                      final dur = int.tryParse(durCtrl.text.trim()) ?? 45;
                      if (title.isEmpty || hh == null || hh < 0 || hh > 23) {
                        showPixelSnack(
                          context,
                          'Isi judul sesi dan jam WIB yang valid (contoh: 08:30).',
                        );
                        return;
                      }
                      setSheetState(() => saving = true);
                      try {
                        final ev = Fmt.toWib(project.eventDate);
                        await c.rundown.createSession(
                          title: title,
                          category: category,
                          plannedStartWib: DateTime(
                            ev.year,
                            ev.month,
                            ev.day,
                            hh,
                            (mm ?? 0).clamp(0, 59),
                          ),
                          durationMinutes: dur,
                          publicNote: publicCtrl.text.trim(),
                          crewNote: crewCtrl.text.trim(),
                        );
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            'Sesi "$title" (${timeCtrl.text.trim()} WIB) ditambahkan!',
                            mascot: MascotPose.merayakan,
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          showPixelSnack(
                            this.context,
                            e.toString().replaceFirst('Exception: ', ''),
                            mascot: MascotPose.sedih,
                          );
                        }
                      } finally {
                        if (sheetCtx.mounted) {
                          setSheetState(() => saving = false);
                        }
                      }
                    },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        final sessions = c.rundown.sessions(project.id);
        final live = c.rundown.liveSession(project.id);
        final next = c.rundown.nextSession(project.id);
        final canControl = c.rundown.canControl;
        final total = c.rundown.totalDelta(project.id, _now);
        final logs = c.rundown.logs(project.id);

        final doneCount =
            sessions.where((s) => s.state == SessionState.finished).length;

        if (sessions.isEmpty) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              EmptyStateBox(
                mascot: MascotPose.membawaJam,
                icon: Iconsax.clock_copy,
                title: 'Rundown belum dibuat',
                message:
                    'Susun sesi acara dalam Waktu Indonesia Barat (WIB) agar seluruh divisi dan timer live tersinkronisasi.',
                action: canControl
                    ? Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          PixelButton(
                            label: 'Buat dengan AI',
                            icon: Iconsax.magicpen_copy,
                            compact: true,
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const AiRundownGeneratorPage(),
                              ),
                            ),
                          ),
                          PixelButton(
                            label: 'Tambah Manual',
                            icon: Iconsax.add_copy,
                            variant: PixelButtonVariant.secondary,
                            compact: true,
                            onPressed: () => _showAddSessionSheet(c),
                          ),
                        ],
                      )
                    : null,
              ),
            ],
          );
        }

        return ListView(
          padding: AppSpace.page,
          children: [
            // ---------------- Total Event Delta Hero dengan Wave ----------------
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTheme.radiusHero),
              child: Container(
                decoration: BoxDecoration(
                  gradient: AppColors.heroGradient,
                  borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                  boxShadow: AppTheme.softShadow(AppColors.primary),
                ),
                child: Stack(
                  children: [
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: CardWaveAccent(height: 92),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                MonoKicker(
                                  'Selisih waktu acara',
                                  color: Colors.white.withValues(alpha: 0.78),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  Fmt.delta(total),
                                  style: AppText.pixel(
                                    size: 34,
                                    color: total.inSeconds > 60
                                        ? const Color(0xFFFFB4B4)
                                        : (total.inSeconds < -60
                                            ? const Color(0xFFA7F3D0)
                                            : AppColors.white),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  total.inSeconds > 60
                                      ? 'Acara berjalan lebih lambat dari rencana'
                                      : (total.inSeconds < -60
                                          ? 'Acara lebih cepat dari rencana'
                                          : 'Sesuai jadwal'),
                                  style: AppText.caption.copyWith(
                                    color: Colors.white.withValues(alpha: 0.86),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              const AiemMascotFloating(
                                pose: MascotPose.membawaJam,
                                height: 64,
                                floatDistance: 2.0,
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: live != null
                                      ? AppColors.danger
                                      : Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  Fmt.timeWibSeconds(_now),
                                  style: AppText.pixel(
                                    size: 12.5,
                                    color: AppColors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              MonoKicker(
                                '${live != null ? "ON-AIR • " : ""}$doneCount/${sessions.length} selesai',
                                color: Colors.white.withValues(alpha: 0.85),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PixelSegmented<bool>(
                    selected: _crewView,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => _crewView = v),
                    options: const [(true, 'Rundown Inti'), (false, 'Rundown Umum')],
                  ),
                ),
                if (canControl) ...[
                  const SizedBox(width: 8),
                  PixelButton(
                    label: 'AI',
                    icon: Iconsax.magicpen_copy,
                    compact: true,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AiRundownGeneratorPage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  PixelButton(
                    label: 'Sesi',
                    icon: Iconsax.add_copy,
                    variant: PixelButtonVariant.secondary,
                    compact: true,
                    onPressed: () => _showAddSessionSheet(c),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 6),
            if (!canControl)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: PixelTag(
                  label: 'Mode lihat • kendali live oleh Koorlap / Ketua',
                  icon: Iconsax.eye_copy,
                  color: AppColors.muted,
                ),
              ),
            const SizedBox(height: 12),

            // ---------------- Live control ----------------
            if (live != null)
              _LiveSessionPanel(
                session: live,
                now: _now,
                canControl: canControl,
                onFinish: () => _finish(c, live),
                onShift: () => _manualShift(c, live),
              )
            else if (next != null)
              PixelCard(
                surface: ClaySurface.raised,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    MonoKicker('Siap dimulai'),
                    const SizedBox(height: 4),
                    Text(next.title, style: AppText.title.copyWith(fontSize: 16)),
                    Text(
                      'Rencana ${Fmt.timeWib(next.plannedStart)} • ${next.plannedDuration.inMinutes} menit',
                      style: AppText.caption,
                    ),
                    if (canControl) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: PixelButton(
                              label: 'Mulai Sesi',
                              icon: Iconsax.play_circle_copy,
                              expand: true,
                              onPressed: () => c.rundown.startSession(next.id),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PixelButton(
                            label: 'Geser',
                            icon: Iconsax.clock_copy,
                            variant: PixelButtonVariant.secondary,
                            onPressed: () => _manualShift(c, next),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              )
            else
              EmptyStateBox(
                mascot: MascotPose.merayakan,
                icon: Iconsax.flag_copy,
                title: 'Rundown selesai',
                message: 'Semua sesi telah dijalankan.',
                action: canControl
                    ? PixelButton(
                        label: 'Ulang Gladi',
                        compact: true,
                        icon: Iconsax.refresh_copy,
                        variant: PixelButtonVariant.secondary,
                        onPressed: () => c.rundown.resetRehearsal(project.id),
                      )
                    : null,
              ),
            const SizedBox(height: 20),

            // ---------------- Session list (kartu terpisah modern) ----------------
            const PixelSectionHeader(
              kicker: 'Hari-H',
              title: 'Susunan Acara',
              icon: Iconsax.task_copy,
              color: AppColors.primary,
            ),
            for (var i = 0; i < sessions.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SessionRow(
                  session: sessions[i],
                  crewView: _crewView,
                  canEditReadiness:
                      canControl || c.auth.effectiveRole.isCoordinatorOrAbove,
                  onReadiness: (r) =>
                      c.rundown.setReadiness(sessions[i].id, r),
                ),
              ),

            // ---------------- Change log ----------------
            if (logs.isNotEmpty) ...[
              const SizedBox(height: 12),
              const PixelSectionHeader(
                kicker: 'Jejak perubahan',
                title: 'Riwayat Perubahan Jadwal',
                icon: Iconsax.clipboard_text_copy,
                color: AppColors.ink,
              ),
              PixelCard(
                shadow: 0,
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                child: Column(
                  children: logs.take(8).map((log) {
                    final shift = log.shift;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PixelTag(
                            label: '${shift.isNegative ? "" : "+"}${shift.inMinutes}m',
                            color: shift.isNegative ? AppColors.success : AppColors.danger,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${log.sessionTitle}: ${Fmt.time(log.oldStart)} → ${Fmt.time(log.newStart)} • ${log.reason} (${log.changedBy})',
                              style: AppText.caption.copyWith(color: AppColors.adaptiveInk),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _LiveSessionPanel extends StatelessWidget {
  final RundownSession session;
  final DateTime now;
  final bool canControl;
  final VoidCallback onFinish;
  final VoidCallback onShift;

  const _LiveSessionPanel({
    required this.session,
    required this.now,
    required this.canControl,
    required this.onFinish,
    required this.onShift,
  });

  @override
  Widget build(BuildContext context) {
    final remaining = session.remaining(now);
    final overtime = remaining.isNegative;
    final elapsed = now.difference(session.actualStart!);
    final progress = session.plannedDuration.inSeconds == 0
        ? 1.0
        : elapsed.inSeconds / session.plannedDuration.inSeconds;

    return PixelCard(
      surface: ClaySurface.raised,
      borderColor: AppColors.danger,
      color: overtime ? AppColors.dangerSoft : AppColors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PixelTag(
                label: overtime ? 'Overtime' : 'Live',
                color: AppColors.danger,
                filled: true,
                icon: Iconsax.record_copy,
              ),
              const Spacer(),
              MonoKicker('Mulai ${Fmt.time(session.actualStart!)}'),
            ],
          ),
          const SizedBox(height: 10),
          Text(session.title, style: AppText.title.copyWith(fontSize: 16)),
          const SizedBox(height: 10),
          Center(
            child: Text(
              '${overtime ? "+" : ""}${Fmt.clock(remaining)}',
              style: AppText.pixel(
                size: 44,
                color: overtime ? AppColors.dangerDeep : AppColors.navy,
              ),
            ),
          ),
          Center(
            child: MonoKicker(
              overtime ? 'Melewati durasi rencana' : 'Sisa waktu dari ${session.plannedDuration.inMinutes} menit',
            ),
          ),
          const SizedBox(height: 12),
          PixelProgressBar(
            value: progress,
            color: overtime ? AppColors.danger : AppColors.primary,
            trackColor: AppColors.adaptiveSurface,
            segments: 30,
          ),
          if (canControl) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: PixelButton(
                    label: 'Selesaikan',
                    icon: Iconsax.stop_circle_copy,
                    expand: true,
                    onPressed: onFinish,
                  ),
                ),
                const SizedBox(width: 8),
                PixelButton(
                  label: 'Geser',
                  icon: Iconsax.clock_copy,
                  variant: PixelButtonVariant.secondary,
                  onPressed: onShift,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  final RundownSession session;
  final bool crewView;
  final bool canEditReadiness;
  final ValueChanged<SessionReadiness> onReadiness;

  const _SessionRow({
    required this.session,
    required this.crewView,
    required this.canEditReadiness,
    required this.onReadiness,
  });

  Color get _readinessColor {
    switch (session.readiness) {
      case SessionReadiness.ready:
        return AppColors.success;
      case SessionReadiness.pending:
        return AppColors.warning;
      case SessionReadiness.issue:
        return AppColors.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = session.state;
    final delta = session.delta;
    final isLive = state == SessionState.live;
    final isDone = state == SessionState.finished;

    return PixelCard(
      color: isLive
          ? AppColors.dangerSoft
          : (isDone ? AppColors.surface : AppColors.white),
      borderColor: isLive ? AppColors.danger : AppColors.ink,
      shadow: isDone ? 0 : 2,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: isLive ? AppColors.danger : AppColors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  Fmt.time(session.plannedStart),
                  style: AppText.pixel(
                      size: 14, color: isLive ? AppColors.white : AppColors.navy),
                ),
                Text(
                  'WIB',
                  style: AppText.caption.copyWith(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: isLive ? const Color(0xCCFFFFFF) : AppColors.primary,
                  ),
                ),
                Text(
                  '${session.plannedDuration.inMinutes} mnt',
                  style: AppText.caption.copyWith(
                      fontSize: 11,
                      color: isLive ? const Color(0xE6FFFFFF) : AppColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (isLive) ...[
                      const PixelTag(
                        label: 'Live',
                        color: AppColors.danger,
                        icon: Iconsax.record_copy,
                      ),
                      const SizedBox(width: 6),
                    ],
                    Flexible(child: MonoKicker(session.category)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  session.title,
                  style: TextStyle(
                    fontFamily: AppFonts.body,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: isDone ? AppColors.muted : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  crewView ? session.crewNote : session.publicNote,
                  style: AppText.caption,
                ),
                if (crewView && session.picDivision.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(
                      children: [
                        const Icon(Iconsax.user_copy,
                            size: 13, color: AppColors.subtle),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text('PIC ${session.picDivision}',
                              style: AppText.caption.copyWith(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.adaptiveInk)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (delta != null)
                PixelTag(
                  label: Fmt.delta(delta),
                  color: delta.inSeconds > 60
                      ? AppColors.danger
                      : (delta.inSeconds < -60 ? AppColors.success : AppColors.muted),
                )
              else if (crewView)
                PopupMenuButton<SessionReadiness>(
                  enabled: canEditReadiness && !isDone,
                  tooltip: 'Ubah kesiapan',
                  onSelected: onReadiness,
                  itemBuilder: (_) => SessionReadiness.values
                      .map((r) => PopupMenuItem(value: r, child: Text(r.label)))
                      .toList(),
                  child: Row( // To row for keyboard arrow down icon -H
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PixelTag(label: session.readiness.label, color: _readinessColor),
                      if (canEditReadiness && !isDone) ...[
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down,
                          size: 16,
                          color: AppColors.muted,
                        ),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
