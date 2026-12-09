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
                          const SizedBox(height: 28),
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
                              Flexible(
                                flex: 3,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10),
                                  child: Text('atau masuk dengan email',
                                      textAlign: TextAlign.center,
                                      style: AppText.caption),
                                ),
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
              variant: PixelButtonVariant.secondary,
              expand: true,
              onPressed: () => _submitEmailLogin(auth),
            ),
          ],
        ),
      ),
    );
  }
}

/// Perkenalan produk di halaman masuk: tagline + tiga prinsip AIEM
/// (kontrol, kolaborasi, visibilitas). Tanpa gradien/ornamen dekoratif.
class _LoginHeroCard extends StatelessWidget {
  const _LoginHeroCard();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Satu ruang kerja untuk setiap tim acara',
          style: AppText.heading(size: 26, color: AppColors.navy, height: 1.2),
        ),
        const SizedBox(height: 10),
        Text(
          'Kelola divisi, tugas, progres, rundown, dan komunikasi panitia '
          'dalam satu aplikasi — dari rapat perdana sampai laporan akhir.',
          style: AppText.body.copyWith(color: AppColors.muted, height: 1.5),
        ),
        const SizedBox(height: 20),
        PixelCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: const [
              _Principle(
                icon: Iconsax.task_square_copy,
                color: AppColors.primary,
                title: 'Kontrol',
                text: 'Setiap operasi acara tertata dan mudah dipahami.',
              ),
              Divider(height: 1, indent: 62),
              _Principle(
                icon: Iconsax.people_copy,
                color: AppColors.success,
                title: 'Kolaborasi',
                text: 'Setiap divisi berkoordinasi dalam satu konteks proyek.',
              ),
              Divider(height: 1, indent: 62),
              _Principle(
                icon: Iconsax.chart_2_copy,
                color: AppColors.warning,
                title: 'Visibilitas',
                text: 'Progres, tanggung jawab, dan kondisi terlihat jelas.',
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Principle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  const _Principle({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      child: Row(
        children: [
          PixelIconBox(icon: icon, color: color, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppText.title.copyWith(fontSize: 14.5)),
                Text(text, style: AppText.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
