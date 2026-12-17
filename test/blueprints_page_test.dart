import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aiem/app.dart';
import 'package:aiem/controllers/ai_gateway_controller.dart';
import 'package:aiem/controllers/aiem_controllers.dart';
import 'package:aiem/controllers/auth_project_controller.dart';
import 'package:aiem/models/comms_docs_model.dart';
import 'package:aiem/views/modules/blueprints_page.dart';
import 'package:aiem/views/widgets/pixel_ui.dart';

void main() {
  testWidgets(
    'SVG demo dapat ditambahkan dan hasil Generate masuk ke Brankas',
    (tester) async {
      tester.view.physicalSize = const Size(1080, 2220);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final auth = AuthProjectController();
      await tester.pumpWidget(
        AIEMApp(
          controller: auth,
          aiClient: const LocalRuleBasedAiClient(latency: Duration.zero),
        ),
      );
      auth.loginAs(AuthProjectController.demoAccounts[0].profile);
      auth.selectProject(AuthProjectController.mainProjectId);
      await tester.pumpAndSettle();

      final context = tester.element(find.text('Beranda'));
      final controllers = AiemScope.of(context);
      pushAiemPage<void>(context, (_) => const BlueprintPage());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Unggah SVG'));
      await tester.pumpAndSettle();
      expect(find.text('Denah Acara 1.svg'), findsOneWidget);
      expect(find.text('SVG'), findsOneWidget);

      await tester.tap(find.text('Generate Blueprint'));
      await tester.pumpAndSettle();

      final saved = controllers.comms
          .visibleDocuments(AuthProjectController.mainProjectId)
          .where(
            (document) =>
                document.title ==
                'Blueprint ${controllers.auth.activeProject!.name}.svg',
          )
          .toList();
      expect(saved, hasLength(1));
      expect(saved.single.category, DocumentCategory.blueprint);
      expect(saved.single.fileType, 'SVG');
    },
  );
}
