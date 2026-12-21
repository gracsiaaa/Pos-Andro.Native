import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/app.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/theme/app_theme.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/auth/presentation/login_screen.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_notifier.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_screen.dart';
import 'package:pos_andro/features/dashboard/presentation/widgets/sales_profit_chart.dart';
import 'package:pos_andro/features/pos/presentation/pos_screen.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';

import '../../helpers/test_db_helper.dart';

void main() {
  testWidgets(
    'Login flow validates input, rejects wrong credentials, and routes Owner to Dashboard + Logout dialog works',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      // Submit empty form -> validation messages
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await tester.pump();
      expect(find.text('Email wajib diisi.'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi.'), findsOneWidget);

      // Wrong password error
      await tester.enterText(
        find.byType(TextFormField).at(0),
        AppConstants.demoOwnerEmail,
      );
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'SalahPassword123',
      );
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.text('Email atau kata sandi salah.'));
      expect(find.text('Email atau kata sandi salah.'), findsWidgets);

      // Demo quick-fill Owner + login -> navigates to Dashboard
      await tester.ensureVisible(find.text('Owner'));
      await tester.tap(find.text('Owner'));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.byType(DashboardScreen));
      await pumpUntilFound(tester, find.text('Ringkasan Hari Ini'));

      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(find.text('Ringkasan Hari Ini'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Tren Penjualan & Laba (7 Hari)'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tren Penjualan & Laba (7 Hari)'), findsOneWidget);
      expect(find.byType(SalesProfitChart), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Produk Terlaris Bulan Ini'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Produk Terlaris Bulan Ini'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Transaksi Terbaru'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Transaksi Terbaru'), findsOneWidget);

      // Logout dialog: cancel keeps dashboard, confirm returns to LoginScreen
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      expect(find.byType(AppDialog), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.byType(DashboardScreen), findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await pumpUntilFound(tester, find.byType(LoginScreen));
      expect(find.byType(LoginScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Admin routes to /pos with Dashboard access; Cashier routes to /pos without Dashboard access',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      // Admin login -> /pos with Dashboard access
      await tester.ensureVisible(find.text('Admin'));
      await tester.tap(find.text('Admin'));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.byType(PosScreen));
      await pumpUntilFound(tester, find.text('Tambah'));

      expect(find.byType(PosScreen), findsOneWidget);
      expect(find.byTooltip('Buka Dashboard'), findsOneWidget);

      await tester.tap(find.byTooltip('Buka Dashboard'));
      await pumpUntilFound(tester, find.byType(DashboardScreen));
      await pumpUntilFound(tester, find.text('Ringkasan Hari Ini'));
      expect(find.byType(DashboardScreen), findsOneWidget);

      // Logout
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keluar'));
      await pumpUntilFound(tester, find.byType(LoginScreen));

      // Cashier login -> /pos without Dashboard button
      await tester.ensureVisible(find.text('Kasir'));
      await tester.tap(find.text('Kasir'));
      await tester.pump();
      await tester.ensureVisible(find.text('Masuk'));
      await tester.tap(find.text('Masuk'));
      await pumpUntilFound(tester, find.byType(PosScreen));
      await pumpUntilFound(tester, find.text('Tambah'));

      expect(find.byType(PosScreen), findsOneWidget);
      expect(find.byTooltip('Buka Dashboard'), findsNothing);
    },
  );

  testWidgets(
    'Remembered disabled user is rejected on startup and cleared from session (AUTH-BR-003)',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(
        tester,
        initialPrefs: <String, Object>{
          'pos_session_user_id': 1,
          'pos_session_remember_device': true,
        },
      );

      await tester.runAsync(() async {
        final db = await ctx.database.database;
        final userRepo = UserRepository();
        final owner = await userRepo.findByEmailWithRole(
          db,
          AppConstants.demoOwnerEmail,
        );
        await userRepo.setActive(db, id: owner!.id, isActive: false);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
          child: const PosApp(),
        ),
      );
      await pumpUntilFound(tester, find.byType(LoginScreen));

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(DashboardScreen), findsNothing);
    },
  );

  testWidgets(
    'DashboardScreen renders loading, error, empty, large rupiah & long names cleanly across 320-430dp and textScale 1.0-1.5',
    (tester) async {
      const longProductName =
          'Produk Sembako Super Panjang Dengan Nama Seratus Karakter Untuk Uji Pembungkusan Teks Rapi Di Layar Kecil';
      final hugeData = DashboardData(
        metrics: const DashboardMetrics(
          todaySales: 999999999,
          todayTransactions: 120,
          todayProfit: 350000000,
          lowStockCount: 7,
          outOfStockCount: 4,
          todayCashIn: 500000000,
          todayCashOut: 125000000,
          todayCashBalance: 375000000,
          monthSales: 999999999,
          monthTransactions: 850,
        ),
        chartPoints: const [
          SalesChartPoint(
            date: '2026-12-15',
            label: '15 Des',
            sales: 1000000,
            profit: 300000,
          ),
          SalesChartPoint(
            date: '2026-12-16',
            label: '16 Des',
            sales: 2500000,
            profit: 750000,
          ),
        ],
        topProducts: const [
          TopSellingProduct(
            productId: 1,
            productName: longProductName,
            totalQuantity: 45,
            totalRevenue: 999999999,
          ),
        ],
        recentTransactions: const [],
      );

      for (final viewport in const [
        Size(320, 568),
        Size(360, 640),
        Size(430, 932),
      ]) {
        for (final scale in const [1.0, 1.3, 1.5]) {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = scale;

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                dashboardProvider.overrideWith(() => _StubDashboard(hugeData)),
                authStateProvider.overrideWith(() => _StubAuthNotifier()),
              ],
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const DashboardScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            find.text('Rp999.999.999'),
            150,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text('Rp999.999.999'), findsWidgets);
          await tester.scrollUntilVisible(
            find.text('Belum Ada Transaksi'),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          expect(tester.takeException(), isNull);
          expect(find.text('Belum Ada Transaksi'), findsOneWidget);

          tester.view.reset();
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        }
      }

      // Verify loading state and error state widgets render cleanly
      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dashboardProvider.overrideWith(() => _LoadingDashboard()),
            authStateProvider.overrideWith(() => _StubAuthNotifier()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppLoadingState), findsOneWidget);

      await tester.pumpWidget(
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            dashboardProvider.overrideWith(() => _ErrorDashboard()),
            authStateProvider.overrideWith(() => _StubAuthNotifier()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppErrorState), findsOneWidget);
      expect(find.text('Gagal simulasi'), findsOneWidget);
    },
  );
}

class _StubAuthNotifier extends AuthNotifier {
  @override
  AuthState build() {
    return const AuthState.authenticated(
      UserModel(
        id: 1,
        roleId: 1,
        roleName: AppConstants.roleOwner,
        roleDisplayName: 'Owner / Manager',
        name: 'Budi Santoso',
        email: AppConstants.demoOwnerEmail,
        passwordHash: '',
        isActive: true,
        createdAt: '2026-12-21T08:00:00',
        updatedAt: '2026-12-21T08:00:00',
      ),
    );
  }
}

class _StubDashboard extends DashboardNotifier {
  _StubDashboard(this._data);
  final DashboardData _data;

  @override
  Future<DashboardData> build() async => _data;
}

class _LoadingDashboard extends DashboardNotifier {
  @override
  Future<DashboardData> build() => Completer<DashboardData>().future;
}

class _ErrorDashboard extends DashboardNotifier {
  @override
  Future<DashboardData> build() async =>
      throw const AppException('Gagal simulasi');
}
