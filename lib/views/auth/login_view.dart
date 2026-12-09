import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';
import 'package:aiem/views/widgets/module_style.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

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
                              AiemLogo(size: 30),
                              Spacer(),
                              PixelTag(
                                label: 'Beta',
                                color: AppColors.green,
                                filled: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 28),
                          MonoKicker(
                            '${AppConstants.appFullName} • dibaca "${AppConstants.appPronunciation}"',
                          ),
                          const SizedBox(height: 12),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: PixelBanner(text: 'Satu Ruang Kerja'),
                          ),
                          const SizedBox(height: 6),
                          const Align(
                            alignment: Alignment.centerLeft,
                            child: PixelBanner(
                              text: 'Untuk Tim Acara',
                              color: AppColors.red,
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
                            icon: Icons.g_mobiledata_rounded,
                            trailingIcon: Icons.arrow_forward,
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
                          const SizedBox(height: 26),
                          _buildDemoAccounts(auth),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const _StatusStrip(),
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
                prefixIcon: Icon(Icons.alternate_email, size: 18),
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
                prefixIcon: const Icon(Icons.lock_outline, size: 18),
                suffixIcon: IconButton(
                  tooltip: _obscurePassword ? 'Tampilkan' : 'Sembunyikan',
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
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

  Widget _buildDemoAccounts(AuthProjectController auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MonoKicker('Akun demo • mode simulasi lokal'),
        const SizedBox(height: 4),
        Text(
          'Coba hak akses tiap peran tanpa backend.',
          style: AppText.caption,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: AuthProjectController.demoAccounts.map((account) {
            final role = account.roleInMainProject;
            return PixelCard(
              onTap: () => auth.loginAs(account.profile),
              semanticLabel: 'Masuk sebagai ${role.label}',
              shadow: 2,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 8, height: 8, color: role.color),
                  const SizedBox(width: 6),
                  Text(
                    role.shortLabel,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

/// Strip status bawah ala "PLAY • CH 01" di situs GDGoC.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: const BoxDecoration(
        color: AppColors.paper,
        border: Border(top: AppTheme.inkBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.play_arrow_rounded, size: 18, color: AppColors.ink),
          const SizedBox(width: 4),
          Text('PLAY', style: AppText.pixel(size: 11)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            color: AppColors.blue,
            child: Text(
              'CH 01',
              style: AppText.pixel(size: 10, color: AppColors.white),
            ),
          ),
          const SizedBox(width: 8),
          Text('LOGIN', style: AppText.pixel(size: 11)),
          const Spacer(),
          ...List.generate(
            4,
            (i) => Container(
              width: 9,
              height: 9,
              margin: const EdgeInsets.only(left: 3),
              decoration: BoxDecoration(
                color: i == 0 ? AppColors.blue : AppColors.white,
                border: Border.all(color: AppColors.ink, width: 1),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
