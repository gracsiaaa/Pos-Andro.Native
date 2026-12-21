import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/app.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/features/auth/presentation/login_screen.dart';
import 'package:pos_andro/features/cash/presentation/cash_screen.dart';
import 'package:pos_andro/features/pos/presentation/pos_screen.dart';
import 'package:pos_andro/features/profile/presentation/profile_screen.dart';
import 'package:pos_andro/features/reports/presentation/reports_screen.dart';
import 'package:pos_andro/features/transactions/presentation/transactions_screen.dart';
import 'package:pos_andro/features/users/presentation/users_screen.dart';

import '../../helpers/test_db_helper.dart';

// sqflite FFI runs outside the fake frame clock. Wait for the actual query
// before leaving the screen and disposing its autoDispose provider.
Future<void> _waitForData(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 100 && !ready(); i++) {
    await pumpRealAsync(tester, steps: 1);
  }
  expect(ready(), isTrue, reason: 'Data layar belum berhasil dimuat');
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump();
}

void main() {
  testWidgets(
    'Admin can navigate Transactions, Cash, Reports, Users, and Profile (with Demo Reset)',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      // Login as Admin
      await tester.ensureVisible(find.text('Admin'));
      await tester.tap(find.text('Admin'));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.byType(PosScreen));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(PosScreen)),
      );
      final router = container.read(appRouterProvider);
      await _waitForData(
        tester,
        () =>
            container.read(posCatalogProvider).hasValue &&
            container.read(posCategoriesProvider).hasValue,
      );

      // 1. Transactions
      router.go(AppRoutes.transactions);
      await pumpUntilFound(tester, find.byType(TransactionsScreen));
      await _waitForData(
        tester,
        () => container.read(transactionsHistoryProvider).hasValue,
      );
      expect(find.text('Riwayat Transaksi'), findsOneWidget);

      // 2. Cash
      router.go(AppRoutes.cash);
      await pumpUntilFound(tester, find.byType(CashScreen));
      await _waitForData(
        tester,
        () => container.read(dailyCashProvider).hasValue,
      );
      expect(find.text('Manajemen Kas'), findsOneWidget);

      // 3. Reports
      router.go(AppRoutes.reports);
      await pumpUntilFound(tester, find.byType(ReportsScreen));
      await _waitForData(
        tester,
        () => container.read(salesReportProvider).hasValue,
      );
      expect(find.text('Laporan'), findsOneWidget);

      // 4. Users
      router.go(AppRoutes.users);
      await pumpUntilFound(tester, find.byType(UsersScreen));
      await _waitForData(
        tester,
        () => container.read(usersListProvider).hasValue,
      );
      expect(find.text('Manajemen User'), findsOneWidget);

      // 5. Profile & Demo Reset button visible for Admin
      router.go(AppRoutes.profile);
      await pumpUntilFound(tester, find.byType(ProfileScreen));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ProfileScreen), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Reset Data Demo'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Reset Data Demo'), findsOneWidget);
    },
  );

  testWidgets(
    'Cashier is blocked from Cash, Reports, and Users routes and cannot see Demo Reset',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      await tester.ensureVisible(find.text('Kasir'));
      await tester.tap(find.text('Kasir'));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.byType(PosScreen));

      final container = ProviderScope.containerOf(
        tester.element(find.byType(PosScreen)),
      );
      final router = container.read(appRouterProvider);
      await _waitForData(
        tester,
        () =>
            container.read(posCatalogProvider).hasValue &&
            container.read(posCategoriesProvider).hasValue,
      );

      // Cashier attempting /users or /cash or /reports is redirected back to /pos
      router.go(AppRoutes.users);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.pos);
      expect(find.byType(PosScreen), findsOneWidget);

      router.go(AppRoutes.cash);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.pos);
      expect(find.byType(PosScreen), findsOneWidget);

      router.go(AppRoutes.reports);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(router.routeInformationProvider.value.uri.path, AppRoutes.pos);
      expect(find.byType(PosScreen), findsOneWidget);

      // Cashier CAN access personal Transactions and Profile (without Demo Reset)
      router.go(AppRoutes.transactions);
      await pumpUntilFound(tester, find.byType(TransactionsScreen));
      await _waitForData(
        tester,
        () => container.read(transactionsHistoryProvider).hasValue,
      );
      expect(find.text('Transaksi Saya'), findsOneWidget);

      router.go(AppRoutes.profile);
      await pumpUntilFound(tester, find.byType(ProfileScreen));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Reset Data Demo'), findsNothing);
    },
  );
}
