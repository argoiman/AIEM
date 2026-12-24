import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/auth/project_switcher_view.dart';
import 'package:aiem/views/auth/welcome_view.dart';
import 'package:aiem/views/modules/admin_panel_page.dart';
import 'package:aiem/views/tabs/main_tab_shell.dart';
import 'package:aiem/views/widgets/mascot.dart';

class AIEMApp extends StatefulWidget {
  final AuthProjectController? controller;
  final AiGatewayClient? aiClient;
  final bool enableLocalSeed;

  const AIEMApp({
    super.key,
    this.controller,
    this.aiClient,
    this.enableLocalSeed = false,
  });

  @override
  State<AIEMApp> createState() => _AIEMAppState();
}

class _AIEMAppState extends State<AIEMApp> {
  late final AiemControllers _controllers;
  late final bool _ownsAuth;

  @override
  void initState() {
    super.initState();
    _ownsAuth = widget.controller == null;
    _controllers = AiemControllers.create(
      auth: widget.controller,
      aiClient: widget.aiClient,
      enableLocalSeed: widget.enableLocalSeed,
    );
    if (_ownsAuth) {
      _controllers.auth.restoreSession();
    }
  }

  @override
  void dispose() {
    _controllers.dispose(includeAuth: _ownsAuth);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = _controllers.auth;
    final prefs = _controllers.prefs;
    return AiemScope(
      controllers: _controllers,
      child: ListenableBuilder(
        listenable: prefs,
        builder: (context, _) {
          final platformDark =
              WidgetsBinding.instance.platformDispatcher.platformBrightness ==
                  Brightness.dark;
          AppColors.darkMode = prefs.themeMode == ThemeMode.dark ||
              (prefs.themeMode == ThemeMode.system && platformDark);

          return MaterialApp(
            title: '${AppConstants.appName} - ${AppConstants.appFullName}',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: prefs.themeMode,
            themeAnimationDuration: Duration.zero,
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(prefs.fontScale),
                  boldText: prefs.boldText,
                  disableAnimations: prefs.reduceMotion,
                ),
                child: AiemScope(
                  controllers: _controllers,
                  child: child ?? const SizedBox.shrink(),
                ),
              );
            },
            home: ListenableBuilder(
              listenable: auth,
              builder: (context, _) {
                if (!auth.isAuthenticated) {
                  if (auth.isRestoringSession) {
                    return const _SessionRestoreSplash();
                  }
                  return const WelcomeView();
                }
                final activeProject = auth.activeProject;
                if (activeProject == null) {
                  if (auth.isSuperAdmin) {
                    return const AdminPanelPage(isRootHome: true);
                  }
                  return const ProjectSwitcherView();
                }
                return MainTabShell(key: ValueKey(activeProject.id));
              },
            ),
          );
        },
      ),
    );
  }
}

/// Layar singkat saat sesi login dipulihkan dari penyimpanan aman.
class _SessionRestoreSplash extends StatelessWidget {
  const _SessionRestoreSplash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.adaptivePaper,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AiemMascotLoading(size: 180, semanticLabel: 'Memulihkan sesi'),
            const SizedBox(height: 8),
            Text('Menyiapkan workspace…', style: AppText.caption),
          ],
        ),
      ),
    );
  }
}
