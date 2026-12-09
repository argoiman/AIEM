import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'argo.iman@aiem.app');
  final _passwordController = TextEditingController(text: 'aiem2026');
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submitEmailLogin(AuthProjectController auth) {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    auth.loginWithEmail(
      email: _emailController.text,
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;

    return Scaffold(
      body: GridPaperBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              AiemLogo(size: 40),
                              Spacer(),
                              PixelTag(label: 'Beta', color: AppColors.success),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const _LoginHeroCard(),
                          const SizedBox(height: 24),
                          PixelButton(
                            label: 'Masuk dengan Google',
                            icon: Iconsax.google_copy,
                            trailingIcon: Iconsax.arrow_right_1_copy,
                            expand: true,
                            onPressed: auth.loginWithGoogle,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Expanded(child: DashedDivider()),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 12),
                                child: Text('atau masuk dengan email',
                                    style: AppText.caption),
                              ),
                              const Expanded(child: DashedDivider()),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _buildEmailForm(auth),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmailForm(AuthProjectController auth) {
    return PixelCard(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Iconsax.sms_tracking_copy, size: 18),
              ),
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isEmpty) return 'Email wajib diisi';
                if (!v.contains('@')) return 'Format email tidak valid';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Kata sandi',
                prefixIcon: const Icon(Iconsax.lock_copy, size: 18),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Tampilkan' : 'Sembunyikan',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Iconsax.eye_copy
                        : Iconsax.eye_slash_copy,
                    size: 18,
                  ),
                ),
              ),
              validator: (value) {
                if ((value ?? '').length < 6) {
                  return 'Kata sandi minimal 6 karakter';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            PixelButton(
              label: 'Masuk dengan Email',
              variant: PixelButtonVariant.dark,
              expand: true,
              onPressed: () => _submitEmailLogin(auth),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kartu sambutan biru bergaya dasbor di halaman masuk.
class _LoginHeroCard extends StatelessWidget {
  const _LoginHeroCard();

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.all(Radius.circular(24));
    return Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, Color(0xFF1D4ED8)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned(
              right: -40,
              top: -40,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                  color: Color(0x14FFFFFF),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              right: 24,
              bottom: -30,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0x1FFFFFFF), width: 14),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Untuk tim acara',
                      style: TextStyle(
                        fontFamily: AppFonts.body,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Satu ruang kerja untuk seluruh panitia',
                    style: AppText.heading(
                      size: 24,
                      height: 1.2,
                      color: AppColors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Kelola event, divisi, tugas, progres, dan rundown panitia '
                    'dalam satu aplikasi — dari rapat perdana sampai laporan akhir.',
                    style: AppText.body.copyWith(
                      color: const Color(0xD9FFFFFF),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
