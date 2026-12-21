import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/categories/presentation/categories_screen.dart';
import 'package:pos_andro/features/categories/presentation/category_products_screen.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/presentation/inventory_providers.dart';

const category = CategoryModel(
  id: 17,
  name: 'Minuman',
  slug: 'minuman',
  productCount: 1,
  createdAt: '',
  updatedAt: '',
);

const tea = ProductModel(
  id: 3,
  categoryId: 17,
  sku: 'TEH-01',
  barcode: '89901',
  name: 'Teh Melati',
  purchasePrice: 2000,
  sellingPrice: 3500,
  stock: 0,
  minStock: 2,
  isActive: false,
  createdAt: '',
  updatedAt: '',
);

void main() {
  for (final size in [const Size(320, 568), const Size(360, 640)]) {
    testWidgets('Buka kategori, cari produk dan kembali di $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final pending = Completer<List<ProductModel>>();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            categoriesListProvider.overrideWith((ref) async => [category]),
            categoryProductsProvider(17).overrideWith((ref) => pending.future),
          ],
          child: const MaterialApp(home: CategoriesScreen()),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lihat produk ›'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Memuat produk...'), findsOneWidget);
      pending.complete([tea]);
      await tester.pumpAndSettle();
      expect(find.text('Nonaktif'), findsOneWidget);
      expect(find.text('Stok habis'), findsOneWidget);
      expect(find.text('Rp3.500'), findsOneWidget);
      for (final query in ['melati', 'teh-01', '89901']) {
        await tester.enterText(find.byType(TextField), query);
        await tester.pump();
        expect(find.text(tea.name), findsOneWidget);
      }
      await tester.enterText(find.byType(TextField), 'kopi');
      await tester.pump();
      expect(find.text(tea.name), findsNothing);
      expect(find.textContaining('tidak ditemukan'), findsOneWidget);
      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pump();
      expect(find.text(tea.name), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Kategori Produk'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Gagal memuat, lalu coba lagi pada kategori kosong', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          categoryProductsProvider(17).overrideWith((ref) async {
            if (++calls == 1) throw StateError('offline');
            return <ProductModel>[];
          }),
        ],
        child: const MaterialApp(
          home: CategoryProductsScreen(category: category),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Gagal memuat produk kategori ini.'), findsOneWidget);
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada produk'), findsOneWidget);
    expect(calls, 2);
  });
}
