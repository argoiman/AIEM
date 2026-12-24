import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:aiem/views/widgets/mascot.dart';

export 'package:aiem/views/widgets/mascot.dart';

// =========================================================================
// AIEM UI Kit — Refined Operational Claymorphism (DESIGN-2).
// Permukaan datar untuk data padat, clay terangkat untuk elemen kunci yang
// bisa disentuh, clay tertanam untuk sumur kontrol. Nama kelas `Pixel*`
// dipertahankan agar seluruh layar otomatis ikut sistem desain ini.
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

/// Latar halaman polos (#F8FAFC).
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = (isDark && color == AppColors.paper)
        ? AppColors.darkPaper
        : color;
    return ColoredBox(color: bg, child: child);
  }
}

/// Kartu dasar AIEM.
///
/// [surface] menentukan perlakuan clay. Bila tidak diisi: kartu yang bisa
/// ditekan memakai clay terangkat, sisanya permukaan datar bergaris tipis.
/// [shadowColor] memberi rona bayangan; [borderColor] selain bawaan
/// menjadi garis tepi berwarna; [shadow] ≤ 0 mematikan bayangan.
class PixelCard extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color borderColor;
  final Color shadowColor;
  final double shadow;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final ClaySurface? surface;

  const PixelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = AppColors.white,
    this.borderColor = AppColors.ink,
    this.shadowColor = AppColors.navy,
    this.shadow = AppTheme.shadowOffset,
    this.borderWidth = 1,
    this.borderRadius,
    this.onTap,
    this.semanticLabel,
    this.surface,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius =
        widget.borderRadius ?? BorderRadius.circular(AppTheme.radiusCard);
    final surface = widget.surface ??
        (widget.onTap != null ? ClaySurface.raised : ClaySurface.flat);
    final customBorder = widget.borderColor != AppColors.ink;
    final isWhite = widget.color == AppColors.white;
    final resolvedBg = isDark
        ? (isWhite
            ? AppColors.darkCard
            : (widget.color == AppColors.paper ||
                    widget.color == AppColors.surface ||
                    widget.color == AppColors.surfaceMuted)
                ? AppColors.darkSurface
                : widget.color)
        : widget.color;
    final resolvedLine = isDark ? AppColors.darkLine : AppColors.line;

    BoxDecoration decoration;
    switch (surface) {
      case ClaySurface.inset:
        decoration = AppTheme.insetDecoration(radius: AppTheme.radiusCard)
            .copyWith(borderRadius: radius);
      case ClaySurface.raised:
        decoration = BoxDecoration(
          color: resolvedBg,
          borderRadius: radius,
          border: customBorder
              ? Border.all(
                  color: widget.borderColor.withValues(alpha: 0.45),
                  width: widget.borderWidth,
                )
              : (isWhite ? Border.all(color: resolvedLine) : null),
          boxShadow: isDark
              ? null
              : (widget.shadow <= 0 || _pressed
                  ? AppTheme.flatShadow
                  : AppTheme.softShadow(widget.shadowColor)),
        );
      case ClaySurface.flat:
        decoration = BoxDecoration(
          color: resolvedBg,
          borderRadius: radius,
          border: customBorder
              ? Border.all(
                  color: widget.borderColor.withValues(alpha: 0.55),
                  width: widget.borderWidth,
                )
              : (isWhite ? Border.all(color: resolvedLine) : null),
          boxShadow: (isDark || widget.shadow <= 0)
              ? null
              : AppTheme.flatShadow,
        );
    }

    final box = AnimatedScale(
      duration: const Duration(milliseconds: 90),
      scale: _pressed ? 0.985 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: widget.padding,
        decoration: decoration,
        child: widget.child,
      ),
    );

    if (widget.onTap == null) return box;

    return Semantics(
      button: true,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapUp: (_) => _setPressed(false),
        onTapCancel: () => _setPressed(false),
        onTap: widget.onTap,
        child: box,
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

  (Color, Color) _colorsFor(bool isDark) {
    switch (variant) {
      case PixelButtonVariant.primary:
        return (isDark ? AppColors.royalBlue : AppColors.primary, AppColors.white);
      case PixelButtonVariant.secondary:
        return isDark
            ? (AppColors.darkSurface, AppColors.darkInk)
            : (AppColors.white, AppColors.primaryDeep);
      case PixelButtonVariant.danger:
        return (AppColors.danger, AppColors.white);
      case PixelButtonVariant.success:
        return (AppColors.success, AppColors.white);
      case PixelButtonVariant.dark:
        return isDark
            ? (AppColors.royalBlue, AppColors.white)
            : (AppColors.ink, AppColors.white);
      case PixelButtonVariant.warning:
        return isDark
            ? (AppColors.warning.withValues(alpha: 0.24), const Color(0xFFFFCA74))
            : (AppColors.warningSoft, AppColors.warningDeep);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = onPressed == null;
    final (bg, fg) = _colorsFor(isDark);
    final color = disabled
        ? (isDark ? AppColors.darkSurface : AppColors.surfaceMuted)
        : bg;
    final textColor = disabled
        ? (isDark ? AppColors.darkSubtle : AppColors.subtle)
        : fg;
    final size = compact ? 13.5 : 14.5;
    final outlined = variant == PixelButtonVariant.secondary ||
        variant == PixelButtonVariant.warning;

    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: size + 3, color: textColor),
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
          Icon(trailingIcon, size: size + 3, color: textColor),
        ],
      ],
    );

    return PixelCard(
      onTap: onPressed,
      semanticLabel: label,
      color: color,
      surface: disabled || outlined ? ClaySurface.flat : ClaySurface.raised,
      shadow: disabled ? 0 : 1,
      shadowColor: outlined ? AppColors.ink : bg,
      borderColor: outlined && !disabled
          ? (variant == PixelButtonVariant.warning
              ? AppColors.warning
              : (isDark ? AppColors.darkLine : AppColors.line))
          : AppColors.ink,
      borderRadius: BorderRadius.circular(compact ? 14 : 16),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 15 : 22,
        vertical: compact ? 11 : 15,
      ),
      child: content,
    );
  }
}

/// Judul besar berlatar warna (dipakai di halaman login).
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
      padding: EdgeInsets.symmetric(horizontal: size * 0.7, vertical: size * 0.35),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        text,
        style: AppText.heading(size: size, color: textColor, weight: FontWeight.w700),
      ),
    );
  }
}

/// Label kecil abu-abu (meta/keterangan di atas judul).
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
    Theme.of(context);
    return Text(
      _sentenceCase(text),
      style: AppText.mono(size: size + 0.5, color: color),
    );
  }
}

/// Huruf besar di awal kalimat saja; teks yang sudah bercampur dibiarkan.
String _sentenceCase(String text) {
  if (text.isEmpty) return text;
  final isAllCaps = text == text.toUpperCase() && text != text.toLowerCase();
  if (!isAllCaps) return text[0].toUpperCase() + text.substring(1);
  final lower = text.toLowerCase();
  return lower[0].toUpperCase() + lower.substring(1);
}

/// Wadah ikon: persegi membulat berlatar pastel sesuai warna semantik.
class PixelIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: outlined
            ? (isDark ? AppColors.darkSurface : AppColors.surface)
            : AppColors.pastelOf(color),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: outlined
            ? Border.all(color: isDark ? AppColors.darkLine : AppColors.line)
            : null,
      ),
      child: Icon(
        icon,
        size: size * 0.5,
        color: outlined
            ? (isDark ? AppColors.darkMuted : AppColors.muted)
            : (iconColor ?? AppColors.textOf(color)),
      ),
    );
  }
}

/// Header bagian: judul seksi + keterangan kecil, opsional aksi di kanan.
/// [icon] dan [color] dipertahankan untuk kompatibilitas pemanggil, namun
/// tidak lagi digambar sebagai gelembung dekoratif.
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
    Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.heading(size: 18)),
                const SizedBox(height: 2),
                Text(_sentenceCase(kicker), style: AppText.caption),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Chip status kecil: latar lembut + teks berwarna (atau terisi penuh).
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = filled ? AppColors.onAccent(color) : AppColors.textOf(color);
    final bg = filled
        ? color
        : (color == AppColors.ink || color == AppColors.muted
            ? (isDark ? AppColors.darkSurface : AppColors.surfaceMuted)
            : AppColors.softOf(color));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTheme.radiusChip),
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
                  child: Icon(icon, size: 12, color: fg),
                ),
              ),
            TextSpan(text: _sentenceCase(label)), // Im flagging this since it uses _sentenceCase -H
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
          height: 1.25,
        ),
      ),
    );
  }
}

/// Progress bar berbentuk pil dengan track lembut.
class PixelProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final int segments;
  final double height;

  /// Posisi penanda ambang (0–1), misal `[0.4, 0.7]`.
  final List<double> markers;
  final Color markerColor;

  /// Warna track; default turunan lembut dari [color].
  final Color? trackColor;

  const PixelProgressBar({
    super.key,
    required this.value,
    this.color = AppColors.primary,
    this.segments = 20,
    this.height = 8,
    this.markers = const [],
    this.markerColor = AppColors.ink,
    this.trackColor,
  });

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final track = trackColor ?? color.withValues(alpha: 0.14);
    return Semantics(
      value: '${(clamped * 100).round()}%',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return SizedBox(
            width: width,
            height: height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: track,
                      borderRadius: BorderRadius.circular(height),
                    ),
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: width * clamped,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(height),
                  ),
                ),
                for (final m in markers)
                  Positioned(
                    left: width * m.clamp(0.0, 1.0) - 1,
                    top: -3,
                    bottom: -3,
                    child: Container(
                      width: 2,
                      decoration: BoxDecoration(
                        color: markerColor,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Segmented control: sumur clay tertanam dengan pilihan aktif terangkat.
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

  Widget _option((T, String) option, {required bool fill}) {
    final isActive = option.$1 == selected;
    final pill = Semantics(
      button: true,
      selected: isActive,
      label: option.$2,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(option.$1),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          alignment: fill ? Alignment.center : null,
          decoration: BoxDecoration(
            color: isActive ? AppColors.adaptiveCard : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isActive && !AppColors.darkMode
                ? [
                    BoxShadow(
                      color: const Color(0xFF23264B).withValues(alpha: 0.08),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : null,
          ),
          child: Text(
            option.$2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 14,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
              color: isActive
                  ? (AppColors.darkMode
                      ? const Color(0xFF8AB4FF)
                      : AppColors.primary)
                  : AppColors.adaptiveMuted,
            ),
          ),
        ),
      ),
    );
    return fill ? Expanded(child: pill) : pill;
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final fill = options.length <= 3;
    final row = Row(
      mainAxisSize: fill ? MainAxisSize.max : MainAxisSize.min,
      children: [for (final o in options) _option(o, fill: fill)],
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: AppTheme.insetDecoration(),
      child: fill
          ? row
          : SingleChildScrollView(scrollDirection: Axis.horizontal, child: row),
    );
  }
}

/// Metrik ringkas (permukaan datar): label kecil, nilai tebal, ikon opsional.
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
    Theme.of(context);
    return PixelCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      child: Row(
        children: [
          if (icon != null) ...[
            PixelIconBox(
              icon: icon!,
              color: color == AppColors.ink ? AppColors.primary : color,
              size: 36,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: AppText.pixel(
                      size: 20,
                      color: AppColors.textOf(color),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
              ],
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

  /// Pose maskot yang menggantikan ikon. Jika null, ikon yang ditampilkan.
  final MascotPose? mascot;

  const EmptyStateBox({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.mascot,
  });

  @override
  Widget build(BuildContext context) {
    return PixelCard(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (mascot != null)
            AiemMascot(pose: mascot!, height: 112)
          else
            PixelIconBox(icon: icon, color: AppColors.muted, outlined: true, size: 48),
          const SizedBox(height: 12),
          Text(title, style: AppText.title, textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message, style: AppText.caption, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

/// Avatar bulat berisi inisial dengan warna khas tiap orang.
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
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.white, width: 2),
      ),
      child: Text(
        initials,
        style: TextStyle(
          fontFamily: AppFonts.body,
          fontSize: size * 0.36,
          fontWeight: FontWeight.w600,
          color: AppColors.onAccent(color),
        ),
      ),
    );
  }
}

/// Logo AIEM: maskot Bintang yang mengedipkan mata
/// (`assets/logo/aiem_logo.webp`, tersedia 1x/2.0x/3.0x).
class AiemLogo extends StatelessWidget {
  static const String asset = 'assets/logo/aiem_logo.webp';

  final double size;
  final bool showWordmark;
  final Color wordColor;

  const AiemLogo({
    super.key,
    this.size = 28,
    this.showWordmark = true,
    this.wordColor = AppColors.navy,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mark = Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: showWordmark,
      semanticLabel: showWordmark ? null : 'Logo AIEM',
      errorBuilder: (_, _, _) => SizedBox(width: size, height: size),
    );

    if (!showWordmark) return mark;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: size * 0.3),
        Text(
          'AIEM',
          style: AppText.heading(
            size: size * 0.72,
            color: (isDark && wordColor == AppColors.navy)
                ? AppColors.darkInk
                : wordColor,
            weight: FontWeight.w700,
            height: 1,
          ),
        ),
      ],
    );
  }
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
        const AiemLogo(size: 16),
        if (text != null) ...[
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '• $text',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.caption.copyWith(fontSize: 11.5),
            ),
          ),
        ],
      ],
    );
  }
}

/// Tombol ikon bulat berlatar abu-abu muda (kembali, aksi app bar).
class PixelIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String tooltip;
  final Color? color;
  final double size;

  const PixelIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(size * 0.32),
    );
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(size * 0.32),
            boxShadow: isDark ? null : AppTheme.flatShadow,
          ),
          child: Material(
            color: isDark ? AppColors.darkCard : AppColors.white,
            shape: shape.copyWith(
              side: BorderSide(
                color: isDark ? AppColors.darkLine : AppColors.line,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onPressed,
              child: SizedBox(
                width: size,
                height: size,
                child: Icon(
                  icon,
                  size: size * 0.46,
                  color: color ?? (isDark ? AppColors.darkInk : AppColors.navy),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tombol kembali "<" bulat, lebih besar dari ikon bawaan.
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
      child: PixelIconButton(
        icon: Iconsax.arrow_left_2_copy,
        tooltip: tooltip,
        onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
      ),
    );
  }
}

/// Garis pemisah tipis.
class DashedDivider extends StatelessWidget {
  final Color color;

  const DashedDivider({super.key, this.color = AppColors.line});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      height: 1,
      color: (isDark && color == AppColors.line) ? AppColors.darkLine : color,
    );
  }
}

/// Bottom sheet standar AIEM: pegangan, judul, dan tombol tutup.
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: AppText.heading(size: 19)),
                          const SizedBox(height: 2),
                          MonoKicker(kicker, color: AppColors.textOf(color)),
                        ],
                      ),
                    ),
                    PixelIconButton(
                      icon: Iconsax.close_circle_copy,
                      tooltip: 'Tutup',
                      size: 38,
                      onPressed: () => Navigator.of(sheetContext).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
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
  String? description, // Description -H
}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Column( // To add a description separate from the dialog box, this will make sure on mobile phones they dont get cut off -H
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            decoration: InputDecoration(labelText: label, hintText: hint),
          ),
          if (description != null) ...[
            const SizedBox(height: 12),
            Text(description, style: AppText.caption),
          ],
        ],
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

/// Menampilkan snackbar. Beri [mascot] untuk momen penting, misalnya
/// [MascotPose.merayakan] saat aksi berhasil atau [MascotPose.sedih] saat gagal.
void showPixelSnack(
  BuildContext context,
  String message, {
  MascotPose? mascot,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        padding: mascot == null ? null : const EdgeInsets.fromLTRB(8, 6, 16, 6),
        content: mascot == null
            ? Text(message)
            : Row(
                children: [
                  AiemMascot(pose: mascot, height: 52),
                  const SizedBox(width: 8),
                  Expanded(child: Text(message)),
                ],
              ),
      ),
    );
}

/// Banner pesan error dengan maskot sedih (dipakai di form login & daftar).
class MascotErrorBanner extends StatelessWidget {
  final String message;

  const MascotErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(6, 6, 13, 6),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const AiemMascot(pose: MascotPose.sedih, height: 60),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                message,
                style: AppText.caption.copyWith(
                  color: AppColors.dangerDeep,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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

/// Kerangka halaman modul: app bar bersih + tombol kembali bulat.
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
    Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 4,
        leadingWidth: 66,
        automaticallyImplyLeading: false,
        leading: Navigator.of(context).canPop() ? const PixelBackButton() : null,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AiemBrandKicker(text: kicker),
            const SizedBox(height: 4),
            Text(
              title,
              overflow: TextOverflow.ellipsis,
              style: AppText.heading(size: 19),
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
