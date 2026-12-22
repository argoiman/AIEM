import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/views/auth/login_view.dart';
import 'package:aiem/views/auth/register_view.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Halaman sambutan bergaya TARALOGI:
/// Hero violet organik + ilustrasi interaktif + gelombang pemisah + CTA jelas.
class WelcomeView extends StatelessWidget {
  const WelcomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 900;
          if (isWide) {
            return Row(
              children: [
                Expanded(child: _HeroSection(isWide: true)),
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 40,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: const _WelcomeContent(isWide: true),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          final mascot = _HeroSection.mascotLayout(
            context,
            constraints.maxWidth,
          );
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _HeroSection(
                  isWide: false,
                  tagsReserveRight: mascot.tagsReserveRight,
                ),
                // Signature wave divider TARALOGI, dengan maskot yang berdiri
                // di atasnya (tidak menambah tinggi halaman).
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [AppColors.classicBlue, AppColors.heroDeep],
                        ),
                      ),
                      child: const HeroWaveDivider(
                        fillColor: AppColors.paper,
                        height: 44,
                      ),
                    ),
                    Positioned(
                      // Geser ke kanan, memakan sebagian ruang transparan di
                      // sisi kanan gambar (~8,7% tinggi), tanpa memotong garis
                      // lambaian.
                      right: -mascot.height * 0.07,
                      bottom: -6,
                      child: AiemMascot(
                        pose: MascotPose.menyapa,
                        height: mascot.height,
                      ),
                    ),
                  ],
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 24, 32),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: const _WelcomeContent(isWide: false),
                      ),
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

class _HeroSection extends StatelessWidget {
  final bool isWide;

  /// Ruang kosong di kanan baris tag (untuk maskot di layar HP).
  final double tagsReserveRight;

  const _HeroSection({required this.isWide, this.tagsReserveRight = 0});

  static const _tags = [
    'Multi-Divisi',
    'Live Rundown',
    'Keuangan & RAB',
    'Asisten AI',
  ];

  static const _tagStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: 11.5,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
  static const double _tagPaddingX = 13;
  static const double _tagSpacing = 8;
  static const double _heroPaddingX = 20;

  /// Lebar maskot (sejauh ia menutupi baris tag) relatif terhadap tingginya.
  static const double _mascotCoverRatio = 0.82;

  /// Menentukan ukuran maskot di layar HP: sebesar mungkin selama baris tag
  /// tetap dua baris, sehingga tinggi hero (dan posisi tombol) tidak berubah.
  static ({double height, double tagsReserveRight}) mascotLayout(
    BuildContext context,
    double screenWidth,
  ) {
    const minHeight = 100.0;
    const maxHeight = 170.0;
    final scaler = MediaQuery.textScalerOf(context);
    final widths = <double>[];
    for (final tag in _tags) {
      final painter = TextPainter(
        text: TextSpan(text: tag, style: _tagStyle),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      widths.add(painter.width + _tagPaddingX * 2);
      painter.dispose();
    }
    double rowWidth(int from, int to) {
      var w = 0.0;
      for (var i = from; i < to; i++) {
        w += widths[i] + (i > from ? _tagSpacing : 0);
      }
      return w;
    }

    // Lebar terkecil yang masih memuat semua tag dalam dua baris.
    var twoRowWidth = double.infinity;
    for (var split = 1; split <= _tags.length; split++) {
      final w = [rowWidth(0, split), rowWidth(split, _tags.length)]
          .reduce((a, b) => a > b ? a : b);
      if (w < twoRowWidth) twoRowWidth = w;
    }

    final contentWidth = screenWidth - _heroPaddingX * 2;
    final room = contentWidth - twoRowWidth - 4;
    final height = (room / _mascotCoverRatio).clamp(minHeight, maxHeight);
    if (room < minHeight * _mascotCoverRatio) {
      // Layar sempit: tag tetap rata tengah dan maskot berukuran kecil
      // berdiri di sisi kanan baris kedua.
      return (height: minHeight, tagsReserveRight: 0);
    }
    return (height: height, tagsReserveRight: height * _mascotCoverRatio);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.heroGradient),
      child: Stack(
        children: [
          Positioned(
            right: -50,
            top: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          if (isWide)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: CardWaveAccent(height: 140),
            ),
          SafeArea(
            bottom: isWide,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                isWide ? 44 : 20,
                isWide ? 40 : 12,
                isWide ? 44 : 20,
                isWide ? 40 : 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: isWide
                    ? MainAxisAlignment.spaceBetween
                    : MainAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // Teks "AIEM" di sebelahnya sudah dibacakan.
                              const ExcludeSemantics(
                                child: AiemLogo(size: 24, showWordmark: false),
                              ),
                              const SizedBox(width: 7),
                              const Flexible(
                                child: Text(
                                  'AIEM',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppFonts.body,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.teal.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Iconsax.people_copy,
                              size: 13,
                              color: Colors.white,
                            ),
                            SizedBox(width: 5),
                            Text(
                              'Multi-User',
                              style: TextStyle(
                                fontFamily: AppFonts.body,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: isWide ? 32 : 14),
                  const AiemHeroArtwork(),
                  SizedBox(height: isWide ? 32 : 14),
                  Padding(
                    padding: EdgeInsets.only(right: tagsReserveRight),
                    child: Wrap(
                      alignment: isWide || tagsReserveRight > 0
                          ? WrapAlignment.start
                          : WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: _tags
                          .map(
                            (tag) => Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                tag,
                                style: _tagStyle,
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeContent extends StatelessWidget {
  final bool isWide;

  const _WelcomeContent({required this.isWide});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isWide) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Iconsax.magic_star_copy,
                    size: 14,
                    color: AppColors.primaryDeep,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'All In Event Management',
                    style: AppText.caption.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDeep,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerLeft,
            child: AiemMascot(pose: MascotPose.menyapa, height: 150),
          ),
          const SizedBox(height: 10),
        ],
        Text(
          'Kelola Setiap Event dengan Rapi, Cepat & Kolaboratif',
          style: AppText.heading(
            size: isWide ? 34 : 25,
            weight: FontWeight.w800,
            height: 1.16,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Satukan divisi, progres tugas, live rundown, keuangan RAB, komunikasi panitia, '
          'dan asisten AI berbasis hak akses dalam satu aplikasi mobile.',
          style: AppText.body.copyWith(
            fontSize: 14,
            color: AppColors.ink700,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        PixelButton(
          label: 'Mulai Sekarang',
          trailingIcon: Iconsax.arrow_right_1_copy,
          expand: true,
          onPressed: () => pushAiemPage<void>(
            context,
            (_) => const RegisterView(),
          ),
        ),
        const SizedBox(height: 12),
        PixelButton(
          label: 'Sudah punya akun? Masuk',
          variant: PixelButtonVariant.secondary,
          expand: true,
          onPressed: () => pushAiemPage<void>(
            context,
            (_) => const LoginView(),
          ),
        ),
      ],
    );
  }
}
