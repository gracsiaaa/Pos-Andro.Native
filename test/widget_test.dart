import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/app.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/presentation/login_screen.dart';
import 'package:pos_andro/features/design_preview/presentation/design_system_preview_screen.dart';

import 'helpers/test_db_helper.dart';

void main() {
  testWidgets(
    'Default PosApp initializes local DB on splash and navigates to LoginScreen',
    (WidgetTester tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );

      // Splash screen renders first.
      expect(find.text('POS'), findsOneWidget);
      expect(find.text('Menyiapkan database lokal...'), findsOneWidget);

      await pumpUntilFound(tester, find.byType(LoginScreen));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(DesignSystemPreviewScreen), findsNothing);
      expect(find.text('Pratinjau Desain'), findsNothing);
      expect(find.text('Masuk'), findsOneWidget);
    },
  );

  testWidgets(
    'Default PosApp LoginScreen renders without overflow on compact 320x568 viewport',
    (WidgetTester tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      expect(tester.takeException(), isNull);
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Debug PosApp renders DesignSystemPreviewScreen when preview is enabled',
    (WidgetTester tester) async {
      await tester.pumpWidget(const PosApp(enableDesignPreview: true));
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.byType(DesignSystemPreviewScreen), findsOneWidget);
      expect(find.text('Pratinjau Desain'), findsOneWidget);
    },
  );
}
