import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Generator Surat Resmi Kepanitiaan berbasis SatarVen AI (PUEBI & Tata Naskah Dinas).
class AiLetterGeneratorPage extends StatefulWidget {
  const AiLetterGeneratorPage({super.key});

  @override
  State<AiLetterGeneratorPage> createState() => _AiLetterGeneratorPageState();
}

class _AiLetterGeneratorPageState extends State<AiLetterGeneratorPage> {
  final _formKey = GlobalKey<FormState>();
  final _recipientCtrl = TextEditingController();
  final _institutionCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  final _purposeCtrl = TextEditingController();
  final _timeCtrl = TextEditingController(text: '08.00 – 12.45 WIB');
  final _locationCtrl = TextEditingController();
  final _orgCtrl = TextEditingController();
  final _leaderCtrl = TextEditingController();
  final _secretaryCtrl = TextEditingController(text: 'Sekretaris Panitia');

  // Result editing controllers
  final _resultTitleCtrl = TextEditingController();
  final _resultNumberCtrl = TextEditingController();
  final _resultSubjectCtrl = TextEditingController();
  final _resultBodyCtrl = TextEditingController();

  String _letterType = 'undangan';
  String _tone = 'Resmi Akademik / Kampus';
  String _visibility = 'all_committee';
  bool _saveToVault = true;
  bool _initialized = false;
  bool _isGenerating = false;
  bool _isSaving = false;
  bool _hasResult = false;
  String? _jobId;
  String? _providerUsed;

  static const _letterTypes = [
    ('undangan', 'Undangan Narasumber / VIP'),
    ('peminjaman', 'Peminjaman Venue / Alat'),
    ('sponsor', 'Permohonan Sponsor / Dana'),
    ('tugas', 'Surat Tugas / SK Panitia'),
    ('dispensasi', 'Dispensasi / Izin'),
    ('pemberitahuan', 'Pemberitahuan'),
    ('terima_kasih', 'Ucapan Terima Kasih'),
  ];

  static const _tones = [
    'Resmi Akademik / Kampus',
    'Formal Korporat / Sponsor',
    'Resmi Instansi / Pemerintahan',
  ];

  @override
  void dispose() {
    _recipientCtrl.dispose();
    _institutionCtrl.dispose();
    _subjectCtrl.dispose();
    _purposeCtrl.dispose();
    _timeCtrl.dispose();
    _locationCtrl.dispose();
    _orgCtrl.dispose();
    _leaderCtrl.dispose();
    _secretaryCtrl.dispose();
    _resultTitleCtrl.dispose();
    _resultNumberCtrl.dispose();
    _resultSubjectCtrl.dispose();
    _resultBodyCtrl.dispose();
    super.dispose();
  }

  void _initFromProject(ProjectModel project, AiemControllers c) {
    if (_initialized) return;
    _initialized = true;
    _locationCtrl.text = project.location ?? '';
    _orgCtrl.text = 'Panitia Pelaksana ${project.name}';
    _leaderCtrl.text = c.auth.currentUser?.name ?? 'Ketua Pelaksana';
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
        'Sesi login backend diperlukan untuk membuat surat AI.',
        mascot: MascotPose.sedih,
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final resp = await c.auth.apiClient!.post(
        '/projects/${project.id}/ai/letters/generate',
        accessToken: token,
        body: {
          'letter_type': _letterType,
          'recipient_name': _recipientCtrl.text.trim(),
          'recipient_institution': _institutionCtrl.text.trim(),
          'subject_hint': _subjectCtrl.text.trim(),
          'purpose_details': _purposeCtrl.text.trim(),
          'event_time_wib': _timeCtrl.text.trim(),
          'event_location': _locationCtrl.text.trim(),
          'organization_name': _orgCtrl.text.trim(),
          'signer_leader': _leaderCtrl.text.trim(),
          'signer_secretary': _secretaryCtrl.text.trim(),
          'tone': _tone,
        },
      );

      if (resp is Map<String, dynamic>) {
        final output = resp['output'];
        if (output is Map<String, dynamic>) {
          final fullText = output['full_text']?.toString().trim() ?? '';
          final title = output['title']?.toString().trim() ?? _subjectCtrl.text.trim();
          final number = output['letter_number']?.toString().trim() ?? '';
          final subject = output['subject']?.toString().trim() ?? _subjectCtrl.text.trim();
          if (!mounted) return;
          setState(() {
            _jobId = resp['job_id']?.toString();
            _providerUsed = resp['provider_used']?.toString();
            _resultTitleCtrl.text = title;
            _resultNumberCtrl.text = number;
            _resultSubjectCtrl.text = subject;
            _resultBodyCtrl.text = fullText;
            _hasResult = fullText.isNotEmpty;
          });
          if (fullText.isNotEmpty) {
            showPixelSnack(
              context,
              'Draf surat resmi siap! Periksa, edit bila perlu, lalu simpan.',
              mascot: MascotPose.merayakan,
            );
          }
        }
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

  Future<void> _saveLetter(AiemControllers c) async {
    final project = c.auth.activeProject;
    if (project == null) return;
    final body = _resultBodyCtrl.text.trim();
    final title = _resultTitleCtrl.text.trim();
    if (body.length < 10 || title.length < 2) {
      showPixelSnack(context, 'Judul dan isi surat tidak boleh kosong.');
      return;
    }
    final token = await c.auth.getAccessToken();
    if (token == null || c.auth.apiClient == null) return;

    setState(() => _isSaving = true);
    try {
      await c.auth.apiClient!.post(
        '/projects/${project.id}/ai/letters/apply',
        accessToken: token,
        body: {
          if (_jobId != null) 'job_id': _jobId,
          'letter_type': _letterType,
          'title': title,
          'letter_number': _resultNumberCtrl.text.trim(),
          'recipient_name': _recipientCtrl.text.trim(),
          'subject': _resultSubjectCtrl.text.trim(),
          'full_text': body,
          'save_to_vault': _saveToVault,
          'visibility': _visibility,
        },
      );
      await c.comms.loadProject(project.id);
      if (!mounted) return;
      showPixelSnack(
        context,
        _saveToVault
            ? 'Surat disimpan ke Persuratan & file .doc masuk Brankas Dokumen!'
            : 'Draf surat berhasil disimpan ke daftar Persuratan!',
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, c) {
        final project = c.auth.activeProject!;
        _initFromProject(project, c);

        return PixelPageScaffold(
          kicker: project.name,
          title: 'AI Persuratan',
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
                                    'SatarVen AI · Sekretariat Digital',
                                    color: Color(0xFFDCE8FF),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Buat Surat Resmi Otomatis',
                                    style: TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Susun surat undangan, izin venue, sponsor, atau SK sesuai PUEBI, lalu simpan jadi berkas .doc di Brankas.',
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
                              pose: MascotPose.membawaMap,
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

              // Step 1: Brief Surat
              PixelCard(
                surface: ClaySurface.raised,
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const MonoKicker('1 · Detail & Tujuan Surat'),
                      const SizedBox(height: 10),
                      const MonoKicker('Jenis Surat'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _letterTypes.map((t) {
                          return ChoiceChip(
                            label: Text(t.$2),
                            selected: _letterType == t.$1,
                            onSelected: (_) =>
                                setState(() => _letterType = t.$1),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _recipientCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Ditujukan Kepada *',
                          hintText: 'Contoh: Yth. Dr. Budi Santoso / Dekan FMIPA',
                        ),
                        validator: (v) => (v == null || v.trim().length < 2)
                            ? 'Isi nama/jabatan penerima surat'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _institutionCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Instansi / Alamat Tujuan',
                          hintText: 'Contoh: Universitas Negeri Jakarta',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _subjectCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Perihal / Topik Surat *',
                          hintText:
                              'Contoh: Permohonan Menjadi Narasumber Keynote',
                        ),
                        validator: (v) => (v == null || v.trim().length < 3)
                            ? 'Isi perihal surat minimal 3 karakter'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _purposeCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Keperluan & poin penting isi surat *',
                          hintText:
                              'Jelaskan maksud surat, materi/ruangan/kebutuhan yang diminta, dan catatan penting lainnya...',
                        ),
                        validator: (v) => (v == null || v.trim().length < 5)
                            ? 'Jelaskan keperluan surat minimal 5 karakter'
                            : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _timeCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Waktu Acara (WIB)',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _locationCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Lokasi Acara',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _orgCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Nama Panitia / Organisasi Pengirim',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _leaderCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Ketua Pelaksana',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _secretaryCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Sekretaris',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const MonoKicker('Gaya Bahasa'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: _tones.map((t) {
                          return ChoiceChip(
                            label: Text(t),
                            selected: _tone == t,
                            onSelected: (_) => setState(() => _tone = t),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      PixelButton(
                        label: _isGenerating
                            ? 'SatarVen sedang menyusun surat...'
                            : 'Generate Surat Resmi dengan AI',
                        icon: Iconsax.magicpen_copy,
                        expand: true,
                        onPressed: _isGenerating ? null : () => _generate(c),
                      ),
                    ],
                  ),
                ),
              ),

              // Step 2: Preview & Edit Letter
              if (_hasResult) ...[
                const SizedBox(height: 18),
                PixelCard(
                  surface: ClaySurface.raised,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: MonoKicker(
                              '2 · Pratinjau & Edit Surat Resmi',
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
                      const SizedBox(height: 10),
                      TextField(
                        controller: _resultTitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Judul Surat di Daftar & Brankas',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _resultNumberCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Nomor Surat',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _resultSubjectCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Perihal',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.adaptiveCard,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.darkMode
                                ? AppColors.darkLine
                                : AppColors.primary.withValues(alpha: 0.25),
                          ),
                        ),
                        child: TextField(
                          controller: _resultBodyCtrl,
                          maxLines: 16,
                          minLines: 10,
                          style: AppText.body.copyWith(
                            fontSize: 13,
                            height: 1.5,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            hintText: 'Isi lengkap surat resmi...',
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: PixelButton(
                              label: 'Salin Teks Surat',
                              icon: Iconsax.copy_copy,
                              compact: true,
                              variant: PixelButtonVariant.secondary,
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _resultBodyCtrl.text),
                                );
                                showPixelSnack(
                                  context,
                                  'Teks surat disalin ke clipboard!',
                                  mascot: MascotPose.merayakan,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          'Simpan berkas .doc ke Brankas Dokumen',
                          style: AppText.title.copyWith(fontSize: 13),
                        ),
                        subtitle: Text(
                          'Berkas surat lengkap dengan kop resmi dapat diunduh & dicetak',
                          style: AppText.caption,
                        ),
                        value: _saveToVault,
                        onChanged: (v) => setState(() => _saveToVault = v),
                      ),
                      if (_saveToVault) ...[
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: _visibility,
                          decoration: const InputDecoration(
                            labelText: 'Hak Akses di Brankas Dokumen',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'all_committee',
                              child: Text('Semua Panitia'),
                            ),
                            DropdownMenuItem(
                              value: 'coordinator_up',
                              child: Text('Koordinator & BPH'),
                            ),
                            DropdownMenuItem(
                              value: 'division_only',
                              child: Text('Internal Divisi'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setState(() => _visibility = v);
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      PixelButton(
                        label: _isSaving
                            ? 'Menyimpan surat ke MySQL...'
                            : 'Simpan ke Persuratan & Brankas',
                        icon: Iconsax.document_upload_copy,
                        variant: PixelButtonVariant.success,
                        expand: true,
                        onPressed: _isSaving ? null : () => _saveLetter(c),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
