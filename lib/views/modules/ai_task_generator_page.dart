import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/task_timer_model.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/division_label.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class _RecommendedTaskDraft {
  final String id;
  final String divisionId;
  final String divisionName;
  final String title;
  final String description;
  final TaskPriority priority;
  final int daysBeforeEvent;
  final String timelineLabel;
  final bool isManual;
  bool accepted;

  _RecommendedTaskDraft({
    required this.id,
    required this.divisionId,
    required this.divisionName,
    required this.title,
    required this.description,
    required this.priority,
    required this.daysBeforeEvent,
    required this.timelineLabel,
    this.isManual = false,
    this.accepted = true,
  });

  DateTime dueDateFor(DateTime eventDate) {
    final target = eventDate.subtract(Duration(days: daysBeforeEvent));
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    return target.isBefore(tomorrow) ? tomorrow : target;
  }
}

/// Generator Tugas Divisi berbasis AI dengan alur Human-in-the-Loop:
/// 1) Isi brief acara (tentang apa, skala, durasi, peserta, kebutuhan, target divisi).
/// 2) AI menghasilkan banyak rekomendasi tugas terstruktur per divisi sesuai timeline.
/// 3) Ketua Pelaksana meninjau dengan ceklis (✓) / silang (✗) + bisa tambah tugas manual.
/// 4) Simpan seluruh tugas terpilih langsung ke database MySQL proyek aktif.
class AiTaskGeneratorPage extends StatefulWidget {
  const AiTaskGeneratorPage({super.key});

  @override
  State<AiTaskGeneratorPage> createState() => _AiTaskGeneratorPageState();
}

class _AiTaskGeneratorPageState extends State<AiTaskGeneratorPage> {
  final _formKey = GlobalKey<FormState>();
  final _overviewCtrl = TextEditingController();
  final _extraNeedsCtrl = TextEditingController();

  String _scope = 'Fakultas';
  String _duration = '1 Bulan';
  int _participants = 300;
  final Set<String> _selectedNeeds = {
    'Narasumber / Pembicara',
    'Perizinan Venue',
    'Publikasi & Dokumentasi',
    'Konsumsi',
  };
  final Set<String> _selectedDivisionIds = {};
  bool _initialized = false;

  bool _isGenerating = false;
  bool _isApplying = false;
  String? _jobId;
  String? _providerUsed;
  String? _aiSummary;
  final List<_RecommendedTaskDraft> _drafts = [];

  static const _scopes = [
    'Prodi / Internal',
    'Fakultas',
    'Universitas',
    'Nasional',
    'Umum / Komunitas',
  ];

  static const _durations = [
    '2 Minggu',
    '1 Bulan',
    '2 Bulan',
    '3+ Bulan',
  ];

  static const _participantPresets = [100, 250, 300, 500, 1000];

  static const _needOptions = [
    'Narasumber / Pembicara',
    'Sponsor & Pendanaan',
    'Perizinan Venue',
    'Sound & Panggung',
    'Konsumsi',
    'Publikasi & Dokumentasi',
    'Keamanan & Medis',
    'Sertifikat & Registrasi',
  ];

  @override
  void dispose() {
    _overviewCtrl.dispose();
    _extraNeedsCtrl.dispose();
    super.dispose();
  }

  void _initFromProject(ProjectModel project) {
    if (_initialized) return;
    _initialized = true;
    _overviewCtrl.text = project.description.isNotEmpty
        ? project.description
        : '${project.name} — acara kolaboratif kepanitiaan.';
    for (final d in project.divisions) {
      _selectedDivisionIds.add(d.id);
    }
  }

  Future<void> _generate(AiemControllers c, ProjectModel project) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedDivisionIds.isEmpty) {
      showPixelSnack(context, 'Pilih minimal satu divisi target.');
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final combinedNeeds = [
        ..._selectedNeeds,
        if (_extraNeedsCtrl.text.trim().isNotEmpty) _extraNeedsCtrl.text.trim(),
      ].join(', ');

      final res = await c.ai.generateDivisionTaskPlan(
        eventOverview: _overviewCtrl.text.trim(),
        eventScope: _scope,
        targetParticipants: _participants,
        preparationDuration: _duration,
        keyRequirements: combinedNeeds,
        focusDivisionIds: _selectedDivisionIds.toList(),
      );

      final output = res['output'];
      if (output is! Map<String, dynamic>) {
        throw const FormatException('Format rekomendasi AI tidak valid.');
      }

      final divById = {for (final d in project.divisions) d.id: d};
      final divByName = {
        for (final d in project.divisions) d.name.toLowerCase(): d,
      };

      final parsed = <_RecommendedTaskDraft>[];
      int counter = 0;
      final rawDivs = output['divisions'];
      if (rawDivs is List) {
        for (final rd in rawDivs) {
          if (rd is! Map<String, dynamic>) continue;
          final rawId = rd['division_id']?.toString() ?? '';
          final rawName = rd['division_name']?.toString() ?? '';
          final matchedDiv = divById[rawId] ??
              divByName[rawName.toLowerCase()] ??
              project.divisions.first;
          final rawTasks = rd['tasks'];
          if (rawTasks is! List) continue;
          for (final rt in rawTasks) {
            if (rt is! Map<String, dynamic>) continue;
            final title = rt['title']?.toString().trim() ?? '';
            if (title.isEmpty) continue;
            final prioStr = rt['priority']?.toString().toLowerCase() ?? 'medium';
            final prio = prioStr == 'high'
                ? TaskPriority.high
                : (prioStr == 'low' ? TaskPriority.low : TaskPriority.medium);
            final daysBefore =
                (rt['days_before_event'] as num?)?.toInt().clamp(0, 120) ?? 7;
            final timeline = rt['timeline_label']?.toString().trim();
            parsed.add(
              _RecommendedTaskDraft(
                id: 'ai-draft-${counter++}',
                divisionId: matchedDiv.id,
                divisionName: matchedDiv.name,
                title: title,
                description: rt['description']?.toString().trim() ?? '',
                priority: prio,
                daysBeforeEvent: daysBefore,
                timelineLabel: (timeline != null && timeline.isNotEmpty)
                    ? timeline
                    : 'H-$daysBefore',
              ),
            );
          }
        }
      }

      if (parsed.isEmpty) {
        throw const FormatException('AI tidak menghasilkan daftar tugas.');
      }

      if (!mounted) return;
      setState(() {
        _jobId = res['job_id']?.toString();
        _providerUsed = res['provider_used']?.toString();
        _aiSummary = output['summary']?.toString();
        _drafts
          ..clear()
          ..addAll(parsed);
      });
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

  Future<void> _applyAccepted(AiemControllers c, ProjectModel project) async {
    final chosen = _drafts.where((d) => d.accepted).toList();
    if (chosen.isEmpty) {
      showPixelSnack(context, 'Ceklis minimal satu tugas untuk disimpan.');
      return;
    }

    setState(() => _isApplying = true);
    try {
      final payload = chosen.map((d) {
        final due = d.dueDateFor(project.eventDate);
        final desc = d.timelineLabel.isNotEmpty &&
                !d.description.contains(d.timelineLabel)
            ? '[${d.timelineLabel}] ${d.description}'.trim()
            : d.description;
        return {
          'division_id': d.divisionId,
          'title': d.title,
          if (desc.isNotEmpty) 'description': desc,
          'priority': d.priority.name,
          'due_at': due.toUtc().toIso8601String(),
        };
      }).toList();

      final count = await c.ai.applyGeneratedTasks(
        jobId: _jobId,
        tasks: payload,
      );
      if (!mounted) return;
      showPixelSnack(
        context,
        '$count tugas berhasil ditambahkan ke divisi!',
        mascot: MascotPose.merayakan,
      );
      Navigator.of(context).pop();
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

  void _showAddManualSheet(ProjectModel project) {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final timelineCtrl = TextEditingController(text: 'H-7 · Persiapan');
    String divId = project.divisions.first.id;
    TaskPriority prio = TaskPriority.medium;
    int daysBefore = 7;

    showPixelSheet<void>(
      context,
      kicker: 'Ketua Pelaksana',
      title: 'Tambah Tugas Manual',
      color: AppColors.primary,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<String>(
              initialValue: divId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Divisi Tujuan'),
              items: project.divisions
                  .map(
                    (d) => DropdownMenuItem(
                      value: d.id,
                      child: DivisionMenuItemLabel(
                        division: d,
                        project: project,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setSheetState(() => divId = v);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Judul Tugas *',
                hintText: 'Contoh: Cek kesiapan proyektor cadangan',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Keterangan / Langkah Kerja',
                hintText: 'Detail output yang diharapkan',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: timelineCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Label Timeline',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<TaskPriority>(
                    initialValue: prio,
                    decoration: const InputDecoration(labelText: 'Prioritas'),
                    items: TaskPriority.values
                        .map(
                          (p) => DropdownMenuItem(
                            value: p,
                            child: Text(p.label),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setSheetState(() => prio = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            PixelButton(
              label: 'Masukkan ke Daftar',
              icon: Iconsax.add_circle_copy,
              expand: true,
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                final div = project.divisions.firstWhere((d) => d.id == divId);
                setState(() {
                  _drafts.insert(
                    0,
                    _RecommendedTaskDraft(
                      id: 'manual-${DateTime.now().microsecondsSinceEpoch}',
                      divisionId: div.id,
                      divisionName: div.name,
                      title: titleCtrl.text.trim(),
                      description: descCtrl.text.trim(),
                      priority: prio,
                      daysBeforeEvent: daysBefore,
                      timelineLabel: timelineCtrl.text.trim().isEmpty
                          ? 'Tambahan Manual'
                          : timelineCtrl.text.trim(),
                      isManual: true,
                      accepted: true,
                    ),
                  );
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
        final hasResults = _drafts.isNotEmpty;
        final acceptedCount = _drafts.where((d) => d.accepted).length;

        return PixelPageScaffold(
          kicker: project.name,
          title: 'AI Generator Tugas Divisi',
          accent: AppColors.primary,
          body: _isGenerating
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AiemMascotLoading(
                          size: 150,
                          semanticLabel: 'SatarVen menyusun rencana tugas',
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'SatarVen sedang merancang tugas tiap divisi…',
                          style: AppText.heading(size: 17),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Menyesuaikan timeline, prioritas, dan keterangan kerja untuk ${_selectedDivisionIds.length} divisi.',
                          style: AppText.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                        children: [
                          if (!hasResults)
                            ..._buildBriefForm(c, project)
                          else
                            ..._buildReviewList(project, acceptedCount),
                        ],
                      ),
                    ),
                    if (hasResults)
                      SafeArea(
                        top: false,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
                          decoration: const BoxDecoration(
                            color: AppColors.white,
                            border: Border(top: BorderSide(color: AppColors.line)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: PixelButton(
                                  label: _isApplying
                                      ? 'Menyimpan…'
                                      : 'Simpan $acceptedCount Tugas Terpilih',
                                  icon: Iconsax.tick_circle_copy,
                                  expand: true,
                                  onPressed: _isApplying || acceptedCount == 0
                                      ? null
                                      : () => _applyAccepted(c, project),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    );
  }

  List<Widget> _buildBriefForm(AiemControllers c, ProjectModel project) {
    return [
      // Hero Banner dengan SatarVen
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
                child: CardWaveAccent(height: 86),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 14, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'AI Perencana Kepanitiaan',
                              style: AppText.caption.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Ceritakan acaramu ke SatarVen',
                            style: AppText.heading(
                              size: 18,
                              color: AppColors.white,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'AI akan membuat rekomendasi tugas lengkap per divisi sesuai timeline. Anda bebas ceklis atau silang sebelum disimpan.',
                            style: AppText.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const AiemMascotFloating(
                      pose: MascotPose.berpikir,
                      height: 76,
                      floatDistance: 2.5,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 18),

      Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PixelCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('1. Acara ini tentang apa?', style: AppText.title),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _overviewCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText:
                          'Contoh: Seminar Nasional AI & pameran karya mahasiswa dengan 3 narasumber industri dan sesi talkshow.',
                    ),
                    validator: (v) {
                      if ((v?.trim().length ?? 0) < 8) {
                        return 'Jelaskan gambaran acara minimal 8 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text('2. Skala / Scope Acara', style: AppText.title),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _scopes
                        .map(
                          (s) => ChoiceChip(
                            label: Text(s),
                            selected: _scope == s,
                            selectedColor: AppColors.primarySoft,
                            onSelected: (_) => setState(() => _scope = s),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('3. Durasi Persiapan & Timeline', style: AppText.title),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _durations
                        .map(
                          (d) => ChoiceChip(
                            label: Text(d),
                            selected: _duration == d,
                            selectedColor: AppColors.primarySoft,
                            onSelected: (_) => setState(() => _duration = d),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 16),
                  Text('4. Estimasi Peserta', style: AppText.title),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _participantPresets
                        .map(
                          (p) => ChoiceChip(
                            label: Text(p >= 1000 ? '1000+ orang' : '$p orang'),
                            selected: _participants == p,
                            selectedColor: AppColors.primarySoft,
                            onSelected: (_) => setState(() => _participants = p),
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PixelCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('5. Kebutuhan Utama Acara', style: AppText.title),
                  const SizedBox(height: 4),
                  Text(
                    'Pilih elemen penting agar AI menyusun checklist yang relevan.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _needOptions.map((need) {
                      final active = _selectedNeeds.contains(need);
                      return FilterChip(
                        label: Text(need),
                        selected: active,
                        selectedColor: AppColors.primarySoft,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedNeeds.add(need);
                          } else {
                            _selectedNeeds.remove(need);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _extraNeedsCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Kebutuhan tambahan (opsional)',
                      hintText:
                          'Contoh: butuh live streaming YouTube, booth sponsor, dan gladi bersih H-2',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            PixelCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '6. Divisi Target (${_selectedDivisionIds.length}/${project.divisions.length})',
                    style: AppText.title,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: project.divisions.map((div) {
                      final active = _selectedDivisionIds.contains(div.id);
                      return FilterChip(
                        label: Text(div.name),
                        selected: active,
                        selectedColor: AppColors.primarySoft,
                        onSelected: (v) => setState(() {
                          if (v) {
                            _selectedDivisionIds.add(div.id);
                          } else {
                            _selectedDivisionIds.remove(div.id);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PixelButton(
              label: 'Generate Rencana Tugas AI',
              icon: Iconsax.magic_star_copy,
              expand: true,
              onPressed: () => _generate(c, project),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildReviewList(ProjectModel project, int acceptedCount) {
    final grouped = <String, List<_RecommendedTaskDraft>>{};
    for (final d in _drafts) {
      grouped.putIfAbsent(d.divisionId, () => []).add(d);
    }

    return [
      // Ringkasan Strategi AI
      AiemMascotSpotlightCard(
        pose: MascotPose.merayakan,
        badge:
            'Rekomendasi AI${_providerUsed != null ? " · $_providerUsed" : ""}',
        title: '$acceptedCount dari ${_drafts.length} tugas siap disimpan',
        subtitle: _aiSummary ??
            'Tinjau tiap tugas: tekan ✓ untuk menerima, ✗ untuk menolak, atau tambah tugas manual.',
        accent: AppColors.primary,
        mascotHeight: 74,
      ),
      const SizedBox(height: 12),

      // Toolbar Kurasi
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PixelButton(
            label: 'Tambah Manual',
            icon: Iconsax.add_copy,
            compact: true,
            onPressed: () => _showAddManualSheet(project),
          ),
          PixelButton(
            label: 'Ceklis Semua',
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => setState(() {
              for (final d in _drafts) {
                d.accepted = true;
              }
            }),
          ),
          PixelButton(
            label: 'Silang Semua',
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => setState(() {
              for (final d in _drafts) {
                d.accepted = false;
              }
            }),
          ),
          PixelButton(
            label: 'Ubah Brief',
            icon: Iconsax.edit_2_copy,
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => setState(() => _drafts.clear()),
          ),
        ],
      ),
      const SizedBox(height: 16),

      // Daftar tugas per divisi
      ...grouped.entries.map((entry) {
        final divIndex = project.divisions
            .indexWhere((div) => div.id == entry.key)
            .clamp(0, 9);
        final divColor = AppColors.identityAt(divIndex);
        final items = entry.value;
        final divAccepted = items.where((i) => i.accepted).length;

        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DivisionSwatch(color: divColor, size: 11),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      items.first.divisionName,
                      style: AppText.heading(size: 16),
                    ),
                  ),
                  PixelTag(
                    label: '$divAccepted/${items.length} dipilih',
                    color: divColor,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...items.map((item) => _buildTaskReviewCard(item, project)),
            ],
          ),
        );
      }),
    ];
  }

  Widget _buildTaskReviewCard(_RecommendedTaskDraft item, ProjectModel project) {
    final due = item.dueDateFor(project.eventDate);
    final prioColor = switch (item.priority) {
      TaskPriority.high => AppColors.danger,
      TaskPriority.medium => AppColors.warning,
      TaskPriority.low => AppColors.teal,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: item.accepted ? AppColors.white : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: item.accepted
                ? AppColors.primary.withValues(alpha: 0.35)
                : AppColors.line,
            width: item.accepted ? 1.3 : 1,
          ),
          boxShadow: item.accepted ? AppTheme.flatShadow : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      PixelTag(
                        label: '${item.timelineLabel} · ${Fmt.dateShort(due)}',
                        color: AppColors.primary,
                      ),
                      PixelTag(
                        label: item.priority.label,
                        color: prioColor,
                      ),
                      if (item.isManual)
                        const PixelTag(
                          label: 'Manual',
                          color: AppColors.teal,
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Tombol Ceklis (✓) & Silang (✗)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _DecisionCircle(
                      icon: Icons.check_rounded,
                      active: item.accepted,
                      activeColor: AppColors.success,
                      tooltip: 'Terima tugas ini',
                      onTap: () => setState(() => item.accepted = true),
                    ),
                    const SizedBox(width: 6),
                    _DecisionCircle(
                      icon: Icons.close_rounded,
                      active: !item.accepted,
                      activeColor: AppColors.danger,
                      tooltip: 'Tolak / lewati tugas ini',
                      onTap: () => setState(() => item.accepted = false),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              style: AppText.title.copyWith(
                fontSize: 14.5,
                decoration: item.accepted ? null : TextDecoration.lineThrough,
                color: item.accepted ? AppColors.ink : AppColors.muted,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.description,
                style: AppText.caption.copyWith(
                  color: item.accepted ? AppColors.ink700 : AppColors.subtle,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DecisionCircle extends StatelessWidget {
  final IconData icon;
  final bool active;
  final Color activeColor;
  final String tooltip;
  final VoidCallback onTap;

  const _DecisionCircle({
    required this.icon,
    required this.active,
    required this.activeColor,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active ? activeColor : AppColors.paper,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? activeColor : AppColors.line,
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: active ? AppColors.white : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}
