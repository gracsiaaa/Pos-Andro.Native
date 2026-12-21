import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/app.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';

void main() {
  const List<Size> targetViewports = <Size>[
    Size(320, 568),
    Size(360, 640),
    Size(390, 844),
    Size(412, 915),
    Size(430, 932),
  ];

  const List<double> targetTextScales = <double>[1.0, 1.3, 1.5];

  Future<void> pumpPreview(
    WidgetTester tester, {
    required Size viewport,
    double textScale = 1.0,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(const PosApp(enableDesignPreview: true));
    await tester.pump(const Duration(milliseconds: 250));
  }

  testWidgets(
    'Preview screen switches across Tampilan, Komponen, and Interaksi',
    (tester) async {
      await pumpPreview(tester, viewport: const Size(390, 844));

      expect(find.text('POS'), findsOneWidget);
      expect(find.text('Pratinjau Desain'), findsOneWidget);
      expect(find.text('Selamat Datang di POS'), findsOneWidget);

      await tester.tap(find.text('Komponen'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Indomie Goreng'), findsOneWidget);
      expect(find.text('Rp3.500'), findsOneWidget);
      expect(find.text('Stok: 25'), findsOneWidget);
      expect(find.text('Aman'), findsWidgets);

      await tester.tap(find.text('Interaksi'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Dialog Konfirmasi'), findsOneWidget);
      expect(find.text('Belum Ada Data'), findsOneWidget);
      expect(find.text('Memuat data contoh...'), findsOneWidget);
    },
  );

  testWidgets(
    'Interaksi tab dialogs, bottom sheets, snackbars, and retry work',
    (tester) async {
      await pumpPreview(tester, viewport: const Size(390, 844));

      await tester.tap(find.text('Interaksi'));
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.text('Dialog Konfirmasi'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Konfirmasi Aksi'), findsOneWidget);
      await tester.tap(find.text('Lanjutkan'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Dialog konfirmasi disetujui.'), findsOneWidget);

      await tester.tap(find.text('Bottom Sheet dengan Input'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Catatan Tambahan'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextFormField),
        ),
        'Uji catatan',
      );
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Nilai catatan contoh: "Uji catatan"'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Coba Lagi'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Coba Lagi'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Pemulihan Berhasil'), findsOneWidget);
    },
  );

  testWidgets('Komponen tab search clear and validation work', (tester) async {
    await pumpPreview(tester, viewport: const Size(390, 844));

    await tester.tap(find.text('Komponen'));
    await tester.pump(const Duration(milliseconds: 250));

    final searchField = find.byType(AppSearchField);
    await tester.scrollUntilVisible(
      searchField,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.descendant(of: searchField, matching: find.byType(TextField)),
      'Indomie',
    );
    await tester.pump();
    expect(find.text('Kata kunci aktif: "Indomie"'), findsOneWidget);

    await tester.ensureVisible(find.byIcon(Icons.close_rounded));
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(find.text('Kata kunci aktif: "Indomie"'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Periksa Validasi Form'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Periksa Validasi Form'));
    await tester.pump();
    expect(
      find.text('Kolom ini wajib diisi untuk contoh validasi.'),
      findsOneWidget,
    );
  });

  for (final viewport in targetViewports) {
    testWidgets(
      'All preview tabs render without overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        await pumpPreview(tester, viewport: viewport);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Komponen'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Interaksi'));
        await tester.pump(const Duration(milliseconds: 250));
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final scale in targetTextScales) {
    testWidgets(
      'All preview tabs render without overflow at compact 320x568 with textScale $scale',
      (tester) async {
        await pumpPreview(
          tester,
          viewport: const Size(320, 568),
          textScale: scale,
        );

        await tester.tap(find.text('Komponen'));
        await tester.pump(const Duration(milliseconds: 250));

        await tester.tap(find.text('Interaksi'));
        await tester.pump(const Duration(milliseconds: 250));
      },
    );
  }
}
