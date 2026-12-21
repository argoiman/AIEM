import 'package:flutter/widgets.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/controllers/comms_docs_controller.dart';
import 'package:aiem/controllers/finance_excel_controller.dart';
import 'package:aiem/controllers/pubdok_controller.dart';
import 'package:aiem/controllers/rundown_timer_controller.dart';
import 'package:aiem/services/api_client.dart';

/// Kumpulan seluruh Controller (lapisan C pada MVC).
class AiemControllers {
  final AuthProjectController auth;
  final FinanceController finance;
  final PubdokController pubdok;
  final RundownTimerController rundown;
  final CommsDocsController comms;
  final AiGatewayController ai;

  AiemControllers._({
    required this.auth,
    required this.finance,
    required this.pubdok,
    required this.rundown,
    required this.comms,
    required this.ai,
  });

  factory AiemControllers.create({
    AuthProjectController? auth,
    AiGatewayClient? aiClient,
    ApiClient? apiClient,
  }) {
    final a = auth ??
        AuthProjectController(
        apiClient: apiClient ?? ApiClient(),
        );
    final finance = FinanceController(a);
    final pubdok = PubdokController(a);
    final rundown = RundownTimerController(a);
    final comms = CommsDocsController(a);
    final ai = AiGatewayController(
      auth: a,
      finance: finance,
      rundown: rundown,
      comms: comms,
      pubdok: pubdok,
      primary: aiClient,
    );
    return AiemControllers._(
      auth: a,
      finance: finance,
      pubdok: pubdok,
      rundown: rundown,
      comms: comms,
      ai: ai,
    );
  }

  /// Semua controller digabung agar View membangun ulang saat ada perubahan.
  Listenable get any => Listenable.merge([auth, finance, pubdok, rundown, comms, ai]);

  void dispose({bool includeAuth = true}) {
    finance.dispose();
    pubdok.dispose();
    rundown.dispose();
    comms.dispose();
    ai.dispose();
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
