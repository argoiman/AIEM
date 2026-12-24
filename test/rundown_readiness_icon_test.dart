import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/user_project_model.dart';

class _StubAiClient implements AiGatewayClient {
  const _StubAiClient();
  @override
  Future<AiGatewayResponse> send(AiGatewayRequest request) async =>
      const AiGatewayResponse(text: 'ok');
}

void main() {
  testWidgets(
    'Panah kesiapan hanya tampil untuk pengguna yang boleh mengubah status',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2220);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = AuthProjectController(enableLocalSeed: true);
      await tester.pumpWidget(
        AIEMApp(
          controller: auth,
          aiClient: const _StubAiClient(),
          enableLocalSeed: true,
        ),
      );
      auth.loginAs(AuthProjectController.demoAccounts[3].profile);
      auth.selectProject(AuthProjectController.mainProjectId);
      auth.setSimulatedPersona(
        role: ProjectRole.anggotaDivisi,
        divisionId: 'div-semnas-logpub',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rundown'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.keyboard_arrow_down), findsNothing);

      auth.setSimulatedPersona(
        role: ProjectRole.koordinatorDivisi,
        divisionId: 'div-semnas-acara',
      );
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.keyboard_arrow_down), findsWidgets);
    },
  );
}
