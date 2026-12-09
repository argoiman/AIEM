import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:pixelarticons/pixel.dart';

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
                              PixelTag(
                                label: 'Beta',
                                color: AppColors.success,
                                filled: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: PixelBanner(text: 'Satu Ruang Kerja'),
                          ),
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: PixelBanner(
                              text: 'Untuk Tim Acara',
                              color: AppColors.danger,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Kelola event, divisi, tugas, progres, dan rundown panitia '
                            'dalam satu aplikasi — dari rapat perdana sampai laporan akhir.',
                            style: AppText.body.copyWith(
                              color: AppColors.muted,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 24),
                          PixelButton(
                            label: 'Masuk dengan Google',
                            icon: Pixel.google,
                            trailingIcon: Pixel.arrowright,
                            expand: true,
                            onPressed: auth.loginWithGoogle,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              const Expanded(child: DashedDivider()),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                child: MonoKicker('atau email'),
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
                labelText: 'EMAIL',
                prefixIcon: Icon(Pixel.atsign, size: 18),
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
                labelText: 'KATA SANDI',
                prefixIcon: const Icon(Pixel.lock, size: 18),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Tampilkan' : 'Sembunyikan',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Pixel.eye
                        : Pixel.eyeoff,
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
