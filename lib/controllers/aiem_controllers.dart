import 'package:flutter/widgets.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/app_preferences_controller.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/controllers/comms_docs_controller.dart';
import 'package:aiem/controllers/finance_excel_controller.dart';
import 'package:aiem/controllers/pubdok_controller.dart';
import 'package:aiem/controllers/rundown_timer_controller.dart';
import 'package:aiem/services/api_client.dart';

/// Kumpulan seluruh Controller (lapisan C pada MVC).
/// Otomatis menyinkronkan data proyek aktif (Finance, Rundown, Chat, Dokumen, Pubdok)
/// dari backend FastAPI + MySQL setiap kali pengguna memilih proyek.
class AiemControllers {
  final AuthProjectController auth;
  final FinanceController finance;
  final PubdokController pubdok;
  final RundownTimerController rundown;
  final CommsDocsController comms;
  final AiGatewayController ai;
  final AppPreferencesController prefs;

  String? _lastSyncedProjectId;

  AiemControllers._({
    required this.auth,
    required this.finance,
    required this.pubdok,
    required this.rundown,
    required this.comms,
    required this.ai,
    required this.prefs,
  }) {
    auth.addListener(_onAuthChanged);
  }

  factory AiemControllers.create({
    AuthProjectController? auth,
    AiGatewayClient? aiClient,
    ApiClient? apiClient,
    bool enableLocalSeed = false,
  }) {
    final a = auth ??
        AuthProjectController(
          apiClient: apiClient ?? ApiClient(),
          enableLocalSeed: enableLocalSeed,
        );
    final finance = FinanceController(a, enableLocalSeed: enableLocalSeed);
    final pubdok = PubdokController(a, enableLocalSeed: enableLocalSeed);
    final rundown = RundownTimerController(a, enableLocalSeed: enableLocalSeed);
    final comms = CommsDocsController(a, enableLocalSeed: enableLocalSeed);
    final ai = AiGatewayController(
      auth: a,
      finance: finance,
      rundown: rundown,
      comms: comms,
      pubdok: pubdok,
      primary: aiClient,
    );
    final prefs = AppPreferencesController()..load();
    return AiemControllers._(
      auth: a,
      finance: finance,
      pubdok: pubdok,
      rundown: rundown,
      comms: comms,
      ai: ai,
      prefs: prefs,
    );
  }

  void _onAuthChanged() {
    final pid = auth.activeProject?.id;
    if (!auth.isBackendConnected || pid == null) {
      if (pid == null) _lastSyncedProjectId = null;
      return;
    }
    if (pid == _lastSyncedProjectId) return;
    _lastSyncedProjectId = pid;
    syncActiveProject();
  }

  /// Memuat ulang seluruh data modul proyek aktif dari backend MySQL secara paralel.
  Future<void> syncActiveProject() async {
    final pid = auth.activeProject?.id;
    if (pid == null || !auth.isBackendConnected) return;
    await Future.wait([
      finance.loadProject(pid),
      rundown.loadProject(pid),
      comms.loadProject(pid),
      pubdok.loadProject(pid),
      ai.loadHistory(pid),
    ]);
  }

  /// Semua controller digabung agar View membangun ulang saat ada perubahan.
  Listenable get any =>
      Listenable.merge([auth, finance, pubdok, rundown, comms, ai, prefs]);

  void dispose({bool includeAuth = true}) {
    auth.removeListener(_onAuthChanged);
    finance.dispose();
    pubdok.dispose();
    rundown.dispose();
    comms.dispose();
    ai.dispose();
    prefs.dispose();
    if (includeAuth) auth.dispose();
  }
}

/// Menyediakan [AiemControllers] ke seluruh pohon widget.
class AiemScope extends InheritedWidget {
  final AiemControllers controllers;

  const AiemScope({
    super.key,
    required this.controllers,
    required super.child,
  });

  static AiemControllers of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AiemScope>();
    assert(scope != null, 'AiemScope tidak ditemukan di atas widget ini.');
    return scope!.controllers;
  }

  @override
  bool updateShouldNotify(AiemScope oldWidget) =>
      controllers != oldWidget.controllers;
}
