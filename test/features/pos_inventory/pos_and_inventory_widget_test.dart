import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/core/theme/app_theme.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/pos/presentation/cart_screen.dart';
import 'package:pos_andro/features/pos/presentation/checkout_notifier.dart';
import 'package:pos_andro/features/pos/presentation/checkout_screen.dart';
import 'package:pos_andro/features/pos/presentation/pos_providers.dart';
import 'package:pos_andro/features/products/data/product_model.dart';

import '../../helpers/test_db_helper.dart';

final _testItem = PosProductItem(
  id: 1,
  categoryId: 1,
  categoryName: 'Test Category',
  sku: 'TEST-001',
  barcode: '8990000000001',
  name: 'Produk Uji Coba Panjang Untuk Responsivitas',
  sellingPrice: 25000,
  stock: 10,
  minStock: 2,
);

void main() {
  testWidgets(
    'Cart +/-, cash & QRIS checkout render without overflow at 320dp',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);
      container.read(cartProvider.notifier).addProduct(_testItem);

      // Cart screen renders cleanly
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Keranjang Belanja'), findsOneWidget);
      expect(find.text('Rp25.000'), findsWidgets);

      // Increment / decrement
      await tester.tap(find.byTooltip('Tambah').first);
      await tester.pump();
      expect(container.read(cartProvider).totalItems, 2);

      await tester.tap(find.byTooltip('Kurangi').first);
      await tester.pump();
      expect(container.read(cartProvider).totalItems, 1);

      // Checkout screen renders cleanly
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CheckoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Pembayaran'), findsOneWidget);
      expect(find.text('Rp25.000'), findsWidgets);

      // Switch to QRIS
      await tester.tap(find.text('QRIS'));
      await tester.pump();
      expect(find.text('Rp0'), findsWidgets);
      expect(container.read(checkoutProvider).paidAmount, 25000);
      await tester.tap(find.text('Tunai'));
      await tester.pumpAndSettle();
      expect(container.read(checkoutProvider).paidAmount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CheckoutNotifier double-submit guard creates only one transaction (DEC-020, MOB-BR-006)',
    (tester) async {
      final ctx = await createWidgetTestDatabaseContext(tester);
      final container = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(ctx.database)],
      );
      addTearDown(container.dispose);

      await tester.runAsync(() async {
        await container
            .read(authStateProvider.notifier)
            .login(
              email: AppConstants.demoCashierEmail,
              password: DemoAccountSecrets.cashierPassword,
            );
        final catalog = await container.read(posCatalogProvider.future);
        final item = catalog.first;
        container.read(cartProvider.notifier).addProduct(item);
        container
            .read(checkoutProvider.notifier)
            .setPaidAmount(item.sellingPrice);

        final results = await Future.wait([
          container.read(checkoutProvider.notifier).submitCheckout(),
          container.read(checkoutProvider.notifier).submitCheckout(),
        ]);
        final successes = results.where((r) => r != null).toList();
        expect(successes.length, 1);
      });
    },
  );

  testWidgets(
    'Compact 320x568 viewport & large Rupiah / long product name render with zero RenderFlex overflow across Cart & Checkout',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(() {
        tester.view.reset();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });

      final container = ProviderContainer();
      addTearDown(container.dispose);

      const longItem = PosProductItem(
        id: 999,
        categoryId: 1,
        categoryName: 'Elektronik & Aksesori Panjang',
        sku: 'SKU-LONG-999',
        barcode: '8999999999999',
        name: 'Paket Bundling Produk Super Panjang Hingga Seratus Karakter Untuk Uji Responsivitas Layar Sempit',
        sellingPrice: 999999999,
        stock: 10,
        minStock: 2,
      );
      container.read(cartProvider.notifier).addProduct(longItem);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Rp999.999.999'), findsWidgets);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const CheckoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Rp999.999.999'), findsWidgets);
    },
  );
}
