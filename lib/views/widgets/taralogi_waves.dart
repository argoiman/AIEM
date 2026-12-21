import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Gelombang pemisah hero khas TARALOGI (`HeroWaveDivider`).
class HeroWaveDivider extends StatelessWidget {
  final Color fillColor;
  final double height;

  const HeroWaveDivider({
    super.key,
    this.fillColor = AppColors.paper,
    this.height = 42,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _HeroWavePainter(fillColor: fillColor),
      ),
    );
  }
}

class _HeroWavePainter extends CustomPainter {
  final Color fillColor;

  const _HeroWavePainter({required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h * (24 / 52))
      ..cubicTo(
        w * (74 / 430),
        h * (52 / 52),
        w * (146 / 430),
        0,
        w * (232 / 430),
        h * (22 / 52),
      )
      ..cubicTo(
        w * (318 / 430),
        h * (44 / 52),
        w * (374 / 430),
        h * (36 / 52),
        w,
        h * (14 / 52),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(covariant _HeroWavePainter oldDelegate) =>
      oldDelegate.fillColor != fillColor;
}

/// Aksen gelombang organik di dalam kartu hero (TARALOGI `CardWaveAccent`).
class CardWaveAccent extends StatelessWidget {
  final Color color;
  final double height;

  const CardWaveAccent({
    super.key,
    this.color = const Color(0x24FFFFFF),
    this.height = 110,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: CustomPaint(
          painter: _CardWavePainter(color: color),
        ),
      ),
    );
  }
}

class _CardWavePainter extends CustomPainter {
  final Color color;

  const _CardWavePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Path()
      ..moveTo(0, h * (78 / 120))
      ..cubicTo(
        w * (68 / 400),
        h * (38 / 120),
        w * (142 / 400),
        h * (104 / 120),
        w * (228 / 400),
        h * (66 / 120),
      )
      ..cubicTo(
        w * (306 / 400),
        h * (32 / 120),
        w * (356 / 400),
        h * (42 / 120),
        w,
        h * (20 / 120),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    final p2 = Path()
      ..moveTo(0, h * (96 / 120))
      ..cubicTo(
        w * (84 / 400),
        h * (68 / 120),
        w * (174 / 400),
        h * (114 / 120),
        w * (272 / 400),
        h * (82 / 120),
      )
      ..cubicTo(
        w * (334 / 400),
        h * (62 / 120),
        w * (374 / 400),
        h * (66 / 120),
        w,
        h * (54 / 120),
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(p1, Paint()..color = color);
    canvas.drawPath(
      p2,
      Paint()..color = color.withValues(alpha: color.a * 0.65),
    );
  }

  @override
  bool shouldRepaint(covariant _CardWavePainter oldDelegate) =>
      oldDelegate.color != color;
}

enum SoftBlobTone { primary, teal, amber }

/// Bentuk blob organik lembut di latar halaman auth (TARALOGI `SoftBlob`).
class SoftBlob extends StatelessWidget {
  final double size;
  final SoftBlobTone tone;

  const SoftBlob({
    super.key,
    this.size = 240,
    this.tone = SoftBlobTone.primary,
  });

  Color get _fill {
    switch (tone) {
      case SoftBlobTone.teal:
        return AppColors.teal.withValues(alpha: 0.14);
      case SoftBlobTone.amber:
        return AppColors.warning.withValues(alpha: 0.16);
      case SoftBlobTone.primary:
        return AppColors.primary.withValues(alpha: 0.12);
    }
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _SoftBlobPainter(fillColor: _fill),
        ),
      ),
    );
  }
}

class _SoftBlobPainter extends CustomPainter {
  final Color fillColor;

  const _SoftBlobPainter({required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(size.width / 2, size.height / 2);
    final path = Path()
      ..moveTo(c.dx + r * 0.48, c.dy - r * 0.66)
      ..cubicTo(
        c.dx + r * 0.78,
        c.dy - r * 0.42,
        c.dx + r * 0.84,
        c.dy + r * 0.16,
        c.dx + r * 0.56,
        c.dy + r * 0.54,
      )
      ..cubicTo(
        c.dx + r * 0.28,
        c.dy + r * 0.84,
        c.dx - r * 0.36,
        c.dy + r * 0.80,
        c.dx - r * 0.62,
        c.dy + r * 0.46,
      )
      ..cubicTo(
        c.dx - r * 0.86,
        c.dy + r * 0.12,
        c.dx - r * 0.76,
        c.dy - r * 0.52,
        c.dx - r * 0.32,
        c.dy - r * 0.74,
      )
      ..cubicTo(
        c.dx + r * 0.04,
        c.dy - r * 0.88,
        c.dx + r * 0.28,
        c.dy - r * 0.78,
        c.dx + r * 0.48,
        c.dy - r * 0.66,
      )
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);
  }

  @override
  bool shouldRepaint(covariant _SoftBlobPainter oldDelegate) =>
      oldDelegate.fillColor != fillColor;
}

/// Ilustrasi hero modern bergaya TARALOGI untuk halaman Welcome AIEM.
class AiemHeroArtwork extends StatelessWidget {
  const AiemHeroArtwork({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _HeroMiniCard(
                  icon: Iconsax.chart_2_copy,
                  accent: AppColors.teal,
                  title: 'Progres Divisi',
                  value: '84%',
                  subtitle: '5 divisi aktif',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeroMiniCard(
                  icon: Iconsax.timer_1_copy,
                  accent: AppColors.warning,
                  title: 'Live Rundown',
                  value: 'H-14',
                  subtitle: '6 sesi siap',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3A1E0F).withValues(alpha: 0.22),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Iconsax.magic_star_copy,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Asisten AI & Multi-Divisi',
                        style: AppText.title.copyWith(fontSize: 13.5),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Sinkron real-time dengan hak akses peran panitia',
                        style: AppText.caption.copyWith(fontSize: 11.5),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.tealSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Live',
                    style: AppText.caption.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppColors.successDeep,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniCard extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String value;
  final String subtitle;

  const _HeroMiniCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: Colors.white),
              ),
              const Spacer(),
              Text(
                value,
                style: AppText.pixel(size: 16, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: AppFonts.body,
              fontSize: 11,
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
