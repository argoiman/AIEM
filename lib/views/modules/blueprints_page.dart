import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

enum _RoomShape { rectangle, square }

extension on _RoomShape {
  String get label => switch (this) {
    _RoomShape.rectangle => 'Persegi panjang',
    _RoomShape.square => 'Persegi',
  };
}

enum _EntranceSide { west, east, north, south }

extension on _EntranceSide {
  String get label => switch (this) {
    _EntranceSide.west => 'Barat (kiri)',
    _EntranceSide.east => 'Timur (kanan)',
    _EntranceSide.north => 'Utara (atas)',
    _EntranceSide.south => 'Selatan (bawah)',
  };
}

enum _ElementType { stage, booth, registration, seating, medical, operator }

extension on _ElementType {
  String get label => switch (this) {
    _ElementType.stage => 'Panggung',
    _ElementType.booth => 'Booth',
    _ElementType.registration => 'Meja registrasi',
    _ElementType.seating => 'Area kursi',
    _ElementType.medical => 'Pos medis',
    _ElementType.operator => 'Area operator',
  };
}

class _BlueprintElement {
  final String id;
  final _ElementType type;
  final double width;
  final double height;
  final int quantity;

  const _BlueprintElement({
    required this.id,
    required this.type,
    required this.width,
    required this.height,
    required this.quantity,
  });
}

class _PlacedElement {
  final _BlueprintElement element;
  final double x;
  final double y;

  const _PlacedElement({
    required this.element,
    required this.x,
    required this.y,
  });
}

class BlueprintPage extends StatefulWidget {
  const BlueprintPage({super.key});

  @override
  State<BlueprintPage> createState() => _BlueprintPageState();
}

class _BlueprintPageState extends State<BlueprintPage> {
  final _lengthController = TextEditingController(text: '20');
  final _widthController = TextEditingController(text: '12');
  final _revisionController = TextEditingController();
  final _blueprintTitleController = TextEditingController();
  final List<_BlueprintElement> _elements = [
    const _BlueprintElement(
      id: 'stage-main-001',
      type: _ElementType.stage,
      width: 8,
      height: 3,
      quantity: 1,
    ),
    const _BlueprintElement(
      id: 'booth-001',
      type: _ElementType.booth,
      width: 3,
      height: 2,
      quantity: 4,
    ),
    const _BlueprintElement(
      id: 'registration-001',
      type: _ElementType.registration,
      width: 3,
      height: 2,
      quantity: 2,
    ),
    const _BlueprintElement(
      id: 'medical-001',
      type: _ElementType.medical,
      width: 2,
      height: 2,
      quantity: 1,
    ),
  ];
  final List<String> _revisionNotes = [];
  final List<_PlacedElement> _layout = [];
  final List<String> _errors = [];
  final List<String> _warnings = [];

  _RoomShape _shape = _RoomShape.rectangle;
  _EntranceSide _entrance = _EntranceSide.west;
  DocumentAccess _blueprintAccess = DocumentAccess.divisionOnly;
  bool _hasPreview = false;
  bool _confirmed = false;
  int _nextElementId = 1;

  @override
  void dispose() {
    _lengthController.dispose();
    _widthController.dispose();
    _revisionController.dispose();
    _blueprintTitleController.dispose();
    super.dispose();
  }

  double? get _roomLength => double.tryParse(_lengthController.text.trim());
  double? get _roomWidth => _shape == _RoomShape.square
      ? _roomLength
      : double.tryParse(_widthController.text.trim());

  void _invalidatePreview() {
    setState(() {
      _hasPreview = false;
      _confirmed = false;
      _layout.clear();
      _errors.clear();
      _warnings.clear();
    });
  }

  List<_PlacedElement> _makeMockLayout() {
    final roomLength = _roomLength ?? 0;
    const margin = 0.5;
    const gap = 0.5;
    var x = margin;
    var y = margin;
    var rowHeight = 0.0;
    final placements = <_PlacedElement>[];

    for (final element in _elements) {
      if (x + element.width > roomLength && x > margin) {
        x = margin;
        y += rowHeight + gap;
        rowHeight = 0;
      }
      placements.add(_PlacedElement(element: element, x: x, y: y));
      x += element.width + gap;
      rowHeight = math.max(rowHeight, element.height);
    }

    return placements;
  }

  List<String> _validateLayout(List<_PlacedElement> layout) {
    final errors = <String>[];
    final roomLength = _roomLength;
    final roomWidth = _roomWidth;

    if (roomLength == null ||
        !roomLength.isFinite ||
        roomLength <= 0 ||
        roomLength > 200) {
      errors.add('Panjang lokasi harus angka lebih dari 0 dan maksimal 200 m.');
    }
    if (roomWidth == null ||
        !roomWidth.isFinite ||
        roomWidth <= 0 ||
        roomWidth > 200) {
      errors.add('Lebar lokasi harus angka lebih dari 0 dan maksimal 200 m.');
    }
    if (_elements.isEmpty) {
      errors.add('Tambahkan minimal satu elemen ke denah.');
    }

    final ids = _elements.map((element) => element.id).toSet();
    if (ids.length != _elements.length) {
      errors.add('Setiap elemen wajib memiliki ID unik.');
    }

    if (roomLength != null && roomWidth != null) {
      for (final placed in layout) {
        final element = placed.element;
        if (!element.width.isFinite ||
            !element.height.isFinite ||
            element.width <= 0 ||
            element.height <= 0 ||
            element.quantity < 1) {
          errors.add(
            '${element.type.label}: ukuran dan jumlah harus lebih dari 0.',
          );
          continue;
        }
        if (placed.x < 0 ||
            placed.y < 0 ||
            placed.x + element.width > roomLength ||
            placed.y + element.height > roomWidth) {
          errors.add(
            '${element.type.label} (${element.id}) melewati batas ruangan.',
          );
        }
      }
    }

    return errors;
  }

  List<String> _findOverlaps(List<_PlacedElement> layout) {
    final warnings = <String>[];
    for (var i = 0; i < layout.length; i++) {
      for (var j = i + 1; j < layout.length; j++) {
        final a = layout[i];
        final b = layout[j];
        final overlaps =
            a.x < b.x + b.element.width &&
            a.x + a.element.width > b.x &&
            a.y < b.y + b.element.height &&
            a.y + a.element.height > b.y;
        if (overlaps) {
          warnings.add(
            '${a.element.type.label} dan ${b.element.type.label} bertumpang tindih.',
          );
        }
      }
    }
    return warnings;
  }

  void _createMockPreview() {
    final layout = _makeMockLayout();
    setState(() {
      _hasPreview = true;
      _confirmed = false;
      _layout
        ..clear()
        ..addAll(layout);
      _errors
        ..clear()
        ..addAll(_validateLayout(layout));
      _warnings
        ..clear()
        ..addAll(_findOverlaps(layout));
    });
  }

  Future<void> _addElement() async {
    final element = await showDialog<_BlueprintElement>(
      context: context,
      builder: (context) => const _AddBlueprintElementDialog(),
    );
    if (element == null || !mounted) return;
    setState(() {
      _elements.add(
        _BlueprintElement(
          id: '${element.type.name}-${(_nextElementId++).toString().padLeft(3, '0')}',
          type: element.type,
          width: element.width,
          height: element.height,
          quantity: element.quantity,
        ),
      );
      _hasPreview = false;
      _confirmed = false;
      _layout.clear();
    });
  }

  void _recordRevision() {
    final note = _revisionController.text.trim();
    if (note.isEmpty) {
      showPixelSnack(context, 'Tulis instruksi revisi terlebih dahulu.');
      return;
    }
    setState(() {
      _revisionNotes.add(note);
      _revisionController.clear();
    });
    showPixelSnack(
      context,
      'Instruksi dicatat untuk demo. AI belum aktif dan denah belum diubah.',
    );
  }

  void _confirmBlueprint(AiemControllers controllers) {
    if (!_hasPreview || _errors.isNotEmpty || _confirmed) return;
    if (_blueprintTitleController.text.trim().isEmpty) {
      showPixelSnack(context, 'Judul Blueprint wajib diisi.');
      return;
    }
    controllers.comms.uploadDocument(
      title: _blueprintTitleController.text.trim(),
      category: DocumentCategory.blueprint,
      access: _blueprintAccess,
      fileType: 'SVG',
    );
    setState(() => _confirmed = true);
    showPixelSnack(
      context,
      'Blueprint tersimpan di Brankas Dokumen.',
      mascot: MascotPose.merayakan,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AiemBuilder(
      builder: (context, controllers) {
        final project = controllers.auth.activeProject!;
        return PixelPageScaffold(
          kicker: project.name,
          title: 'Blueprint 2D',
          accent: AppColors.secondary,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              PixelCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MonoKicker('Stage & Management'),
                    const SizedBox(height: 6),
                    Text(
                      'Rancang tata ruang panggung, booth, meja registrasi, '
                      'area pendukung, dan akses pengunjung.',
                      style: AppText.body.copyWith(fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Fitur ini belum terhubung ke Logistik. '
                      'Koordinat dan pratinjau hanya data demo.',
                      style: AppText.caption.copyWith(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildVenueSection(),
              const SizedBox(height: 14),
              _buildElementsSection(),
              const SizedBox(height: 14),
              _buildRevisionSection(),
              const SizedBox(height: 14),
              _buildPreviewSection(),
              const SizedBox(height: 14),
              _buildConfirmationSection(controllers),
            ],
          ),
        );
      },
    );
  }

  Widget _buildVenueSection() {
    return PixelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('1. Input denah', style: AppText.title.copyWith(fontSize: 16)),
          const SizedBox(height: 4),
          Text('Ukuran dalam meter. Batas: 0–200 m.', style: AppText.caption),
          const SizedBox(height: 12),
          if (_shape == _RoomShape.square)
            TextField(
              controller: _lengthController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Panjang (m)'),
              onChanged: (_) => _invalidatePreview(),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lengthController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Panjang (m)'),
                    onChanged: (_) => _invalidatePreview(),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _widthController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Lebar (m)'),
                    onChanged: (_) => _invalidatePreview(),
                  ),
                ),
              ],
            ),
          const SizedBox(height: 10),
          DropdownButtonFormField<_RoomShape>(
            initialValue: _shape,
            decoration: const InputDecoration(
              labelText: 'Bentuk dasar ruangan',
            ),
            items: _RoomShape.values
                .map(
                  (shape) =>
                      DropdownMenuItem(value: shape, child: Text(shape.label)),
                )
                .toList(),
            onChanged: (shape) {
              if (shape == null) return;
              setState(() {
                _shape = shape;
                _hasPreview = false;
                _confirmed = false;
                _layout.clear();
              });
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<_EntranceSide>(
            initialValue: _entrance,
            decoration: const InputDecoration(labelText: 'Posisi akses masuk'),
            items: _EntranceSide.values
                .map(
                  (side) =>
                      DropdownMenuItem(value: side, child: Text(side.label)),
                )
                .toList(),
            onChanged: (side) {
              if (side == null) return;
              setState(() {
                _entrance = side;
                _confirmed = false;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildElementsSection() {
    return PixelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '2. Zona dan elemen',
                  style: AppText.title.copyWith(fontSize: 16),
                ),
              ),
              PixelButton(
                label: 'Tambah',
                icon: Iconsax.add_copy,
                compact: true,
                variant: PixelButtonVariant.secondary,
                onPressed: _addElement,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text('Ukuran dan jumlah kebutuhan ruang.', style: AppText.caption),
          const SizedBox(height: 10),
          if (_elements.isEmpty)
            Text(
              'Belum ada elemen. Tambahkan kebutuhan ruang.',
              style: AppText.caption,
            )
          else
            ..._elements.map(
              (element) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(
                      Iconsax.grid_1_copy,
                      size: 18,
                      color: AppColors.secondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            element.type.label,
                            style: AppText.title.copyWith(fontSize: 13),
                          ),
                          Text(
                            '${element.width} × ${element.height} m • jumlah ${element.quantity} • ${element.id}',
                            style: AppText.caption.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Hapus ${element.type.label}',
                      icon: const Icon(Iconsax.trash_copy, size: 18),
                      onPressed: () {
                        setState(() {
                          _elements.remove(element);
                          _hasPreview = false;
                          _confirmed = false;
                          _layout.clear();
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRevisionSection() {
    return PixelCard(
      color: AppColors.navy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '3. Diskusi revisi',
            style: AppText.title.copyWith(color: AppColors.white, fontSize: 16),
          ),
          const SizedBox(height: 4),
          const Text(
            'AI Blueprint belum ada gateway. Instruksi hanya dicatat, '
            'tidak mengubah tata letak.',
            style: TextStyle(color: AppColors.line, fontSize: 12),
          ),
          if (_revisionNotes.isNotEmpty) ...[
            const SizedBox(height: 10),
            ..._revisionNotes.map(
              (note) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      note,
                      style: const TextStyle(
                        color: AppColors.white,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextField(
            controller: _revisionController,
            minLines: 1,
            maxLines: 3,
            //  style: const TextStyle(color: AppColors.white),
            decoration: InputDecoration(
              //   labelText: 'Instruksi revisi',
              //labelStyle: const TextStyle(color: AppColors.line),
              hintText: 'Contoh: pindahkan meja registrasi dekat pintu',
              //  hintStyle: TextStyle(
              //    color: AppColors.line.withValues(alpha: 0.7),
              //  ),
              //  enabledBorder: OutlineInputBorder(
              //    borderSide: BorderSide(
              //      color: AppColors.line.withValues(alpha: 0.5),
              //    ),
              //  ),
              focusedBorder: const OutlineInputBorder(
                borderSide: BorderSide(color: AppColors.white),
              ),
            ),
          ),
          const SizedBox(height: 10),
          PixelButton(
            label: 'Kirim',
            icon: Iconsax.message_text_copy,
            expand: true,
            variant: PixelButtonVariant.secondary,
            onPressed: _recordRevision,
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewSection() {
    final roomLength = _roomLength;
    final roomWidth = _roomWidth;
    return PixelCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '4. Pratinjau dan validasi',
            style: AppText.title.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Tata letak demo disusun otomatis. Pratinjau bukan SVG final.',
            style: AppText.caption,
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Buat Pratinjau Demo',
            icon: Iconsax.magic_star_copy,
            expand: true,
            onPressed: _createMockPreview,
          ),
          if (_hasPreview) ...[
            const SizedBox(height: 12),
            if (roomLength != null &&
                roomWidth != null &&
                roomLength.isFinite &&
                roomWidth.isFinite &&
                roomLength > 0 &&
                roomWidth > 0)
              _BlueprintPreview(
                roomLength: roomLength,
                roomWidth: roomWidth,
                shape: _shape,
                entrance: _entrance,
                layout: List.unmodifiable(_layout),
              )
            else
              const EmptyStateBox(
                mascot: MascotPose.membawaPenggaris,
                icon: Iconsax.warning_2_copy,
                title: 'Dimensi tidak valid',
                message: 'Masukkan panjang dan lebar lokasi yang valid.',
              ),
            const SizedBox(height: 12),
            _buildValidationSummary(),
            if (_layout.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._layout.map(_buildCoordinateRow),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildValidationSummary() {
    if (_errors.isNotEmpty) {
      return _ValidationMessage(
        title: 'Belum valid • ${_errors.length} masalah',
        color: AppColors.danger,
        icon: Iconsax.warning_2_copy,
        messages: _errors,
      );
    }
    if (_warnings.isNotEmpty) {
      return _ValidationMessage(
        title: 'Perlu diperiksa • ${_warnings.length} tumpang tindih',
        color: AppColors.warning,
        icon: Iconsax.warning_2_copy,
        messages: _warnings,
      );
    }
    return const _ValidationMessage(
      title: 'Blueprint valid untuk demo',
      color: AppColors.success,
      icon: Iconsax.tick_circle_copy,
      messages: [
        'ID unik, koordinat di dalam batas, dan jumlah/ukuran valid.',
        'Aturan overlap lanjutan belum dikonfigurasi.',
      ],
    );
  }

  Widget _buildCoordinateRow(_PlacedElement placed) {
    final element = placed.element;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        '${element.id} • ${element.type.label} • '
        'x=${placed.x.toStringAsFixed(1)}, y=${placed.y.toStringAsFixed(1)} • '
        '${element.width}×${element.height} m • qty ${element.quantity}',
        style: AppText.mono(size: 10, letterSpacing: 0.2),
      ),
    );
  }

  Widget _buildConfirmationSection(AiemControllers controllers) {
    final canConfirm = _hasPreview && _errors.isEmpty && !_confirmed;
    return PixelCard(
      //  color: AppColors.softOf(AppColors.success),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '5. Konfirmasi blueprint',
            style: AppText.title.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 4),
          Text(
            'Production memeriksa dan mengonfirmasi blueprint.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('blueprint-title'),
            controller: _blueprintTitleController,
            enabled: !_confirmed,
            decoration: const InputDecoration(labelText: 'Judul Blueprint *'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<DocumentAccess>(
            icon: const Icon(Iconsax.arrow_down_1_copy, size: 20),
            initialValue: _blueprintAccess,
            decoration: const InputDecoration(labelText: 'Hak akses'),
            items: DocumentAccess.values
                .map(
                  (access) => DropdownMenuItem(
                    value: access,
                    child: Text(access.label),
                  ),
                )
                .toList(),
            onChanged: _confirmed
                ? null
                : (access) {
                    if (access != null) {
                      setState(() => _blueprintAccess = access);
                    }
                  },
          ),
          const SizedBox(height: 12),
          PixelButton(
            label: 'Konfirmasi',
            icon: _confirmed
                ? Iconsax.tick_circle_copy
                : Iconsax.archive_book_copy,
            expand: true,
            variant: PixelButtonVariant.success,
            onPressed: canConfirm ? () => _confirmBlueprint(controllers) : null,
          ),
          if (_confirmed) ...[
            const SizedBox(height: 8),
            const PixelTag(
              label: 'Tersimpan di AI & Dokumen',
              color: AppColors.success,
            ),
          ] else if (!_hasPreview || _errors.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Buat pratinjau yang valid sebelum konfirmasi. '
              'Blueprint akan masuk Brankas Dokumen sebagai SVG.',
              style: AppText.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class _AddBlueprintElementDialog extends StatefulWidget {
  const _AddBlueprintElementDialog();

  @override
  State<_AddBlueprintElementDialog> createState() =>
      _AddBlueprintElementDialogState();
}

class _AddBlueprintElementDialogState
    extends State<_AddBlueprintElementDialog> {
  final _widthController = TextEditingController(text: '2');
  final _heightController = TextEditingController(text: '2');
  final _quantityController = TextEditingController(text: '1');
  _ElementType _type = _ElementType.booth;
  String? _error;

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _quantityController.dispose();
    super.dispose();
  }

  void _submit() {
    final width = double.tryParse(_widthController.text.trim());
    final height = double.tryParse(_heightController.text.trim());
    final quantity = int.tryParse(_quantityController.text.trim());
    if (width == null ||
        height == null ||
        quantity == null ||
        !width.isFinite ||
        !height.isFinite ||
        width <= 0 ||
        height <= 0 ||
        quantity < 1) {
      setState(
        () => _error = 'Ukuran harus angka positif dan jumlah minimal 1.',
      );
      return;
    }
    Navigator.of(context).pop(
      _BlueprintElement(
        id: '',
        type: _type,
        width: width,
        height: height,
        quantity: quantity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Tambah elemen denah'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<_ElementType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Jenis elemen'),
              items: _ElementType.values
                  .map(
                    (type) =>
                        DropdownMenuItem(value: type, child: Text(type.label)),
                  )
                  .toList(),
              onChanged: (type) {
                if (type != null) setState(() => _type = type);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _widthController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Panjang elemen (m)',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _heightController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Lebar elemen (m)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Jumlah'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: AppText.caption.copyWith(color: AppColors.danger),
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
        PixelButton(label: 'Tambah', compact: true, onPressed: _submit),
      ],
    );
  }
}

class _ValidationMessage extends StatelessWidget {
  final String title;
  final Color color;
  final IconData icon;
  final List<String> messages;

  const _ValidationMessage({
    required this.title,
    required this.color,
    required this.icon,
    required this.messages,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.softOf(color),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: AppText.title.copyWith(fontSize: 13, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...messages.map(
            (message) => Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(message, style: AppText.caption),
            ),
          ),
        ],
      ),
    );
  }
}

class _BlueprintPreview extends StatelessWidget {
  final double roomLength;
  final double roomWidth;
  final _RoomShape shape;
  final _EntranceSide entrance;
  final List<_PlacedElement> layout;

  const _BlueprintPreview({
    required this.roomLength,
    required this.roomWidth,
    required this.shape,
    required this.entrance,
    required this.layout,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${shape.label} • ${roomLength.toStringAsFixed(1)} × '
          '${roomWidth.toStringAsFixed(1)} m • akses ${entrance.label}',
          style: AppText.caption,
        ),
        const SizedBox(height: 8),
        Container(
          height: 240,
          clipBehavior: Clip.hardEdge,
          decoration: BoxDecoration(
            color: AppColors.paper,
            borderRadius: BorderRadius.circular(AppTheme.radiusCard),
            border: Border.all(color: AppColors.line),
          ),
          child: CustomPaint(
            painter: _BlueprintPainter(
              roomLength: roomLength,
              roomWidth: roomWidth,
              entrance: entrance,
              layout: layout,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}

class _BlueprintPainter extends CustomPainter {
  final double roomLength;
  final double roomWidth;
  final _EntranceSide entrance;
  final List<_PlacedElement> layout;

  const _BlueprintPainter({
    required this.roomLength,
    required this.roomWidth,
    required this.entrance,
    required this.layout,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (!roomLength.isFinite ||
        !roomWidth.isFinite ||
        roomLength <= 0 ||
        roomWidth <= 0) {
      return;
    }

    const margin = 18.0;
    final scale = math.min(
      (size.width - margin * 2) / roomLength,
      (size.height - margin * 2) / roomWidth,
    );
    final roomSize = Size(roomLength * scale, roomWidth * scale);
    final origin = Offset(
      (size.width - roomSize.width) / 2,
      (size.height - roomSize.height) / 2,
    );
    final roomRect = origin & roomSize;
    final gridPaint = Paint()
      ..color = AppColors.line.withValues(alpha: 0.55)
      ..strokeWidth = 0.5;
    final wallPaint = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var x = 1.0; x < roomLength; x += 1) {
      final dx = origin.dx + x * scale;
      canvas.drawLine(
        Offset(dx, roomRect.top),
        Offset(dx, roomRect.bottom),
        gridPaint,
      );
    }
    for (var y = 1.0; y < roomWidth; y += 1) {
      final dy = origin.dy + y * scale;
      canvas.drawLine(
        Offset(roomRect.left, dy),
        Offset(roomRect.right, dy),
        gridPaint,
      );
    }
    canvas.drawRect(roomRect, wallPaint);

    for (final placed in layout) {
      final element = placed.element;
      final rect = Rect.fromLTWH(
        origin.dx + placed.x * scale,
        origin.dy + placed.y * scale,
        element.width * scale,
        element.height * scale,
      );
      final color = _elementColor(element.type);
      canvas.drawRect(rect, Paint()..color = color.withValues(alpha: 0.18));
      canvas.drawRect(
        rect,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      _drawLabel(
        canvas,
        '${element.type.label} ×${element.quantity}',
        rect,
        color,
      );
    }

    _drawEntrance(canvas, roomRect);
  }

  Color _elementColor(_ElementType type) => switch (type) {
    _ElementType.stage => AppColors.primary,
    _ElementType.booth => AppColors.secondary,
    _ElementType.registration => AppColors.warningDeep,
    _ElementType.seating => AppColors.success,
    _ElementType.medical => AppColors.danger,
    _ElementType.operator => AppColors.navy,
  };

  void _drawLabel(Canvas canvas, String label, Rect rect, Color color) {
    if (rect.width < 18 || rect.height < 12) return;
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: math.min(10, rect.height * 0.28),
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 2,
      ellipsis: '…',
    )..layout(maxWidth: math.max(0, rect.width - 6));
    text.paint(canvas, Offset(rect.left + 3, rect.top + 3));
  }

  void _drawEntrance(Canvas canvas, Rect roomRect) {
    final paint = Paint()
      ..color = AppColors.success
      ..strokeWidth = 4;
    final center = roomRect.center;
    switch (entrance) {
      case _EntranceSide.west:
        canvas.drawLine(
          Offset(roomRect.left, center.dy - 8),
          Offset(roomRect.left, center.dy + 8),
          paint,
        );
      case _EntranceSide.east:
        canvas.drawLine(
          Offset(roomRect.right, center.dy - 8),
          Offset(roomRect.right, center.dy + 8),
          paint,
        );
      case _EntranceSide.north:
        canvas.drawLine(
          Offset(center.dx - 8, roomRect.top),
          Offset(center.dx + 8, roomRect.top),
          paint,
        );
      case _EntranceSide.south:
        canvas.drawLine(
          Offset(center.dx - 8, roomRect.bottom),
          Offset(center.dx + 8, roomRect.bottom),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(covariant _BlueprintPainter oldDelegate) =>
      roomLength != oldDelegate.roomLength ||
      roomWidth != oldDelegate.roomWidth ||
      entrance != oldDelegate.entrance ||
      layout != oldDelegate.layout;
}
