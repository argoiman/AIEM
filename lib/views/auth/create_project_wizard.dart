import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class CreateProjectWizard extends StatefulWidget {
  final AuthProjectController controller;

  const CreateProjectWizard({
    super.key,
    required this.controller,
  });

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
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _showAddOrRenameDivisionDialog({int? editIndex}) async {
    final textController = TextEditingController(
      text: editIndex != null ? _divisionDrafts[editIndex].name : '',
    );

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          editIndex != null ? 'Ubah Nama Divisi' : 'Tambah Divisi Baru',
        ),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Nama Divisi / Fungsi',
            hintText: 'Contoh: Sponsorship & Humas',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = textController.text.trim();
              if (value.isNotEmpty) {
                Navigator.of(context).pop(value);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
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
            ),
          );
        }
      });
    }
  }

  void _handleNextOrSubmit() {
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimal harus terdapat satu divisi dalam proyek.'),
        ),
      );
      return;
    }

    final invalidDivision =
        _divisionDrafts.any((draft) => draft.modules.isEmpty);
    if (invalidDivision) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Setiap divisi minimal harus memiliki satu modul aktif.'),
        ),
      );
      return;
    }

    widget.controller.createProject(
      name: _nameController.text,
      description: _descriptionController.text,
      eventDate: _selectedDate,
      location: _locationController.text,
      templateName: _selectedTemplate.name,
      divisionDrafts: _divisionDrafts,
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Buat Proyek Acara Baru'),
      ),
      body: Column(
        children: [
          _buildStepHeader(),
          const Divider(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _buildCurrentStepBody(),
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (_currentStep > 0)
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _currentStep -= 1);
                    },
                    child: const Text('Kembali'),
                  ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _handleNextOrSubmit,
                  child: Text(
                    _currentStep == 2 ? 'Buat Proyek Sekarang' : 'Lanjut',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepHeader() {
    const titles = [
      '1. Info Acara',
      '2. Template Divisi',
      '3. Modul Kemampuan',
    ];

    return Container(
      color: AppTheme.cardBackground,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: List.generate(titles.length, (index) {
          final isActive = index == _currentStep;
          final isDone = index < _currentStep;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index < 2 ? 8 : 0),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              decoration: BoxDecoration(
                color: isActive
                    ? AppTheme.primaryColor
                    : (isDone
                        ? AppTheme.secondaryColor.withValues(alpha: 0.12)
                        : AppTheme.surfaceBackground),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isActive ? AppTheme.primaryColor : AppTheme.borderColor,
                ),
              ),
              child: Text(
                titles[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isActive
                      ? Colors.white
                      : (isDone
                          ? AppTheme.secondaryColor
                          : AppTheme.textSecondary),
                ),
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
          const Text(
            'Informasi Dasar Acara',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          const Text(
            'Anda otomatis ditetapkan sebagai Ketua Pelaksana pada proyek yang dibuat.',
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nama Acara *',
              hintText: 'Contoh: PKKMB Ilmu Komputer 2026',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Nama acara wajib diisi';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _descriptionController,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Deskripsi Singkat *',
              hintText: 'Tujuan, skala peserta, dan gambaran singkat acara',
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Deskripsi acara wajib diisi';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: _pickEventDate,
            borderRadius: BorderRadius.circular(10),
            child: InputDecorator(
              decoration: const InputDecoration(
                labelText: 'Tanggal Pelaksanaan',
                prefixIcon: Icon(Icons.calendar_today_outlined),
              ),
              child: Text(_formatDate(_selectedDate)),
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Lokasi Acara (Opsional)',
              hintText: 'Contoh: Gedung G / Aula Kampus',
              prefixIcon: Icon(Icons.location_on_outlined),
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
        const Text(
          'Pilih Template Struktur Kepanitiaan',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        const Text(
          'Template mempercepat setup awal dan tetap dapat diubah pada langkah berikutnya.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        ...AppConstants.projectTemplates.map((preset) {
          final isSelected = preset.id == _selectedTemplate.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                setState(() {
                  _applyTemplate(preset);
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppTheme.primaryColor.withValues(alpha: 0.06)
                      : AppTheme.cardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected
                        ? AppTheme.primaryColor
                        : AppTheme.borderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            preset.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            preset.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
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
        Row(
          children: [
            const Expanded(
              child: Text(
                'Kustomisasi Divisi & Modul',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
            ),
            OutlinedButton.icon(
              onPressed: () => _showAddOrRenameDivisionDialog(),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Tambah Divisi'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Fitur pada ruang kerja divisi akan muncul secara otomatis sesuai modul yang diaktifkan.',
          style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 16),
        ...List.generate(_divisionDrafts.length, (index) {
          final draft = _divisionDrafts[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.cardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        draft.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Ubah Nama Divisi',
                      onPressed: () =>
                          _showAddOrRenameDivisionDialog(editIndex: index),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                    ),
                    if (_divisionDrafts.length > 1)
                      IconButton(
                        tooltip: 'Hapus Divisi',
                        onPressed: () {
                          setState(() {
                            _divisionDrafts.removeAt(index);
                          });
                        },
                        icon: const Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Color(0xFFB91C1C),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: CapabilityModule.values.map((module) {
                    final active = draft.modules.contains(module);
                    return FilterChip(
                      label: Text(
                        module.label,
                        style: const TextStyle(fontSize: 11),
                      ),
                      selected: active,
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            draft.modules.add(module);
                          } else {
                            draft.modules.remove(module);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}