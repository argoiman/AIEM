import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:pixelarticons/pixel.dart';

// =========================================================================
// AIEM Pixel UI Kit — komponen dasar bergaya GDGoC IPB:
// sudut tajam, garis tinta navy, bayangan keras, label mono & judul piksel.
// =========================================================================

/// Membangun ulang widget setiap kali salah satu controller berubah.
class AiemBuilder extends StatelessWidget {
  final Widget Function(BuildContext context, AiemControllers c) builder;

  const AiemBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    final controllers = AiemScope.of(context);
    return ListenableBuilder(
      listenable: controllers.any,
      builder: (context, _) => builder(context, controllers),
    );
  }
}

/// Latar kertas dengan grid tipis seperti situs GDGoC.
class GridPaperBackground extends StatelessWidget {
  final Widget child;
  final Color color;
  final double cell;

  const GridPaperBackground({
    super.key,
    required this.child,
    this.color = AppColors.paper,
    this.cell = 28,
  });

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color,
      child: CustomPaint(
        painter: _GridPainter(cell),
        child: child,
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  final double cell;

  _GridPainter(this.cell);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.gridLine
      ..strokeWidth = 1;
    for (double x = 0; x <= size.width; x += cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) => oldDelegate.cell != cell;
}

/// Kotak dasar: border tinta + bayangan keras. Bisa ditekan.
class PixelCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final Color shadowColor;
  final double shadow;
  final double borderWidth;
  final VoidCallback? onTap;
  final String? semanticLabel;

  const PixelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.color = AppColors.white,
    this.borderColor = AppColors.ink,
    this.shadowColor = AppColors.ink,
    this.shadow = AppTheme.shadowOffset,
    this.borderWidth = AppTheme.borderWidth,
    this.onTap,
    this.semanticLabel,
  });

  @override
  State<PixelCard> createState() => _PixelCardState();
}

class _PixelCardState extends State<PixelCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final shadow = _pressed ? 0.0 : widget.shadow;
    final travel = _pressed ? widget.shadow : 0.0;

    final box = AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      transform: Matrix4.translationValues(travel, travel, 0),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.color,
        border: Border.all(color: widget.borderColor, width: widget.borderWidth),
        boxShadow: shadow <= 0
            ? null
            : [
                BoxShadow(
                  color: widget.shadowColor,
                  offset: Offset(shadow, shadow),
                ),
              ],
      ),
      child: widget.child,
    );

    final padded = Padding(
      padding: EdgeInsets.only(right: widget.shadow, bottom: widget.shadow),
      child: box,
    );

    if (widget.onTap == null) return padded;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: padded,
      ),
    );
  }
}

enum PixelButtonVariant { primary, secondary, danger, success, dark, warning }

class PixelButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final IconData? trailingIcon;
  final PixelButtonVariant variant;
  final bool expand;
  final bool compact;

  const PixelButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.trailingIcon,
    this.variant = PixelButtonVariant.primary,
    this.expand = false,
    this.compact = false,
  });

  (Color, Color) get _colors {
    switch (variant) {
      case PixelButtonVariant.primary:
        // Tombol aksi utama (CTA) memakai warna aksen oranye.
        return (AppColors.accent, AppColors.onAccent(AppColors.accent));
      case PixelButtonVariant.secondary:
        return (AppColors.white, AppColors.ink);
      case PixelButtonVariant.danger:
        return (AppColors.danger, AppColors.white);
      case PixelButtonVariant.success:
        return (AppColors.success, AppColors.onAccent(AppColors.success));
      case PixelButtonVariant.dark:
        return (AppColors.ink, AppColors.white);
      case PixelButtonVariant.warning:
        return (AppColors.warning, AppColors.ink);
    }
  }

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null;
    final (bg, fg) = _colors;
    final color = disabled ? AppColors.paperDeep : bg;
    final textColor = disabled ? AppColors.muted : fg;
    final size = compact ? 12.5 : 14.0;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: size + 4, color: textColor),
          SizedBox(width: compact ? 6 : 8),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: size,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ),
        if (trailingIcon != null) ...[
          SizedBox(width: compact ? 6 : 10),
          Icon(trailingIcon, size: size + 4, color: textColor),
        ],
      ],
    );

    return PixelCard(
      onTap: onPressed,
      semanticLabel: label,
      color: color,
      borderColor: disabled ? AppColors.line : AppColors.ink,
      shadow: disabled ? 0 : (compact ? 2 : 3),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 12 : 18,
        vertical: compact ? 8 : 13,
      ),
      child: content,
    );
  }
}

/// Blok label besar seperti "BELAJAR TEKNOLOGI" di hero GDGoC.
class PixelBanner extends StatelessWidget {
  final String text;
  final Color color;
  final Color textColor;
  final double size;

  const PixelBanner({
    super.key,
    required this.text,
    this.color = AppColors.primary,
    this.textColor = AppColors.white,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4, bottom: 4),
      padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: size * 0.3),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink, width: AppTheme.borderWidth),
        boxShadow: const [
          BoxShadow(color: AppColors.ink, offset: Offset(4, 4)),
        ],
      ),
      child: Text(
        text.toUpperCase(),
        style: AppText.pixel(size: size, color: textColor),
      ),
    );
  }
}

/// Label kecil mono, misal "MISI 01 / 03".
class MonoKicker extends StatelessWidget {
  final String text;
  final Color color;
  final double size;

  const MonoKicker(
    this.text, {
    super.key,
    this.color = AppColors.muted,
    this.size = 10.5,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: AppText.mono(size: size, color: color),
    );
  }
}

/// Kotak ikon persegi berwarna (seperti ikon </> di situs GDGoC).
class PixelIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  /// Default: tinta untuk aksen terang (kuning/mint), putih untuk lainnya.
  final Color? iconColor;
  final bool outlined;

  const PixelIconBox({
    super.key,
    required this.icon,
    this.color = AppColors.primary,
    this.size = 40,
    this.iconColor,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.only(right: 2, bottom: 2),
      decoration: BoxDecoration(
        color: outlined ? AppColors.white : color,
        border: Border.all(
          color: outlined ? color : AppColors.ink,
          width: AppTheme.borderWidth,
        ),
        boxShadow: [
          BoxShadow(
            color: outlined ? color : AppColors.ink,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: outlined ? color : (iconColor ?? AppColors.onAccent(color)),
      ),
    );
  }
}

/// Header bagian: ikon kotak berwarna + kicker mono + judul Poppins.
class PixelSectionHeader extends StatelessWidget {
  final String kicker;
  final String title;
  final IconData icon;
  final Color color;
  final Widget? trailing;

  const PixelSectionHeader({
    super.key,
    required this.kicker,
    required this.title,
    required this.icon,
    this.color = AppColors.primary,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 12),
      child: Row(
        children: [
          PixelIconBox(icon: icon, color: color, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MonoKicker(kicker),
                const SizedBox(height: 3),
                Text(
                  title,
                  // Judul selalu warna teks utama; warna aksen cukup di ikon.
                  style: AppText.heading(size: 20, color: AppColors.ink),
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Chip status kecil bergaya label mono.
class PixelTag extends StatelessWidget {
  final String label;
  final Color color;
  final bool filled;
  final IconData? icon;

  const PixelTag({
    super.key,
    required this.label,
    this.color = AppColors.ink,
    this.filled = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fg = filled
        ? AppColors.onAccent(color)
        : AppColors.textOf(color);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: filled ? color : AppColors.softOf(color),
        border: Border.all(color: filled ? AppColors.ink : color, width: 1),
      ),
      // Text.rich (bukan Row) agar label panjang membungkus di ruang sempit
      // tanpa overflow, namun tetap aman di dalam Row yang lebarnya tak terbatas.
      child: Text.rich(
        TextSpan(
          children: [
            if (icon != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(icon, size: 11, color: fg),
                ),
              ),
            TextSpan(text: label.toUpperCase()),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppText.mono(
          size: 9.5,
          color: fg,
          weight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

/// Progress bar bersegmen ala piksel.
class PixelProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final int segments;
  final double height;

  /// Posisi penanda ambang (0–1), misal `[0.4, 0.7]`.
  final List<double> markers;
  final Color markerColor;

  const PixelProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.segments = 20,
    this.height = 12,
    this.markers = const [],
    this.markerColor = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final filled = (clamped * segments).round();
    final bar = Container(
        height: height,
        padding: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(
          color: AppColors.paperDeep,
          border: Border.all(color: AppColors.ink, width: 1.2),
        ),
        child: Row(
          children: List.generate(segments, (i) {
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: i == segments - 1 ? 0 : 1.5),
                color: i < filled ? color : Colors.transparent,
              ),
            );
          }),
        ),
      );
    return Semantics(
      value: '${(clamped * 100).round()}%',
      child: markers.isEmpty
          ? bar
          : LayoutBuilder(
              builder: (context, constraints) => Stack(
                clipBehavior: Clip.none,
                children: [
                  bar,
                  for (final m in markers)
                    Positioned(
                      left: constraints.maxWidth * m.clamp(0.0, 1.0) - 1,
                      top: -4,
                      bottom: -4,
                      child: Container(width: 2, color: markerColor),
                    ),
                ],
              ),
            ),
    );
  }
}

/// Segmented control / tab kecil.
class PixelSegmented<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color activeColor;

  const PixelSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.activeColor = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: options.map((option) {
          final isActive = option.$1 == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: PixelCard(
              onTap: () => onChanged(option.$1),
              semanticLabel: option.$2,
              color: isActive ? AppColors.ink : AppColors.white,
              shadowColor: isActive ? activeColor : AppColors.ink,
              shadow: isActive ? 3 : 2,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                option.$2,
                style: TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isActive ? AppColors.white : AppColors.ink,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Angka statistik besar dengan label mono.
class PixelStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final IconData? icon;

  const PixelStat({
    super.key,
    required this.value,
    required this.label,
    this.color = AppColors.ink,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return PixelCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      shadow: 3,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: color),
                const SizedBox(width: 5),
              ],
              Expanded(
                child: MonoKicker(label, size: 9.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.heading(
                size: 26,
                // Kuning terlalu pucat untuk angka: pakai versi gelapnya.
                color: color == AppColors.warning ? AppColors.warningDeep : color,
                height: 1.1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyStateBox extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyStateBox({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return PixelCard(
      color: AppColors.paperDeep,
      shadow: 0,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          PixelIconBox(icon: icon, color: AppColors.muted, outlined: true),
          const SizedBox(height: 10),
          Text(title, style: AppText.title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: AppText.caption, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// Avatar persegi berisi inisial.
class PixelAvatar extends StatelessWidget {
  final String initials;
  final Color color;
  final double size;

  const PixelAvatar({
    super.key,
    required this.initials,
    this.color = AppColors.primary,
    this.size = 36,
  });

  /// Warna identitas tetap untuk satu orang (sama di chat & daftar anggota).
  static Color colorFor(String seed) => AppColors.personColor(seed);

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.onAccent(color);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink, width: AppTheme.borderWidth),
      ),
      child: Text(initials, style: AppText.pixel(size: size * 0.36, color: fg)),
    );
  }
}

/// Logo AIEM: kalender piksel berisi tim. Digambar dari grid 16x16 yang
/// sama persis dengan `assets/logo/aiem_logo.svg`.
class AiemLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final Color wordColor;

  const AiemLogo({
    super.key,
    this.size = 28,
    this.showWordmark = true,
    this.wordColor = AppColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    final mark = SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(painter: _AiemMarkPainter()),
    );

    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.35),
        Text('AIEM', style: AppText.pixel(size: size * 0.78, color: wordColor)),
      ],
    );
  }
}

/// Penggambar logo AIEM. Setiap entri: (x, y, lebar, tinggi, warna) dalam
/// satuan sel grid 16x16 — selaraskan dengan `assets/logo/aiem_logo.svg`.
class _AiemMarkPainter extends CustomPainter {
  const _AiemMarkPainter();

  static const List<(double, double, double, double, Color)> _rects = [
    (2, 15, 12, 1, AppColors.ink), // bayangan keras
    (1, 1, 14, 1, AppColors.primary), // bingkai kalender
    (0, 2, 16, 2, AppColors.primary),
    (0, 4, 1, 10, AppColors.primary),
    (15, 4, 1, 10, AppColors.primary),
    (1, 14, 14, 1, AppColors.primary),
    (1, 4, 14, 10, AppColors.white), // isi kertas
    (3, 0, 2, 2, AppColors.accent), // ring kalender
    (11, 0, 2, 2, AppColors.accent),
    (7, 6, 2, 2, AppColors.accent), // ketua (tengah)
    (6, 9, 4, 4, AppColors.accent),
    (3, 8, 2, 2, AppColors.primary), // anggota kiri
    (2, 11, 4, 2, AppColors.primary),
    (11, 8, 2, 2, AppColors.primary), // anggota kanan
    (10, 11, 4, 2, AppColors.primary),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.shortestSide / 16;
    final paint = Paint()..isAntiAlias = false;
    for (final (x, y, w, h, color) in _rects) {
      paint.color = color;
      canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, w * cell, h * cell), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Baris merek kecil "logo + AIEM" untuk app bar setiap halaman,
/// opsional diikuti keterangan (misal nama proyek).
class AiemBrandKicker extends StatelessWidget {
  final String? text;

  const AiemBrandKicker({super.key, this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const AiemLogo(size: 18),
        if (text != null) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '• ${text!.toUpperCase()}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.mono(size: 9.5, letterSpacing: 0.8),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol kembali "<" berbingkai piksel, lebih besar dari ikon bawaan.
class PixelBackButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final String tooltip;

  const PixelBackButton({
    super.key,
    this.onPressed,
    this.tooltip = 'Kembali',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Tooltip(
        message: tooltip,
        child: PixelCard(
          onTap: onPressed ?? () => Navigator.of(context).maybePop(),
          semanticLabel: tooltip,
          shadow: 2,
          padding: EdgeInsets.zero,
          child: const SizedBox(
            width: 40,
            height: 40,
            child: Icon(Pixel.chevronleft, size: 30, color: AppColors.ink),
          ),
        ),
      ),
    );
  }
}

/// Garis putus-putus horizontal ala jalan di situs GDGoC.
class DashedDivider extends StatelessWidget {
  final Color color;

  const DashedDivider({super.key, this.color = AppColors.line});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 10).floor();
        return Row(
          children: List.generate(
            count,
            (_) => Expanded(
              child: Container(
                height: 1.5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                color: color,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet standar AIEM: judul piksel + tombol tutup.
Future<T?> showPixelSheet<T>(
  BuildContext context, {
  required String kicker,
  required String title,
  required WidgetBuilder builder,
  Color color = AppColors.primary,
}) {
  final controllers = AiemScope.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
      return AiemScope(
        controllers: controllers,
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(width: 44, height: 5, color: AppColors.ink),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(width: 10, height: 26, color: color),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MonoKicker(kicker),
                          const SizedBox(height: 2),
                          Text(
                            title,
                            style: AppText.heading(size: 20),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Pixel.close, color: AppColors.ink),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Builder(builder: builder),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Dialog input teks singkat (alasan penolakan, tautan, dsb.).
Future<String?> showPixelInputDialog(
  BuildContext context, {
  required String title,
  required String label,
  String? hint,
  String confirmLabel = 'Simpan',
  bool required = true,
  String initial = '',
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(labelText: label, hintText: hint),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: const Text('Batal'),
        ),
        PixelButton(
          label: confirmLabel,
          compact: true,
          onPressed: () {
            final value = controller.text.trim();
            if (required && value.isEmpty) return;
            Navigator.of(dialogContext).pop(value);
          },
        ),
      ],
    ),
  );
}

Future<bool> showPixelConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Ya, Lanjutkan',
  PixelButtonVariant variant = PixelButtonVariant.primary,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message, style: AppText.body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Batal'),
        ),
        PixelButton(
          label: confirmLabel,
          compact: true,
          variant: variant,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}

void showPixelSnack(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Push halaman baru sambil membawa AiemScope.
Future<T?> pushAiemPage<T>(BuildContext context, WidgetBuilder builder) {
  final controllers = AiemScope.of(context);
  return Navigator.of(context).push<T>(
    MaterialPageRoute(
      builder: (routeContext) => AiemScope(
        controllers: controllers,
        child: Builder(builder: builder),
      ),
    ),
  );
}

/// Kerangka halaman modul: AppBar piksel + latar grid.
class PixelPageScaffold extends StatelessWidget {
  final String kicker;
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Color accent;
  final Widget? floatingActionButton;

  const PixelPageScaffold({
    super.key,
    required this.kicker,
    required this.title,
    required this.body,
    this.actions,
    this.accent = AppColors.primary,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 0,
        leadingWidth: 64,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop() ? const PixelBackButton() : null,
        title: Row(
          children: [
            Container(width: 6, height: 36, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AiemBrandKicker(text: kicker),
                  const SizedBox(height: 3),
                  Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.heading(size: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: actions,
      ),
      floatingActionButton: floatingActionButton,
      body: GridPaperBackground(child: body),
    );
  }
}
