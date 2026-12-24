import 'dart:convert';
import 'dart:io' show Directory, File, Platform;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;
import 'package:open_filex/open_filex.dart';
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
  final int instanceIndex;
  final double x;
  final double y;

  const _PlacedElement({
    required this.element,
    this.instanceIndex = 1,
    required this.x,
    required this.y,
  });

  String get displayLabel => element.quantity > 1
      ? '${element.type.label} #$instanceIndex'
      : element.type.label;

  String get instanceId => element.quantity > 1
      ? '${element.id}-$instanceIndex'
      : element.id;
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
  final GlobalKey _previewBoundaryKey = GlobalKey();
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

  List<_PlacedElement> _makeMockLayout({bool flipHorizontal = false}) {
    final roomLength = _roomLength ?? 0;
    final roomWidth = _roomWidth ?? 0;
    const margin = 0.6;
    // Sisakan koridor bebas 2.2 m pada sisi pintu masuk agar tidak ada barang menghalangi akses.
    final doorClearance = math.min(2.2, math.min(roomLength, roomWidth) * 0.22);
    final minX = _entrance == _EntranceSide.west ? margin + doorClearance : margin;
    final maxX = _entrance == _EntranceSide.east
        ? math.max(minX + 1, roomLength - margin - doorClearance)
        : math.max(minX + 1, roomLength - margin);
    final minY = _entrance == _EntranceSide.north ? margin + doorClearance : margin;
    final maxY = _entrance == _EntranceSide.south
        ? math.max(minY + 1, roomWidth - margin - doorClearance)
        : math.max(minY + 1, roomWidth - margin);

    final ordered = flipHorizontal ? _elements.reversed.toList() : _elements;
    // Pecah setiap elemen yang quantity > 1 menjadi unit terpisah (mis. Booth #1, Booth #2, dst.)
    final expanded = <(_BlueprintElement, int)>[];
    for (final element in ordered) {
      final qty = element.quantity.clamp(1, 50);
      for (var i = 1; i <= qty; i++) {
        expanded.add((element, i));
      }
    }

    List<_PlacedElement> packWithGap(double gap) {
      var x = minX;
      var y = minY;
      var rowHeight = 0.0;
      final list = <_PlacedElement>[];

      for (final (element, idx) in expanded) {
        if (x + element.width > maxX && x > minX) {
          x = minX;
          y += rowHeight + gap;
          rowHeight = 0;
        }
        list.add(
          _PlacedElement(
            element: element,
            instanceIndex: idx,
            x: x,
            y: y,
          ),
        );
        x += element.width + gap;
        rowHeight = math.max(rowHeight, element.height);
      }
      return list;
    }

    // Coba jarak nyaman 0.6 m dulu; jika melewati batas bawah, rapatkan ke 0.35 m agar tetap tidak tumpang tindih.
    var placements = packWithGap(0.6);
    final overflowsY = placements.any((p) => p.y + p.element.height > maxY);
    if (overflowsY) {
      final tighter = packWithGap(0.35);
      if (!tighter.any((p) => p.y + p.element.height > maxY)) {
        placements = tighter;
      }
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
            '${placed.displayLabel} (${placed.instanceId}) melewati batas ruangan.',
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
            '${a.displayLabel} dan ${b.displayLabel} bertumpang tindih.',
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

  String _generateUniqueElementId(_ElementType type) {
    var seq = _nextElementId;
    while (true) {
      final candidate = '${type.name}-${seq.toString().padLeft(3, '0')}';
      if (!_elements.any((e) => e.id == candidate)) {
        _nextElementId = seq + 1;
        return candidate;
      }
      seq++;
    }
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
          id: _generateUniqueElementId(element.type),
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

  Future<void> _editElement(_BlueprintElement existing) async {
    final updated = await showDialog<_BlueprintElement>(
      context: context,
      builder: (context) => _AddBlueprintElementDialog(initial: existing),
    );
    if (updated == null || !mounted) return;
    final idx = _elements.indexWhere((e) => e.id == existing.id);
    if (idx == -1) return;
    setState(() {
      _elements[idx] = _BlueprintElement(
        id: existing.id,
        type: updated.type,
        width: updated.width,
        height: updated.height,
        quantity: updated.quantity,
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
    final q = note.toLowerCase();
    final roomLength = _roomLength ?? 20;
    final roomWidth = _roomWidth ?? 12;
    const margin = 0.6;

    // Pastikan pratinjau sudah terbentuk sebelum menggeser elemen
    final current = _hasPreview && _layout.isNotEmpty
        ? List<_PlacedElement>.from(_layout)
        : _makeMockLayout();

    String feedback = 'Tata letak diperbarui sesuai instruksi revisi.';
    if (q.contains('balik') || q.contains('tukar') || q.contains('flip')) {
      final flipped = _makeMockLayout(flipHorizontal: true);
      current
        ..clear()
        ..addAll(flipped);
      feedback = 'Urutan posisi elemen dibalik agar lebih proporsional.';
    } else if (q.contains('panggung')) {
      final idx = current.indexWhere(
        (p) => p.element.type.label.toLowerCase().contains('panggung'),
      );
      if (idx != -1) {
        final p = current[idx];
        double nx = p.x;
        double ny = p.y;
        if (q.contains('kanan')) {
          nx = math.max(margin, roomLength - p.element.width - margin);
          feedback = 'Panggung digeser ke sisi kanan ruangan.';
        } else if (q.contains('kiri')) {
          nx = margin;
          feedback = 'Panggung digeser ke sisi kiri ruangan.';
        } else if (q.contains('tengah')) {
          nx = math.max(margin, (roomLength - p.element.width) / 2);
          feedback = 'Panggung diposisikan di tengah ruangan.';
        } else if (q.contains('bawah') || q.contains('selatan')) {
          ny = math.max(margin, roomWidth - p.element.height - margin);
          feedback = 'Panggung digeser ke sisi bawah ruangan.';
        } else {
          ny = margin;
          feedback = 'Panggung digeser ke sisi atas ruangan.';
        }
        current[idx] = _PlacedElement(
          element: p.element,
          instanceIndex: p.instanceIndex,
          x: nx,
          y: ny,
        );
      }
    } else if (q.contains('kosong') || q.contains('pintu')) {
      final cleared = _makeMockLayout();
      current
        ..clear()
        ..addAll(cleared);
      feedback = 'Koridor depan pintu masuk sudah dikosongkan.';
    } else {
      // Penataan ulang otomatis bebas koridor pintu masuk
      final refreshed = _makeMockLayout();
      current
        ..clear()
        ..addAll(refreshed);
      feedback = 'Denah ditata ulang bebas koridor akses masuk.';
    }

    setState(() {
      _revisionNotes.add(note);
      _revisionController.clear();
      _hasPreview = true;
      _confirmed = false;
      _layout
        ..clear()
        ..addAll(current);
      _errors
        ..clear()
        ..addAll(_validateLayout(current));
      _warnings
        ..clear()
        ..addAll(_findOverlaps(current));
    });
    showPixelSnack(context, feedback, mascot: MascotPose.merayakan);
  }

  String _buildSvgString() {
    final rw = _roomLength ?? 20;
    final rh = _roomWidth ?? 12;
    const scale = 40.0;
    const pad = 48.0;
    final svgW = rw * scale + pad * 2;
    final svgH = rh * scale + pad * 2;
    final buf = StringBuffer()
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${svgW.toStringAsFixed(0)} ${svgH.toStringAsFixed(0)}">',
      )
      ..writeln(
        '  <rect width="${svgW.toStringAsFixed(0)}" height="${svgH.toStringAsFixed(0)}" fill="#F6F8FF"/>',
      )
      ..writeln(
        '  <rect x="$pad" y="$pad" width="${(rw * scale).toStringAsFixed(1)}" height="${(rh * scale).toStringAsFixed(1)}" fill="#FFFFFF" stroke="#102E66" stroke-width="3" rx="8"/>',
      )
      ..writeln(
        '  <text x="$pad" y="30" fill="#102E66" font-family="sans-serif" font-size="16" font-weight="bold">AIEM Blueprint 2D (${rw.toStringAsFixed(1)}m x ${rh.toStringAsFixed(1)}m) — Pintu Masuk: ${_entrance.label}</text>',
      );

    for (final p in _layout) {
      final ex = pad + p.x * scale;
      final ey = pad + p.y * scale;
      final ew = p.element.width * scale;
      final eh = p.element.height * scale;
      final label = p.displayLabel
          .replaceAll('&', '&amp;')
          .replaceAll('<', '&lt;');
      buf
        ..writeln(
          '  <rect x="${ex.toStringAsFixed(1)}" y="${ey.toStringAsFixed(1)}" width="${ew.toStringAsFixed(1)}" height="${eh.toStringAsFixed(1)}" fill="#EBF1FF" stroke="#245BCE" stroke-width="2" rx="6"/>',
        )
        ..writeln(
          '  <text x="${(ex + ew / 2).toStringAsFixed(1)}" y="${(ey + eh / 2).toStringAsFixed(1)}" fill="#102E66" font-family="sans-serif" font-size="13" font-weight="bold" text-anchor="middle">$label</text>',
        )
        ..writeln(
          '  <text x="${(ex + ew / 2).toStringAsFixed(1)}" y="${(ey + eh / 2 + 16).toStringAsFixed(1)}" fill="#2257B6" font-family="sans-serif" font-size="10" text-anchor="middle">(${p.x.toStringAsFixed(1)}, ${p.y.toStringAsFixed(1)}) m</text>',
        );
    }

    buf.writeln('</svg>');
    return buf.toString();
  }

  Future<void> _downloadJpg() async {
    if (!_hasPreview || _errors.isNotEmpty) return;
    try {
      final boundary = _previewBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('Pratinjau denah belum siap diekspor.');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Gagal membaca piksel gambar denah.');
      }
      final decoded = img.decodePng(byteData.buffer.asUint8List());
      if (decoded == null) {
        throw Exception('Gagal mengonversi gambar ke JPG.');
      }
      // Komposit di atas latar putih agar JPG tidak memiliki latar hitam
      final canvas = img.Image(
        width: decoded.width,
        height: decoded.height,
        numChannels: 3,
      );
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));
      img.compositeImage(canvas, decoded);
      final jpgBytes = img.encodeJpg(canvas, quality: 92);

      Directory outDir = Directory.systemTemp;
      if (!kIsWeb && Platform.isAndroid) {
        final dl = Directory('/storage/emulated/0/Download');
        if (await dl.exists()) outDir = dl;
      }
      final rawTitle = _blueprintTitleController.text.trim().isEmpty
          ? 'AIEM_Blueprint'
          : _blueprintTitleController.text.trim();
      final clean = rawTitle.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final fileName =
          clean.toLowerCase().endsWith('.jpg') ? clean : '$clean.jpg';
      final file = File('${outDir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(jpgBytes, flush: true);
      if (!mounted) return;
      showPixelSnack(
        context,
        'Denah .JPG tersimpan di ${file.path}',
        mascot: MascotPose.merayakan,
      );
      await OpenFilex.open(file.path);
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        'Gagal mengekspor .JPG: $e',
        mascot: MascotPose.sedih,
      );
    }
  }

  Future<void> _downloadSvg() async {
    if (!_hasPreview || _errors.isNotEmpty) return;
    try {
      final svg = _buildSvgString();
      Directory outDir = Directory.systemTemp;
      if (!kIsWeb && Platform.isAndroid) {
        final dl = Directory('/storage/emulated/0/Download');
        if (await dl.exists()) outDir = dl;
      }
      final rawTitle = _blueprintTitleController.text.trim().isEmpty
          ? 'AIEM_Blueprint'
          : _blueprintTitleController.text.trim();
      final clean = rawTitle.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final fileName =
          clean.toLowerCase().endsWith('.svg') ? clean : '$clean.svg';
      final file = File('${outDir.path}${Platform.pathSeparator}$fileName');
      await file.writeAsBytes(utf8.encode(svg), flush: true);
      if (!mounted) return;
      showPixelSnack(
        context,
        'Denah .SVG tersimpan di ${file.path}',
        mascot: MascotPose.merayakan,
      );
      await OpenFilex.open(file.path);
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        'Gagal mengekspor .SVG: $e',
        mascot: MascotPose.sedih,
      );
    }
  }

  Future<void> _confirmBlueprint(AiemControllers controllers) async {
    if (!_hasPreview || _errors.isNotEmpty || _confirmed) return;
    final title = _blueprintTitleController.text.trim();
    if (title.isEmpty) {
      showPixelSnack(context, 'Judul Blueprint wajib diisi.');
      return;
    }
    try {
      final svgBytes = Uint8List.fromList(utf8.encode(_buildSvgString()));
      final fname = title.toLowerCase().endsWith('.svg') ? title : '$title.svg';
      await controllers.comms.uploadPhysicalDocument(
        title: title,
        category: DocumentCategory.blueprint,
        access: _blueprintAccess,
        filename: fname,
        bytes: svgBytes,
      );
      if (!mounted) return;
      setState(() => _confirmed = true);
      showPixelSnack(
        context,
        'Blueprint .SVG tersimpan di Brankas Dokumen.',
        mascot: MascotPose.merayakan,
      );
    } catch (e) {
      if (!mounted) return;
      showPixelSnack(
        context,
        e.toString().replaceFirst('Exception: ', ''),
        mascot: MascotPose.sedih,
      );
    }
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
            isExpanded: true,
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
            isExpanded: true,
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
                      tooltip: 'Edit ${element.type.label}',
                      icon: const Icon(
                        Iconsax.edit_2_copy,
                        size: 18,
                        color: AppColors.primary,
                      ),
                      onPressed: () => _editElement(element),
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
                boundaryKey: _previewBoundaryKey,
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
            if (_errors.isEmpty && _layout.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: PixelButton(
                      label: 'Unduh .JPG',
                      icon: Iconsax.gallery_export_copy,
                      expand: true,
                      onPressed: _downloadJpg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PixelButton(
                      label: 'Unduh .SVG',
                      icon: Iconsax.document_download_copy,
                      variant: PixelButtonVariant.secondary,
                      expand: true,
                      onPressed: _downloadSvg,
                    ),
                  ),
                ],
              ),
            ],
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
        '${placed.instanceId} • ${placed.displayLabel} • '
        'x=${placed.x.toStringAsFixed(1)}, y=${placed.y.toStringAsFixed(1)} • '
        '${element.width}×${element.height} m',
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
            isExpanded: true,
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
  final _BlueprintElement? initial;

  const _AddBlueprintElementDialog({this.initial});

  @override
  State<_AddBlueprintElementDialog> createState() =>
      _AddBlueprintElementDialogState();
}

class _AddBlueprintElementDialogState
    extends State<_AddBlueprintElementDialog> {
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;
  late final TextEditingController _quantityController;
  late _ElementType _type;
  String? _error;

  @override
  void initState() {
    super.initState();
    final init = widget.initial;
    _widthController = TextEditingController(
      text: init != null ? init.width.toString() : '2',
    );
    _heightController = TextEditingController(
      text: init != null ? init.height.toString() : '2',
    );
    _quantityController = TextEditingController(
      text: init != null ? init.quantity.toString() : '1',
    );
    _type = init?.type ?? _ElementType.booth;
  }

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
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit elemen denah' : 'Tambah elemen denah'),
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
        PixelButton(
          label: isEdit ? 'Simpan' : 'Tambah',
          compact: true,
          onPressed: _submit,
        ),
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
  final GlobalKey boundaryKey;
  final double roomLength;
  final double roomWidth;
  final _RoomShape shape;
  final _EntranceSide entrance;
  final List<_PlacedElement> layout;

  const _BlueprintPreview({
    required this.boundaryKey,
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
        RepaintBoundary(
          key: boundaryKey,
          child: Container(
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
        placed.displayLabel,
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
