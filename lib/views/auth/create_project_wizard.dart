import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/config/formatters.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

/// Create Project Wizard: Info → Template → Divisi & Modul.
/// Template hanya struktur awal; Ketua tetap bebas menambah, menghapus,
/// mengganti nama divisi, dan mengaktifkan/menonaktifkan modul.
class CreateProjectWizard extends StatefulWidget {
  const CreateProjectWizard({super.key});

  @override
  State<CreateProjectWizard> createState() => _CreateProjectWizardState();
}

class _CreateProjectWizardState extends State<CreateProjectWizard> {
  int _currentStep = 0;
  final _infoFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 21));

  ProjectTemplatePreset _selectedTemplate = AppConstants.projectTemplates.first;
  late List<DivisionDraftInput> _divisionDrafts;

  static const _stepTitles = ['Info Acara', 'Template', 'Divisi & Modul'];

  @override
  void initState() {
    super.initState();
    _applyTemplate(_selectedTemplate);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _applyTemplate(ProjectTemplatePreset preset) {
    _selectedTemplate = preset;
    _divisionDrafts = preset.divisions
        .map(
          (seed) => DivisionDraftInput(
            name: seed.name,
            isCoreLeadership: seed.isCoreLeadership,
            defaultDeliverables: seed.defaultDeliverables,
            modules: seed.modules,
            functionTags: seed.functionTags,
          ),
        )
        .toList();
  }

  Future<void> _pickEventDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 1095)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _addOrRenameDivision({int? editIndex}) async {
    final result = await showPixelInputDialog(
      context,
      title: editIndex != null ? 'Ubah Nama Divisi' : 'Tambah Divisi',
      label: 'Nama divisi / fungsi',
      hint: 'Contoh: Sponsorship & Humas',
      initial: editIndex != null ? _divisionDrafts[editIndex].name : '',
    );
    if (result == null || result.isEmpty) return;
    setState(() {
      if (editIndex != null) {
        _divisionDrafts[editIndex].name = result;
      } else {
        _divisionDrafts.add(
          DivisionDraftInput(
            name: result,
            modules: const [
              CapabilityModule.taskChecklist,
              CapabilityModule.communication,
            ],
            functionTags: const [DivisionFunction.lainnya],
          ),
        );
      }
    });
  }

  void _handleNextOrSubmit(AuthProjectController auth) {
    if (_currentStep == 0) {
      if (!(_infoFormKey.currentState?.validate() ?? false)) return;
      setState(() => _currentStep = 1);
      return;
    }
    if (_currentStep == 1) {
      setState(() => _currentStep = 2);
      return;
    }
    if (_divisionDrafts.isEmpty) {
      showPixelSnack(context, 'Minimal harus ada satu divisi dalam proyek.');
      return;
    }
    if (_divisionDrafts.any((d) => d.modules.isEmpty)) {
      showPixelSnack(context, 'Setiap divisi minimal memiliki satu modul aktif.');
      return;
    }

    auth.createProject(
      name: _nameController.text,
      description: _descriptionController.text,
      eventDate: _selectedDate,
      location: _locationController.text,
      templateName: _selectedTemplate.name,
      divisionDrafts: _divisionDrafts,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    return PixelPageScaffold(
      kicker: 'Langkah ${_currentStep + 1} / 3',
      title: 'Buat Proyek Baru',
      body: Column(
        children: [
          _buildStepHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: _buildCurrentStepBody(),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 14, 14),
            decoration: const BoxDecoration(
              color: AppColors.paper,
              border: Border(top: AppTheme.inkBorder),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  if (_currentStep > 0)
                    PixelButton(
                      label: 'Kembali',
                      variant: PixelButtonVariant.secondary,
                      icon: Icons.arrow_back,
                      onPressed: () => setState(() => _currentStep -= 1),
                    ),
                  const Spacer(),
                  PixelButton(
                    label: _currentStep == 2 ? 'Buat Proyek' : 'Lanjut',
                    trailingIcon:
                        _currentStep == 2 ? Icons.check : Icons.arrow_forward,
                    variant: _currentStep == 2
                        ? PixelButtonVariant.success
                        : PixelButtonVariant.primary,
                    onPressed: () => _handleNextOrSubmit(auth),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: List.generate(_stepTitles.length, (index) {
          final isActive = index == _currentStep;
          final isDone = index < _currentStep;
          final color = isDone
              ? AppColors.green
              : (isActive ? AppColors.blue : AppColors.white);
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: index < 2 ? 8 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: color,
                      border: Border.all(color: AppColors.ink, width: 1.2),
                    ),
                  ),
                  const SizedBox(height: 6),
                  MonoKicker(
                    '0${index + 1} ${_stepTitles[index]}',
                    color: isActive ? AppColors.ink : AppColors.muted,
                    size: 9.5,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStepBody() {
    switch (_currentStep) {
      case 0:
        return _buildEventInfoStep();
      case 1:
        return _buildTemplateStep();
      default:
        return _buildDivisionCustomizationStep();
    }
  }

  Widget _buildEventInfoStep() {
    return Form(
      key: _infoFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PixelSectionHeader(
            kicker: 'Langkah 01',
            title: 'Informasi Acara',
            icon: Icons.event_note_outlined,
          ),
          PixelCard(
            color: AppColors.blueSoft,
            borderColor: AppColors.blue,
            shadow: 0,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(Icons.workspace_premium_outlined,
                    color: AppColors.blue, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Anda otomatis menjadi Ketua Pelaksana pada proyek ini.',
                    style: AppText.caption.copyWith(color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'NAMA ACARA *',
              hintText: 'Contoh: PKKMB Ilmu Komputer 2026',
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Nama acara wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'DESKRIPSI SINGKAT *',
              hintText: 'Tujuan, skala peserta, dan gambaran acara',
            ),
            validator: (value) => (value == null || value.trim().isEmpty)
                ? 'Deskripsi acara wajib diisi'
                : null,
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickEventDate,
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'TANGGAL PELAKSANAAN',
                prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
              ),
              child: Text(Fmt.dayDate(_selectedDate), style: AppText.body),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'LOKASI (OPSIONAL)',
              hintText: 'Contoh: Aula Gedung G',
              prefixIcon: Icon(Icons.place_outlined, size: 18),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTemplateStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelSectionHeader(
          kicker: 'Langkah 02',
          title: 'Pilih Template',
          icon: Icons.dashboard_customize_outlined,
          color: AppColors.red,
        ),
        Text(
          'Template hanya struktur awal dan tetap bisa diubah di langkah berikutnya.',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        ...List.generate(AppConstants.projectTemplates.length, (index) {
          final preset = AppConstants.projectTemplates[index];
          final isSelected = preset.id == _selectedTemplate.id;
          final accent = AppColors.accentAt(index);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: PixelCard(
              onTap: () => setState(() => _applyTemplate(preset)),
              semanticLabel: preset.name,
              color: isSelected ? AppColors.softOf(accent) : AppColors.white,
              shadowColor: isSelected ? accent : AppColors.ink,
              child: Row(
                children: [
                  PixelIconBox(
                    icon: isSelected ? Icons.check : Icons.layers_outlined,
                    color: accent,
                    outlined: !isSelected,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(preset.name, style: AppText.title),
                        const SizedBox(height: 2),
                        Text(preset.subtitle, style: AppText.caption),
                      ],
                    ),
                  ),
                  MonoKicker('${preset.divisions.length} div'),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDivisionCustomizationStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelSectionHeader(
          kicker: 'Langkah 03',
          title: 'Divisi & Modul',
          icon: Icons.account_tree_outlined,
          color: AppColors.green,
          trailing: PixelButton(
            label: 'Divisi',
            icon: Icons.add,
            compact: true,
            variant: PixelButtonVariant.secondary,
            onPressed: () => _addOrRenameDivision(),
          ),
        ),
        Text(
          'Fitur di workspace divisi muncul otomatis sesuai modul yang diaktifkan.',
          style: AppText.caption,
        ),
        const SizedBox(height: 14),
        ...List.generate(_divisionDrafts.length, (index) {
          final draft = _divisionDrafts[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: PixelCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 22,
                        color: AppColors.accentAt(index),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MonoKicker(
                              draft.isCoreLeadership
                                  ? 'Inti • Ketua & Koorlap'
                                  : (draft.functionTags.isEmpty
                                      ? 'Divisi'
                                      : draft.functionTags
                                          .map((t) => t.label)
                                          .join(' + ')),
                              size: 9.5,
                            ),
                            Text(draft.name, style: AppText.title),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Ubah nama',
                        onPressed: () => _addOrRenameDivision(editIndex: index),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                      ),
                      if (_divisionDrafts.length > 1)
                        IconButton(
                          tooltip: 'Hapus divisi',
                          onPressed: () =>
                              setState(() => _divisionDrafts.removeAt(index)),
                          icon: const Icon(Icons.delete_outline,
                              size: 18, color: AppColors.red),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: CapabilityModule.values.map((module) {
                      final active = draft.modules.contains(module);
                      return GestureDetector(
                        onTap: () => setState(() {
                          if (active) {
                            draft.modules.remove(module);
                          } else {
                            draft.modules.add(module);
                          }
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: active ? AppColors.ink : AppColors.white,
                            border: Border.all(
                              color: active ? AppColors.ink : AppColors.line,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                module.icon,
                                size: 13,
                                color: active ? AppColors.white : AppColors.muted,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                module.label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      active ? AppColors.white : AppColors.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
