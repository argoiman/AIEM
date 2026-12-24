import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/auth/register_view.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Halaman Masuk modern bergaya Play Store dengan header Royal Blue melengkung,
/// maskot SatarVen, dan kartu form autentikasi bersih terhubung ke backend MySQL.
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String? _authError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailLogin(AuthProjectController auth) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _authError = null);
    try {
      await auth.loginWithEmail(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: ListenableBuilder(
        listenable: auth,
        builder: (context, _) {
          final busy = auth.isAuthenticating;
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Gradient Royal Blue dengan Wave & SatarVen
                Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.heroGradient,
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: CardWaveAccent(height: 110),
                      ),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (canPop)
                                    _GlassBackButton(
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                    )
                                  else
                                    const AiemLogo(size: 26),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color:
                                            Colors.white.withValues(alpha: 0.22),
                                      ),
                                    ),
                                    child: Text(
                                      'AIEM · Masuk',
                                      style: AppText.caption.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Selamat datang\nkembali!',
                                          style: AppText.heading(
                                            size: 26,
                                            color: AppColors.white,
                                            weight: FontWeight.w800,
                                            height: 1.18,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Masuk untuk lanjutkan koordinasi proyek, rundown, dan SatarVen AI.',
                                          style: AppText.body.copyWith(
                                            fontSize: 13.5,
                                            color: Colors.white
                                                .withValues(alpha: 0.86),
                                            height: 1.4,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const AiemMascotFloating(
                                    pose: MascotPose.menyapa,
                                    height: 92,
                                    glowColor: Colors.white,
                                    floatDistance: 2.5,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 0,
                        right: 0,
                        bottom: -1,
                        child: HeroWaveDivider(
                          fillColor: AppColors.paper,
                          height: 30,
                        ),
                      ),
                    ],
                  ),
                ),

                // Form Card Modern
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(22),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: AppColors.line),
                              boxShadow: AppTheme.softShadow(),
                            ),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_authError != null) ...[
                                    MascotErrorBanner(message: _authError!),
                                    const SizedBox(height: 16),
                                  ],
                                  _AuthLabel('Email Panitia'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    enabled: !busy,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'nama@aiem.app',
                                      prefixIcon: Icon(
                                        Iconsax.sms_tracking_copy,
                                        size: 18,
                                      ),
                                    ),
                                    validator: (value) {
                                      final v = value?.trim() ?? '';
                                      if (v.isEmpty) return 'Email wajib diisi.';
                                      if (!v.contains('@')) {
                                        return 'Format email tidak valid.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  _AuthLabel('Kata Sandi'),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _passwordController,
                                    enabled: !busy,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) =>
                                        _submitEmailLogin(auth),
                                    decoration: InputDecoration(
                                      hintText: 'Masukkan kata sandi',
                                      prefixIcon: const Icon(
                                        Iconsax.lock_copy,
                                        size: 18,
                                      ),
                                      suffixIcon: IconButton(
                                        tooltip: _obscurePassword
                                            ? 'Tampilkan kata sandi'
                                            : 'Sembunyikan kata sandi',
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
                                    validator: (value) {
                                      if ((value ?? '').length < 6) {
                                        return 'Kata sandi minimal 6 karakter.';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 22),
                                  Container(
                                    height: 52,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: busy
                                            ? [
                                                AppColors.muted,
                                                AppColors.muted,
                                              ]
                                            : [
                                                AppColors.royalBlue,
                                                AppColors.primary,
                                                AppColors.classicBlue,
                                              ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: busy
                                          ? null
                                          : AppTheme.softShadow(
                                              AppColors.primary,
                                            ),
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                      child: InkWell(
                                        onTap: busy
                                            ? null
                                            : () => _submitEmailLogin(auth),
                                        borderRadius: BorderRadius.circular(16),
                                        child: Center(
                                          child: busy
                                              ? const SizedBox(
                                                  width: 22,
                                                  height: 22,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2.4,
                                                    color: AppColors.white,
                                                  ),
                                                )
                                              : const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Text(
                                                      'Masuk ke Workspace',
                                                      style: TextStyle(
                                                        fontFamily:
                                                            AppFonts.body,
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppColors.white,
                                                      ),
                                                    ),
                                                    SizedBox(width: 8),
                                                    Icon(
                                                      Iconsax.login_1_copy,
                                                      size: 18,
                                                      color: AppColors.white,
                                                    ),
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
                          const SizedBox(height: 22),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun AIEM? ',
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
                                              child: const RegisterView(),
                                            ),
                                          ),
                                        ),
                                child: Text(
                                  'Daftar sekarang',
                                  style: AppText.title.copyWith(
                                    fontSize: 14,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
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

class _AuthLabel extends StatelessWidget {
  final String text;
  const _AuthLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.caption.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.ink700,
      ),
    );
  }
}

class _GlassBackButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _GlassBackButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: const Icon(
            Iconsax.arrow_left_2_copy,
            color: AppColors.white,
            size: 20,
          ),
        ),
      ),
    );
  }
}
