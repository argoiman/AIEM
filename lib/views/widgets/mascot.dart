import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:aiem/config/app_theme.dart';

/// Pose maskot SatarVen. Setiap pose punya gambar WebP 1x/2.0x/3.0x di
/// `assets/mascot/` (kanvas sama, jadi ukuran karakter konsisten antar pose).
enum MascotPose {
  menyapa('menyapa', 'SatarVen melambaikan tangan'),
  megafon('megafon', 'SatarVen memegang megafon'),
  bingung('bingung', 'SatarVen mencari dengan kaca pembesar'),
  merayakan('merayakan', 'SatarVen merayakan'),
  sedih('sedih', 'SatarVen terlihat sedih'),
  berpikir('berpikir', 'SatarVen sedang berpikir'),
  membawaJam('membawa_jam', 'SatarVen membawa stopwatch'),
  membawaKalkulator('membawa_kalkulator', 'SatarVen membawa kalkulator'),
  membawaMap('membawa_map', 'SatarVen membawa map dokumen'),
  membawaKamera('membawa_kamera', 'SatarVen membawa kamera'),
  membawaPenggaris('membawa_penggaris', 'SatarVen membawa penggaris dan denah');

  final String file;
  final String description;

  const MascotPose(this.file, this.description);

  String get asset => 'assets/mascot/$file.webp';
}

/// Rasio lebar : tinggi kanvas gambar maskot.
const double kMascotAspectRatio = 217 / 180;

/// Gambar maskot statis. Bersifat dekoratif secara default (tidak dibacakan
/// pembaca layar) karena teks di sekitarnya sudah menjelaskan konteksnya.
class AiemMascot extends StatelessWidget {
  final MascotPose pose;
  final double height;
  final bool decorative;

  const AiemMascot({
    super.key,
    required this.pose,
    this.height = 120,
    this.decorative = true,
  });

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      pose.asset,
      height: height,
      width: height * kMascotAspectRatio,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: decorative,
      semanticLabel: decorative ? null : pose.description,
      errorBuilder: (_, _, _) =>
          SizedBox(height: height, width: height * kMascotAspectRatio),
    );
    return image;
  }
}

/// Maskot Bintang dengan animasi masuk halus (spring settle) & lingkaran sorotan lembut.
/// Menghormati pengaturan reduce-motion sistem dan hemat baterai.
class AiemMascotFloating extends StatefulWidget {
  final MascotPose pose;
  final double height;
  final Color? glowColor;
  final double floatDistance;

  const AiemMascotFloating({
    super.key,
    required this.pose,
    this.height = 96,
    this.glowColor,
    this.floatDistance = 4.0,
  });

  @override
  State<AiemMascotFloating> createState() => _AiemMascotFloatingState();
}

class _AiemMascotFloatingState extends State<AiemMascotFloating>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _dy;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _scale = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack),
    );
    _dy = Tween<double>(begin: widget.floatDistance * 2.2, end: 0.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disable) {
      _ctrl.value = 1.0;
    } else if (_ctrl.status == AnimationStatus.dismissed) {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final glow = widget.glowColor ?? Colors.white;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _dy.value),
        child: Transform.scale(scale: _scale.value, child: child),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: widget.height * 0.96,
            height: widget.height * 0.96,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  glow.withValues(alpha: 0.34),
                  glow.withValues(alpha: 0.10),
                  glow.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          AiemMascot(pose: widget.pose, height: widget.height),
        ],
      ),
    );
  }
}

/// Kartu sorotan maskot Bintang yang menonjol, modern, dan responsif.
/// Cocok dipasang di header halaman, modul, dan kartu sambutan.
class AiemMascotSpotlightCard extends StatelessWidget {
  final MascotPose pose;
  final String badge;
  final String title;
  final String subtitle;
  final Color accent;
  final double mascotHeight;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AiemMascotSpotlightCard({
    super.key,
    required this.pose,
    required this.badge,
    required this.title,
    required this.subtitle,
    this.accent = AppColors.primary,
    this.mascotHeight = 84,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final content = Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? [
                  AppColors.darkCard,
                  Color.alphaBlend(
                    accent.withValues(alpha: 0.18),
                    AppColors.darkCard,
                  ),
                ]
              : [
                  AppColors.white,
                  AppColors.softOf(accent).withValues(alpha: 0.65),
                ],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusFeature),
        border: Border.all(
          color: isDark
              ? AppColors.darkLine
              : accent.withValues(alpha: 0.24),
          width: 1.2,
        ),
        boxShadow: isDark ? null : AppTheme.flatShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.caption.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textOf(accent),
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.heading(size: 15.5, weight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption.copyWith(
                    color: AppColors.adaptiveInk700,
                    height: 1.35,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(height: 8),
                  trailing!,
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          AiemMascotFloating(
            pose: pose,
            height: mascotHeight,
            glowColor: accent,
            floatDistance: 3.0,
          ),
        ],
      ),
    );

    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(AppTheme.radiusFeature),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppTheme.radiusFeature),
        child: content,
      ),
    );
  }
}

/// Avatar lingkaran mini maskot Bintang untuk bubble chat AI & badge kecil.
class AiemMascotAvatar extends StatelessWidget {
  final MascotPose pose;
  final double size;
  final Color background;

  const AiemMascotAvatar({
    super.key,
    this.pose = MascotPose.berpikir,
    this.size = 36,
    this.background = AppColors.primarySoft,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.22),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: AiemMascot(pose: pose, height: size * 0.78),
    );
  }
}

/// Animasi maskot melompat (Lottie) untuk status memuat.
/// Jika pengguna mematikan animasi di sistem, animasi berhenti di frame awal.
class AiemMascotLoading extends StatelessWidget {
  final double size;
  final String semanticLabel;

  const AiemMascotLoading({
    super.key,
    this.size = 140,
    this.semanticLabel = 'Memuat',
  });

  static const String asset = 'assets/mascot/loading.json';

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      label: semanticLabel,
      liveRegion: true,
      child: ExcludeSemantics(
        child: Lottie.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          repeat: !reduceMotion,
          animate: !reduceMotion,
          errorBuilder: (_, _, _) => SizedBox(
            width: size,
            height: size,
            child: const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
