import 'package:flutter/material.dart';
import 'package:aiem/config/app_constants.dart';
import 'package:aiem/config/app_theme.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/views/auth/login_view.dart';
import 'package:aiem/views/auth/project_switcher_view.dart';
import 'package:aiem/views/tabs/main_tab_shell.dart';

class AIEMApp extends StatefulWidget {
  final AuthProjectController? controller;

  const AIEMApp({
    super.key,
    this.controller,
  });

  @override
  State<AIEMApp> createState() => _AIEMAppState();
}

class _AIEMAppState extends State<AIEMApp> {
  late final AuthProjectController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? AuthProjectController();
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '${AppConstants.appName} - ${AppConstants.appFullName}',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          if (!_controller.isAuthenticated) {
            return LoginView(controller: _controller);
          }

          final activeProject = _controller.activeProject;
          if (activeProject == null) {
            return ProjectSwitcherView(controller: _controller);
          }

          return MainTabShell(
            controller: _controller,
            project: activeProject,
          );
        },
      ),
    );
  }
}