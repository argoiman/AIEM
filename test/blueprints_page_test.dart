import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/modules/blueprints_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

class _StubAiClient implements AiGatewayClient {
  const _StubAiClient();
  @override
  Future<AiGatewayResponse> send(AiGatewayRequest request) async =>
      const AiGatewayResponse(text: 'ok');
}

void main() {
  testWidgets(
    'Simulasi blueprint dapat divalidasi lalu dikonfirmasi ke Brankas',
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
      auth.loginAs(AuthProjectController.demoAccounts[0].profile);
      auth.selectProject(AuthProjectController.mainProjectId);
      await tester.pumpAndSettle();

      final context = tester.element(find.text('Beranda'));
      final controllers = AiemScope.of(context);
      pushAiemPage<void>(context, (_) => const BlueprintPage());
      await tester.pumpAndSettle();

      expect(find.text('Panjang (m)'), findsOneWidget);
      expect(find.text('Lebar (m)'), findsOneWidget);
      await tester.tap(find.text('Persegi panjang'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Persegi').last);
      await tester.pumpAndSettle();
      expect(find.text('Panjang (m)'), findsOneWidget);
      expect(find.text('Lebar (m)'), findsNothing);

      final previewButton = find.text('Buat Pratinjau Demo');
      await tester.scrollUntilVisible(
        previewButton,
        400,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(previewButton);
      await tester.pumpAndSettle();
      expect(find.text('Blueprint valid untuk demo'), findsOneWidget);

      final titleField = find.byKey(const ValueKey('blueprint-title'));
      await tester.scrollUntilVisible(
        titleField,
        400,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.enterText(titleField, 'Blueprint Demo Uji.svg');

      await tester.scrollUntilVisible(
        find.text('Internal Divisi'),
        300,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.tap(find.text('Internal Divisi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Semua Panitia').last);
      await tester.pumpAndSettle();

      final confirmButton = find.text('Konfirmasi');
      await tester.scrollUntilVisible(
        confirmButton,
        400,
        scrollable: find
            .byWidgetPredicate(
              (widget) =>
                  widget is Scrollable &&
                  widget.axisDirection == AxisDirection.down,
            )
            .first,
      );
      await tester.ensureVisible(confirmButton);
      await tester.pumpAndSettle();
      await tester.tap(confirmButton);
      await tester.pumpAndSettle();

      final saved = controllers.comms
          .visibleDocuments(AuthProjectController.mainProjectId)
          .where((document) => document.title == 'Blueprint Demo Uji.svg')
          .toList();
      expect(saved, hasLength(1));
      expect(saved.single.category, DocumentCategory.blueprint);
      expect(saved.single.fileType, 'SVG');
      expect(saved.single.access, DocumentAccess.allCommittee);
    },
  );
}
