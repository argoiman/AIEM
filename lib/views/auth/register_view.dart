import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/auth/login_view.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Halaman pendaftaran akun baru bergaya TARALOGI (terhubung ke `POST /auth/register`).
class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit(AuthProjectController auth) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _error = null);
    try {
      await auth.registerWithEmail(
        fullName: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        children: [
          const Positioned(
            top: -70,
            left: -70,
            child: SoftBlob(size: 240, tone: SoftBlobTone.teal),
          ),
          const Positioned(
            bottom: -60,
            right: -70,
            child: SoftBlob(size: 230, tone: SoftBlobTone.primary),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ListenableBuilder(
                    listenable: auth,
                    builder: (context, _) {
                      final busy = auth.isAuthenticating;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const PixelBackButton(
                                tooltip: 'Kembali',
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.tealSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Buat Akun Baru',
                                  style: AppText.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.successDeep,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Text(
                            'Mulai ruang kerjamu',
                            style: AppText.heading(
                              size: 27,
                              weight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Daftar sekali untuk membuat proyek event atau bergabung lewat kode undangan divisi.',
                            style: AppText.body.copyWith(
                              color: AppColors.ink700,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusFeature,
                              ),
                              border: Border.all(color: AppColors.line),
                              boxShadow: AppTheme.flatShadow,
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_error != null) ...[
                                    Container(
                                      padding: const EdgeInsets.all(13),
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerSoft,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: AppColors.danger
                                              .withValues(alpha: 0.3),
                                        ),
                                      ),
                                      child: Text(
                                        _error!,
                                        style: AppText.caption.copyWith(
                                          color: AppColors.dangerDeep,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                  ],
                                  _label('Nama Lengkap'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _nameController,
                                    enabled: !busy,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'Nadia Putri',
                                      prefixIcon: Icon(
                                        Iconsax.user_copy,
                                        size: 18,
                                      ),
                                    ),
                                    validator: (v) {
                                      if ((v ?? '').trim().length < 2) {
                                        return 'Nama lengkap minimal 2 karakter.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  _label('Email'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    enabled: !busy,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'nadia.putri@unj.ac.id',
                                      prefixIcon: Icon(
                                        Iconsax.sms_tracking_copy,
                                        size: 18,
                                      ),
                                    ),
                                    validator: (v) {
                                      final t = (v ?? '').trim();
                                      if (t.isEmpty) return 'Email wajib diisi.';
                                      if (!t.contains('@')) {
                                        return 'Format email tidak valid.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  _label('Kata Sandi'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _passwordController,
                                    enabled: !busy,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.next,
                                    decoration: InputDecoration(
                                      hintText: 'Minimal 8 karakter',
                                      prefixIcon: const Icon(
                                        Iconsax.lock_copy,
                                        size: 18,
                                      ),
                                      suffixIcon: IconButton(
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Iconsax.eye_copy
                                              : Iconsax.eye_slash_copy,
                                          size: 18,
                                        ),
                                      ),
                                    ),
                                    validator: (v) {
                                      if ((v ?? '').length < 8) {
                                        return 'Kata sandi minimal 8 karakter.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  _label('Konfirmasi Kata Sandi'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _confirmController,
                                    enabled: !busy,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(auth),
                                    decoration: const InputDecoration(
                                      hintText: 'Ulangi kata sandi',
                                      prefixIcon: Icon(
                                        Iconsax.shield_tick_copy,
                                        size: 18,
                                      ),
                                    ),
                                    validator: (v) {
                                      if (v != _passwordController.text) {
                                        return 'Konfirmasi kata sandi tidak cocok.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  PixelButton(
                                    label: busy
                                        ? 'Mendaftarkan akun...'
                                        : 'Buat Akun',
                                    expand: true,
                                    onPressed: busy ? null : () => _submit(auth),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Sudah punya akun? ',
                                style: AppText.body.copyWith(fontSize: 14),
                              ),
                              GestureDetector(
                                onTap: busy
                                    ? null
                                    : () => Navigator.of(context)
                                        .pushReplacement(
                                          MaterialPageRoute(
                                            builder: (_) => AiemScope(
                                              controllers:
                                                  AiemScope.of(context),
                                              child: const LoginView(),
                                            ),
                                          ),
                                        ),
                                child: Text(
                                  'Masuk di sini',
                                  style: AppText.title.copyWith(
                                    fontSize: 14,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: AppText.caption.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.ink700,
        ),
      );
}
