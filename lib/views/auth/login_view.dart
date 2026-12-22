import 'package:flutter/material.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/auth/register_view.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';
import 'package:aiem/views/widgets/taralogi_waves.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// Halaman masuk bergaya TARALOGI dengan dukungan multi-user login ke backend.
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
  String? _loadingAccountEmail;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitEmailLogin(
    AuthProjectController auth, {
    String? emailOverride,
    String? passwordOverride,
  }) async {
    final isQuick = emailOverride != null;
    if (!isQuick && !(_formKey.currentState?.validate() ?? false)) return;

    final targetEmail = (emailOverride ?? _emailController.text).trim();
    final targetPassword = passwordOverride ?? _passwordController.text;

    setState(() {
      _authError = null;
      _loadingAccountEmail = targetEmail;
    });

    try {
      await auth.loginWithEmail(
        email: targetEmail,
        password: targetPassword,
      );
      if (!mounted) return;
      // Pop kembali ke root agar AIEMApp langsung menampilkan ProjectSwitcherView.
      Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authError = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _loadingAccountEmail = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AiemScope.of(context).auth;
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: Stack(
        children: [
          const Positioned(
            top: -70,
            right: -70,
            child: SoftBlob(size: 240, tone: SoftBlobTone.primary),
          ),
          const Positioned(
            bottom: -60,
            left: -70,
            child: SoftBlob(size: 220, tone: SoftBlobTone.teal),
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
                              if (canPop)
                                const PixelBackButton(
                                  tooltip: 'Kembali ke halaman sambutan',
                                )
                              else
                                const AiemLogo(size: 28),
                              const Spacer(),
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 13,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primarySoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'AIEM · Workspace',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppText.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.primaryDeep,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const AiemMascotSpotlightCard(
                            pose: MascotPose.menyapa,
                            badge: 'Bintang · Maskot AIEM',
                            title: 'Selamat datang kembali!',
                            subtitle:
                                'Masuk untuk melanjutkan koordinasi divisi, rundown, dan asisten AI proyekmu bersama Bintang.',
                            accent: AppColors.primary,
                            mascotHeight: 82,
                          ),
                          const SizedBox(height: 18),

                          // Kartu form login bersih bergaya TARALOGI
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
                                  if (_authError != null) ...[
                                    MascotErrorBanner(message: _authError!),
                                    const SizedBox(height: 16),
                                  ],
                                  Text(
                                    'Email Panitia',
                                    style: AppText.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    controller: _emailController,
                                    enabled: !busy,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      hintText: 'reynaldo@aiem.app',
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
                                  Text(
                                    'Kata Sandi',
                                    style: AppText.caption.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink700,
                                    ),
                                  ),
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
                                  const SizedBox(height: 20),
                                  PixelButton(
                                    label: busy &&
                                            _loadingAccountEmail ==
                                                _emailController.text.trim()
                                        ? 'Memproses...'
                                        : 'Masuk',
                                    expand: true,
                                    onPressed: busy
                                        ? null
                                        : () => _submitEmailLogin(auth),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Belum punya akun? ',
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
}
