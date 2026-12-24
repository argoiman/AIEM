import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/views/auth/login_view.dart';
import 'package:aiem/views/auth/register_view.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class _OnboardingSlide {
  final String badge;
  final String title;
  final String subtitle;
  final MascotPose pose;
  final Color accent;
  final List<(IconData, String)> highlights;

  const _OnboardingSlide({
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.pose,
    required this.accent,
    required this.highlights,
  });
}

/// Halaman pengenalan aplikasi AIEM (Onboarding Carousel 5 slide modern)
/// sebelum masuk ke halaman Login atau Registrasi.
class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key});

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      badge: 'Selamat Datang di AIEM',
      title: 'Kelola Setiap Event dengan Rapi, Cepat & Kolaboratif',
      subtitle:
          'Satu ruang kerja kepanitiaan modern untuk menyatukan seluruh divisi, tugas, rundown, keuangan, dan komunikasi acara.',
      pose: MascotPose.menyapa,
      accent: AppColors.royalBlue,
      highlights: [
        (Iconsax.hierarchy_square_2_copy, 'Multi-Proyek & Role'),
        (Iconsax.shield_tick_copy, 'Akses Terisolasi Aman'),
      ],
    ),
    _OnboardingSlide(
      badge: 'Manajemen Divisi & Tugas',
      title: 'Pantau Progres Tiap Divisi Secara Real-Time',
      subtitle:
          'Atur checklist tugas, Deliverable Kunci, hingga permintaan antar-divisi dengan persentase progres otomatis yang selalu sinkron.',
      pose: MascotPose.membawaMap,
      accent: AppColors.primary,
      highlights: [
        (Iconsax.task_square_copy, 'Checklist & Deliverable'),
        (Iconsax.chart_2_copy, 'Progres Akurat 100%'),
      ],
    ),
    _OnboardingSlide(
      badge: 'Live Rundown · WIB',
      title: 'Kendali Hari-H Presisi dengan Timer F1 Delta',
      subtitle:
          'Mulai dan selesaikan setiap sesi acara dalam Waktu Indonesia Barat (WIB), pantau selisih waktu, dan geser jadwal dalam satu ketukan.',
      pose: MascotPose.membawaJam,
      accent: AppColors.classicBlue,
      highlights: [
        (Iconsax.timer_1_copy, 'Jam Live & Delta WIB'),
        (Iconsax.flash_1_copy, 'Geser Jadwal Otomatis'),
      ],
    ),
    _OnboardingSlide(
      badge: 'Komunikasi, RAB & Brankas',
      title: 'Chat Real-Time, Keuangan & Dokumen Terpadu',
      subtitle:
          '5 ruang chat WebSocket sesuai peran, kontrol RAB & reimbursement transparan, hingga Brankas Dokumen dengan hak akses ketat.',
      pose: MascotPose.megafon,
      accent: AppColors.teal,
      highlights: [
        (Iconsax.messages_2_copy, 'Chat WebSocket Live'),
        (Iconsax.wallet_3_copy, 'RAB & Brankas Aman'),
      ],
    ),
    _OnboardingSlide(
      badge: 'Asisten AI · SatarVen',
      title: 'Ditemani SatarVen AI Khusus Kepanitiaanmu',
      subtitle:
          'Generate rencana tugas tiap divisi sesuai timeline acaramu secara otomatis dan tanya progres proyek kapan saja dengan bahasa santai.',
      pose: MascotPose.berpikir,
      accent: AppColors.primary,
      highlights: [
        (Iconsax.magic_star_copy, 'AI Generator Tugas'),
        (Iconsax.lock_1_copy, 'Khusus Ruang Lingkup AIEM'),
      ],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openLogin(BuildContext context) {
    final controllers = AiemScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiemScope(
          controllers: controllers,
          child: const LoginView(),
        ),
      ),
    );
  }

  void _openRegister(BuildContext context) {
    final controllers = AiemScope.of(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AiemScope(
          controllers: controllers,
          child: const RegisterView(),
        ),
      ),
    );
  }

  void _nextOrStart(BuildContext context) {
    if (_currentPage < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      _openRegister(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentPage == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        children: [
          const Positioned(
            top: -80,
            right: -70,
            child: SoftBlob(size: 250, tone: SoftBlobTone.primary),
          ),
          const Positioned(
            bottom: 90,
            left: -80,
            child: SoftBlob(size: 230, tone: SoftBlobTone.teal),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar: Logo AIEM + Tombol Lewati
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
                  child: Row(
                    children: [
                      const AiemLogo(size: 28),
                      const Spacer(),
                      TextButton(
                        onPressed: () => _openLogin(context),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          isLast ? 'Masuk' : 'Lewati',
                          style: AppText.title.copyWith(
                            fontSize: 13.5,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Carousel 5 Slide
                Expanded(
                  child: PageView.builder(
                    controller: _pageController,
                    itemCount: _slides.length,
                    onPageChanged: (i) => setState(() => _currentPage = i),
                    itemBuilder: (context, index) => _SlideCard(
                      slide: _slides[index],
                      slideNumber: index + 1,
                      totalSlides: _slides.length,
                    ),
                  ),
                ),

                // Indikator Dot + Tombol Aksi Bawah
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_slides.length, (i) {
                            final active = i == _currentPage;
                            return GestureDetector(
                              onTap: () => _pageController.animateToPage(
                                i,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOutCubic,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOutCubic,
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: active ? 28 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: active
                                      ? AppColors.primary
                                      : AppColors.primaryTint,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(height: 18),
                        _GradientPrimaryButton(
                          label: isLast ? 'Mulai Sekarang' : 'Lanjut',
                          icon: isLast
                              ? Iconsax.arrow_right_1_copy
                              : Iconsax.arrow_right_3_copy,
                          onPressed: () => _nextOrStart(context),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 46,
                          child: TextButton(
                            onPressed: () => _openLogin(context),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.ink700,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              'Sudah punya akun? Masuk',
                              style: AppText.title.copyWith(
                                fontSize: 14,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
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

class _SlideCard extends StatelessWidget {
  final _OnboardingSlide slide;
  final int slideNumber;
  final int totalSlides;

  const _SlideCard({
    required this.slide,
    required this.slideNumber,
    required this.totalSlides,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 10, 22, 12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ilustrasi Hero Gradient Royal Blue + SatarVen
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  height: 252,
                  decoration: BoxDecoration(
                    gradient: AppColors.heroGradient,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: AppTheme.softShadow(AppColors.primary),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: CardWaveAccent(height: 112),
                      ),
                      Positioned(
                        top: 16,
                        left: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            slide.badge,
                            style: AppText.caption.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 16,
                        right: 16,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '$slideNumber / $totalSlides',
                            style: AppText.caption.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ),
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 24),
                          child: AiemMascotFloating(
                            pose: slide.pose,
                            height: 146,
                            glowColor: Colors.white,
                            floatDistance: 3.0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                slide.title,
                textAlign: TextAlign.center,
                style: AppText.heading(
                  size: 23,
                  weight: FontWeight.w800,
                  height: 1.24,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                slide.subtitle,
                textAlign: TextAlign.center,
                style: AppText.body.copyWith(
                  fontSize: 14,
                  color: AppColors.ink700,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: slide.highlights
                    .map(
                      (h) => Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.line),
                          boxShadow: AppTheme.flatShadow,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(h.$1, size: 15, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              h.$2,
                              style: AppText.caption.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GradientPrimaryButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  const _GradientPrimaryButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.royalBlue, AppColors.primary, AppColors.classicBlue],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.softShadow(AppColors.primary),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontFamily: AppFonts.body,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.white,
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, size: 19, color: AppColors.white),
            ],
          ),
        ),
      ),
    );
  }
}
