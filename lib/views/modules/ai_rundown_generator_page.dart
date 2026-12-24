import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class _RundownSessionDraft {
  final String id;
  String title;
  String category;
  String startTimeWib;
  int durationMinutes;
  String picDivision;
  bool leaderRequired;
  String publicNotes;
  String coreNotes;
  bool isManual;
  bool accepted;

  _RundownSessionDraft({
    required this.id,
    required this.title,
    required this.category,
    required this.startTimeWib,
    required this.durationMinutes,
    required this.picDivision,
    this.leaderRequired = false,
    required this.publicNotes,
    required this.coreNotes,
    this.isManual = false,
    this.accepted = true,
  });

  String get endTimeWib {
    final parts = startTimeWib.split(':');
    final hh = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 8 : 8;
    final mm = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    final totalMin = hh * 60 + mm + durationMinutes;
    final eh = (totalMin ~/ 60) % 24;
    final em = totalMin % 60;
    return '${eh.toString().padLeft(2, '0')}:${em.toString().padLeft(2, '0')}';
  }
}

/// Generator Rundown Acara Otomatis berbasis SatarVen AI (WIB · 2 Lapis).
class AiRundownGeneratorPage extends StatefulWidget {
  const AiRundownGeneratorPage({super.key});

  @override
  State<AiRundownGeneratorPage> createState() => _AiRundownGeneratorPageState();
}

class _AiRundownGeneratorPageState extends State<AiRundownGeneratorPage> {
  final _formKey = GlobalKey<FormState>();
  final _overviewCtrl = TextEditingController();
  final _startCtrl = TextEditingController(text: '08:00');
  final _endCtrl = TextEditingController(text: '15:00');
  final _techNotesCtrl = TextEditingController();

  String _eventType = 'Seminar / Talkshow';
  int _participants = 300;
  final Set<String> _segments = {
    'Registrasi & Coffee',
    'Pembukaan & Sambutan',
    'Keynote / Materi Utama',
    'Diskusi Panel / Q&A',
    'Ishoma / Istirahat',
    'Sesi Foto & Penutupan',
  };

  bool _initialized = false;
  bool _isGenerating = false;
  bool _isApplying = false;
  bool _replaceExisting = false;
  String? _jobId;
  String? _providerUsed;
  String? _aiSummary;
  final List<_RundownSessionDraft> _drafts = [];

  static const _eventTypes = [
    'Seminar / Talkshow',
    'PKKMB / Orientasi',
    'Workshop / Pelatihan',
    'Lomba / Kompetisi',
    'Festival / Pentas',
    'Rapat Kerja / Musyawarah',
  ];

  static const _timePresets = [
    ('08:00', '12:30', 'Pagi–Siang'),
    ('08:00', '15:00', 'Full Day'),
    ('09:00', '17:00', 'Seharian'),
    ('13:00', '18:00', 'Siang–Sore'),
  ];

  static const _participantPresets = [100, 250, 300, 500, 1000];

  static const _segmentOptions = [
    'Registrasi & Coffee',
    'Pembukaan & Sambutan',
    'Keynote / Materi Utama',
    'Diskusi Panel / Q&A',
    'Ice Breaking / Games',
    'Ishoma / Istirahat',
    'Workshop / Praktik',
    'Penyerahan Plakat / Hadiah',
    'Sesi Foto & Penutupan',
  ];

  static const _categoryMeta = {
    'registration': ('Registrasi', AppColors.sky),
    'ceremony': ('Seremonial', AppColors.primary),
    'speaker': ('Materi / Narasumber', AppColors.success),
    'break': ('Istirahat / Ishoma', AppColors.warning),
    'other': ('Lainnya', AppColors.muted),
  };

  @override
  void dispose() {
    _overviewCtrl.dispose();
    _startCtrl.dispose();
    _endCtrl.dispose();
    _techNotesCtrl.dispose();
    super.dispose();
  }

  void _initFromProject(ProjectModel project) {
    if (_initialized) return;
    _initialized = true;
    _overviewCtrl.text = project.description.isNotEmpty
        ? project.description
        : '${project.name} di ${project.location}.';
  }

  String _normalizeCategory(String raw) {
    final v = raw.toLowerCase().trim();
    if (_categoryMeta.containsKey(v)) return v;
    if (v.contains('reg')) return 'registration';
    if (v.contains('cerem') || v.contains('buka') || v.contains('tutup')) {
      return 'ceremony';
    }
    if (v.contains('speak') || v.contains('materi') || v.contains('panel')) {
      return 'speaker';
    }
    if (v.contains('break') || v.contains('ishoma') || v.contains('istirahat')) {
      return 'break';
    }
    return 'other';
  }

  String _normalizeTime(String raw) {
    final cleaned = raw.trim().replaceAll('.', ':');
    final match = RegExp(r'(\d{1,2}):(\d{2})').firstMatch(cleaned);
    if (match == null) return '08:00';
    final h = (int.tryParse(match.group(1)!) ?? 8).clamp(0, 23);
    final m = (int.tryParse(match.group(2)!) ?? 0).clamp(0, 59);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  Future<void> _generate(AiemControllers c) async {
    if (!_formKey.currentState!.validate()) return;
    final project = c.auth.activeProject;
    if (project == null) return;
    final token = await c.auth.getAccessToken();
    if (token == null || c.auth.apiClient == null) {
      if (!mounted) return;
      showPixelSnack(
        context,
        'Sesi login backend diperlukan untuk AI Rundown.',
        mascot: MascotPose.sedih,
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final resp = await c.auth.apiClient!.post(
        '/projects/${project.id}/ai/rundown/generate',
        accessToken: token,
        body: {
          'event_overview': _overviewCtrl.text.trim(),
          'event_type': _eventType,
          'start_time_wib': _normalizeTime(_startCtrl.text),
          'end_time_wib': _normalizeTime(_endCtrl.text),
          'target_participants': _participants,
          'required_segments': _segments.toList(),
          'technical_notes': _techNotesCtrl.text.trim(),
        },
      );

      final parsed = <_RundownSessionDraft>[];
      String? summary;
      String? jobId;
      String? provider;
      if (resp is Map<String, dynamic>) {
        jobId = resp['job_id']?.toString();
        provider = resp['provider_used']?.toString();
        final output = resp['output'];
        if (output is Map<String, dynamic>) {
          summary = output['summary']?.toString();
          final rawSessions = output['sessions'];
          if (rawSessions is List) {
            int idx = 0;
            for (final item in rawSessions) {
              if (item is! Map) continue;
              idx++;
              final title = item['title']?.toString().trim() ?? '';
              if (title.isEmpty) continue;
              parsed.add(
                _RundownSessionDraft(
                  id: 'ai-rd-$idx-${DateTime.now().microsecondsSinceEpoch}',
                  title: title,
                  category: _normalizeCategory(
                    item['category']?.toString() ?? 'other',
                  ),
                  startTimeWib: _normalizeTime(
                    item['start_time_wib']?.toString() ?? '08:00',
                  ),
                  durationMinutes:
                      ((item['duration_minutes'] as num?)?.toInt() ?? 45)
                          .clamp(5, 480),
                  picDivision: item['pic_division']?.toString().trim().isNotEmpty ==
                          true
                      ? item['pic_division'].toString().trim()
                      : 'Acara & Stage',
                  leaderRequired: item['leader_attendance_required'] == true,
                  publicNotes: item['public_notes']?.toString().trim() ?? '',
                  coreNotes:
                      item['core_committee_notes']?.toString().trim() ?? '',
                ),
              );
            }
          }
        }
      }

      if (!mounted) return;
      setState(() {
        _jobId = jobId;
        _providerUsed = provider;
        _aiSummary = summary;
        _drafts
          ..clear()
          ..addAll(parsed);
      });

      if (parsed.isEmpty) {
        showPixelSnack(
          context,
          'AI belum mengembalikan sesi rundown. Coba detailkan konsep acara.',
          mascot: MascotPose.bingung,
        );
      } else {
        showPixelSnack(
          context,
          'SatarVen menyusun ${parsed.length} sesi rundown WIB! Tinjau lalu terapkan.',
          mascot: MascotPose.merayakan,
        );
      }
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _apply(AiemControllers c) async {
    final project = c.auth.activeProject;
    if (project == null) return;
    final selected = _drafts.where((d) => d.accepted).toList();
    if (selected.isEmpty) {
      showPixelSnack(context, 'Pilih minimal 1 sesi untuk diterapkan.');
      return;
    }
    final token = await c.auth.getAccessToken();
    if (token == null || c.auth.apiClient == null) return;

    setState(() => _isApplying = true);
    try {
      await c.auth.apiClient!.post(
        '/projects/${project.id}/ai/rundown/apply',
        accessToken: token,
        body: {
          if (_jobId != null) 'job_id': _jobId,
          'replace_existing': _replaceExisting,
          'sessions': selected
              .map(
                (s) => {
                  'title': s.title,
                  'category': s.category,
                  'start_time_wib': _normalizeTime(s.startTimeWib),
                  'duration_minutes': s.durationMinutes,
                  'public_notes': s.publicNotes,
                  'core_committee_notes': s.coreNotes,
                  'leader_attendance_required': s.leaderRequired,
                },
              )
              .toList(),
        },
      );
      await c.rundown.loadProject(project.id);
      if (!mounted) return;
      showPixelSnack(
        context,
        '${selected.length} sesi rundown WIB berhasil disimpan ke database!',
        mascot: MascotPose.merayakan,
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  void _openEditOrAddSheet({_RundownSessionDraft? existing}) {
    final isEdit = existing != null;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final timeCtrl = TextEditingController(
      text: existing?.startTimeWib ??
          (_drafts.isNotEmpty ? _drafts.last.endTimeWib : '08:00'),
    );
    final durCtrl = TextEditingController(
      text: (existing?.durationMinutes ?? 45).toString(),
    );
    final picCtrl = TextEditingController(
      text: existing?.picDivision ?? 'Acara & Stage',
    );
    final pubCtrl = TextEditingController(text: existing?.publicNotes ?? '');
    final crewCtrl = TextEditingController(text: existing?.coreNotes ?? '');
    String cat = existing?.category ?? 'speaker';

    showPixelSheet<void>(
      context,
      kicker: isEdit ? 'Ubah Sesi Draft' : 'Tambah Sesi Manual',
      title: isEdit ? 'Edit Sesi Rundown' : 'Sesi Tambahan (WIB)',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheet) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Judul Sesi *'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: timeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Mulai (WIB) *',
                      hintText: '09:00',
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
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: cat,
              decoration: const InputDecoration(labelText: 'Kategori'),
              items: _categoryMeta.entries
                  .map(
                    (e) => DropdownMenuItem(
                      value: e.key,
                      child: Text(e.value.$1),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheet(() => cat = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: picCtrl,
              decoration: const InputDecoration(labelText: 'Divisi PIC'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: pubCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Info Peserta (Rundown Umum)',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: crewCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Cue Kru Inti (MC / Operator / Logistik)',
              ),
            ),
            const SizedBox(height: 14),
            PixelButton(
              label: isEdit ? 'Simpan Perubahan' : 'Tambahkan ke Draft',
              icon: Iconsax.tick_circle_copy,
              expand: true,
              onPressed: () {
                final t = titleCtrl.text.trim();
                if (t.isEmpty) return;
                final dur = (int.tryParse(durCtrl.text.trim()) ?? 45).clamp(5, 480);
                final tm = _normalizeTime(timeCtrl.text);
                setState(() {
                  if (isEdit) {
                    existing.title = t;
                    existing.startTimeWib = tm;
                    existing.durationMinutes = dur;
                    existing.category = cat;
                    existing.picDivision = picCtrl.text.trim().isEmpty
                        ? 'Acara & Stage'
                        : picCtrl.text.trim();
                    existing.publicNotes = pubCtrl.text.trim();
                    existing.coreNotes = crewCtrl.text.trim();
                  } else {
                    _drafts.add(
                      _RundownSessionDraft(
                        id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
                        title: t,
                        category: cat,
                        startTimeWib: tm,
                        durationMinutes: dur,
                        picDivision: picCtrl.text.trim().isEmpty
                            ? 'Acara & Stage'
                            : picCtrl.text.trim(),
                        publicNotes: pubCtrl.text.trim(),
                        coreNotes: crewCtrl.text.trim(),
                        isManual: true,
                      ),
                    );
                  }
                });
                Navigator.of(sheetCtx).pop();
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
        _initFromProject(project);
        final selectedCount = _drafts.where((d) => d.accepted).length;
        final totalMinutes = _drafts
            .where((d) => d.accepted)
            .fold<int>(0, (sum, d) => sum + d.durationMinutes);

        return PixelPageScaffold(
          kicker: project.name,
          title: 'AI Rundown (WIB)',
          accent: AppColors.primary,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
            children: [
              // Hero Banner
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    boxShadow: AppTheme.softShadow(AppColors.primary),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: CardWaveAccent(height: 76),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  MonoKicker(
                                    'SatarVen AI · Perancang Jadwal',
                                    color: Color(0xFFDCE8FF),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Susun Rundown Otomatis',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Hasilkan alur sesi WIB lengkap 2 lapis (Peserta & Cue Kru Inti), lalu kurasi sebelum disimpan.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFE6EEFF),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            const AiemMascotFloating(
                              pose: MascotPose.membawaJam,
                              height: 72,
                              floatDistance: 2.0,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Step 1: Brief Form
              PixelCard(
                surface: ClaySurface.raised,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MonoKicker('1 · Brief & Waktu Acara (WIB)'),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _overviewCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Konsep & tujuan acara *',
                          hintText:
                              'Ceritakan tema, pembicara/tamu, dan suasana acara...',
                        ),
                        validator: (v) =>
                            (v == null || v.trim().length < 5)
                                ? 'Jelaskan konsep acara minimal 5 karakter'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      const MonoKicker('Jenis Acara'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _eventTypes.map((t) {
                          final active = _eventType == t;
                          return ChoiceChip(
                            label: Text(t),
                            selected: active,
                            onSelected: (_) => setState(() => _eventType = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const MonoKicker('Rentang Jam (WIB)'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _timePresets.map((p) {
                          final active =
                              _startCtrl.text == p.$1 && _endCtrl.text == p.$2;
                          return ChoiceChip(
                            label: Text('${p.$1}–${p.$2} (${p.$3})'),
                            selected: active,
                            onSelected: (_) => setState(() {
                              _startCtrl.text = p.$1;
                              _endCtrl.text = p.$2;
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _startCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Jam Mulai WIB *',
                                hintText: '08:00',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _endCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Jam Selesai WIB *',
                                hintText: '15:00',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const MonoKicker('Estimasi Peserta'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _participantPresets.map((n) {
                          return ChoiceChip(
                            label: Text('$n orang'),
                            selected: _participants == n,
                            onSelected: (_) => setState(() => _participants = n),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      const MonoKicker('Segmen Wajib'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _segmentOptions.map((seg) {
                          final on = _segments.contains(seg);
                          return FilterChip(
                            label: Text(seg),
                            selected: on,
                            onSelected: (v) => setState(() {
                              if (v) {
                                _segments.add(seg);
                              } else {
                                _segments.remove(seg);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _techNotesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan teknis / narasumber (opsional)',
                          hintText:
                              'Contoh: Ada 2 pembicara kunci, sesi tanya jawab interaktif, hiburan akustik...',
                        ),
                      ),
                      const SizedBox(height: 16),
                      PixelButton(
                        label: _isGenerating
                            ? 'SatarVen sedang merancang rundown...'
                            : 'Generate Rundown dengan AI',
                        icon: Iconsax.magicpen_copy,
                        expand: true,
                        onPressed: _isGenerating ? null : () => _generate(c),
                      ),
                    ],
                  ),
                ),
              ),

              // Step 2: Curated Results
              if (_drafts.isNotEmpty) ...[
                const SizedBox(height: 18),
                PixelCard(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: MonoKicker(
                              '2 · Hasil & Kurasi Sesi WIB',
                              color: AppColors.primary,
                            ),
                          ),
                          if (_providerUsed != null)
                            PixelTag(
                              label: 'AI · $_providerUsed',
                              color: AppColors.primary,
                            ),
                        ],
                      ),
                      if (_aiSummary != null && _aiSummary!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(_aiSummary!, style: AppText.body),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        '$selectedCount/${_drafts.length} sesi dipilih • total ${(totalMinutes / 60).toStringAsFixed(1)} jam',
                        style: AppText.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.adaptiveInk,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          'Ganti seluruh rundown lama',
                          style: AppText.title.copyWith(fontSize: 13),
                        ),
                        subtitle: Text(
                          _replaceExisting
                              ? 'Sesi lama akan diganti dengan susunan AI ini'
                              : 'Sesi AI akan ditambahkan ke rundown yang ada',
                          style: AppText.caption,
                        ),
                        value: _replaceExisting,
                        onChanged: (v) => setState(() => _replaceExisting = v),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          PixelButton(
                            label: 'Pilih Semua',
                            compact: true,
                            variant: PixelButtonVariant.secondary,
                            onPressed: () => setState(() {
                              for (final d in _drafts) {
                                d.accepted = true;
                              }
                            }),
                          ),
                          PixelButton(
                            label: 'Batal Semua',
                            compact: true,
                            variant: PixelButtonVariant.secondary,
                            onPressed: () => setState(() {
                              for (final d in _drafts) {
                                d.accepted = false;
                              }
                            }),
                          ),
                          PixelButton(
                            label: '+ Sesi Manual',
                            compact: true,
                            onPressed: () => _openEditOrAddSheet(),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                ..._drafts.map((s) {
                  final meta = _categoryMeta[s.category] ??
                      ('Lainnya', AppColors.muted);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Opacity(
                      opacity: s.accepted ? 1.0 : 0.52,
                      child: PixelCard(
                        shadow: 2,
                        shadowColor:
                            s.accepted ? AppColors.primary : AppColors.muted,
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: s.accepted,
                                  activeColor: AppColors.primary,
                                  onChanged: (v) =>
                                      setState(() => s.accepted = v ?? false),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          PixelTag(
                                            label:
                                                '${s.startTimeWib}–${s.endTimeWib} WIB',
                                            color: AppColors.ink,
                                          ),
                                          PixelTag(
                                            label: '${s.durationMinutes} mnt',
                                            color: meta.$2,
                                          ),
                                          PixelTag(
                                            label: meta.$1,
                                            color: meta.$2,
                                          ),
                                          if (s.isManual)
                                            const PixelTag(
                                              label: 'Manual',
                                              color: AppColors.accent,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        s.title,
                                        style: AppText.title
                                            .copyWith(fontSize: 14.5),
                                      ),
                                      Text(
                                        'PIC: ${s.picDivision}',
                                        style: AppText.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Edit sesi',
                                  icon: const Icon(
                                    Iconsax.edit_2_copy,
                                    size: 18,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () =>
                                      _openEditOrAddSheet(existing: s),
                                ),
                              ],
                            ),
                            if (s.publicNotes.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.paper,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Peserta: ${s.publicNotes}',
                                  style: AppText.caption.copyWith(
                                    color: AppColors.adaptiveInk,
                                  ),
                                ),
                              ),
                            ],
                            if (s.coreNotes.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color:
                                      AppColors.primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Cue Kru Inti: ${s.coreNotes}',
                                  style: AppText.caption.copyWith(
                                    color: AppColors.adaptiveInk,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 10),
                PixelButton(
                  label: _isApplying
                      ? 'Menyimpan ke MySQL...'
                      : 'Terapkan $selectedCount Sesi ke Rundown',
                  icon: Iconsax.tick_circle_copy,
                  variant: PixelButtonVariant.success,
                  expand: true,
                  onPressed:
                      (_isApplying || selectedCount == 0) ? null : () => _apply(c),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
