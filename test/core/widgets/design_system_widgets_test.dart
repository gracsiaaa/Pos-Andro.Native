import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos_andro/core/theme/app_theme.dart';
import 'package:pos_andro/core/widgets/app_badge.dart';
import 'package:pos_andro/core/widgets/app_bottom_sheet.dart';
import 'package:pos_andro/core/widgets/app_button.dart';
import 'package:pos_andro/core/widgets/app_card.dart';
import 'package:pos_andro/core/widgets/app_dialog.dart';
import 'package:pos_andro/core/widgets/app_empty_state.dart';
import 'package:pos_andro/core/widgets/app_error_state.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/core/widgets/app_search_field.dart';
import 'package:pos_andro/core/widgets/app_section_header.dart';
import 'package:pos_andro/core/widgets/app_segmented_control.dart';
import 'package:pos_andro/core/widgets/app_snackbar.dart';
import 'package:pos_andro/core/widgets/app_text_field.dart';

Widget _wrapWithApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: Scaffold(body: SafeArea(child: child)),
  );
}

void main() {
  testWidgets('AppButton triggers callback when enabled', (tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      _wrapWithApp(AppButton(label: 'Simpan', onPressed: () => tapped++)),
    );

    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(tapped, 1);
  });

  testWidgets('AppButton ignores taps when disabled', (tester) async {
    const VoidCallback? disabledCallback = null;

    await tester.pumpWidget(
      _wrapWithApp(
        const AppButton(label: 'Nonaktif', onPressed: disabledCallback),
      ),
    );

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(button.onPressed, isNull);
  });

  testWidgets(
    'AppButton loading state prevents duplicate interaction and keeps layout size',
    (tester) async {
      var tapped = 0;

      await tester.pumpWidget(
        _wrapWithApp(
          Center(
            child: AppButton(
              label: 'Proses Pembayaran',
              isFullWidth: false,
              isLoading: false,
              onPressed: () => tapped++,
            ),
          ),
        ),
      );
      final idleSize = tester.getSize(find.byType(AppButton));

      await tester.pumpWidget(
        _wrapWithApp(
          Center(
            child: AppButton(
              label: 'Proses Pembayaran',
              isFullWidth: false,
              isLoading: true,
              onPressed: () => tapped++,
            ),
          ),
        ),
      );
      final loadingSize = tester.getSize(find.byType(AppButton));

      expect(loadingSize, idleSize);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.tap(find.byType(AppButton));
      await tester.pump();
      expect(tapped, 0);
    },
  );

  testWidgets('AppTextField toggles password visibility cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        const Padding(
          padding: EdgeInsets.all(16),
          child: AppTextField(
            label: 'Kata Sandi',
            hintText: 'Masukkan sandi',
            enablePasswordToggle: true,
          ),
        ),
      ),
    );

    EditableText editableText() =>
        tester.widget<EditableText>(find.byType(EditableText));

    expect(editableText().obscureText, isTrue);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();

    expect(editableText().obscureText, isFalse);
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pump();

    expect(editableText().obscureText, isTrue);
  });

  testWidgets('AppTextField displays form validation message', (tester) async {
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      _wrapWithApp(
        Form(
          key: formKey,
          child: AppTextField(
            label: 'Email',
            validator: (value) =>
                (value == null || value.isEmpty) ? 'Email wajib diisi' : null,
          ),
        ),
      ),
    );

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();

    expect(find.text('Email wajib diisi'), findsOneWidget);
  });

  testWidgets('AppSearchField clear action clears text and notifies caller', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? latestValue;
    var cleared = false;

    await tester.pumpWidget(
      _wrapWithApp(
        Padding(
          padding: const EdgeInsets.all(16),
          child: AppSearchField(
            controller: controller,
            onChanged: (value) => latestValue = value,
            onClear: () => cleared = true,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.close_rounded), findsNothing);

    await tester.enterText(find.byType(TextField), 'Kopi');
    await tester.pump();

    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(latestValue, 'Kopi');

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(latestValue, '');
    expect(cleared, isTrue);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('AppSegmentedControl switches selected value', (tester) async {
    String selected = 'a';

    await tester.pumpWidget(
      _wrapWithApp(
        StatefulBuilder(
          builder: (context, setState) {
            return AppSegmentedControl<String>(
              selectedValue: selected,
              onChanged: (value) => setState(() => selected = value),
              options: const [
                AppSegmentOption(value: 'a', label: 'Opsi A'),
                AppSegmentOption(value: 'b', label: 'Opsi B'),
                AppSegmentOption(value: 'c', label: 'Opsi C'),
              ],
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Opsi C'));
    await tester.pumpAndSettle();

    expect(selected, 'c');
  });

  testWidgets('AppDialog returns true on confirmation and false on cancel', (
    tester,
  ) async {
    bool? dialogResult;

    await tester.pumpWidget(
      _wrapWithApp(
        Builder(
          builder: (context) => Column(
            children: [
              AppButton(
                label: 'Buka Dialog',
                onPressed: () async {
                  dialogResult = await AppDialog.show(
                    context,
                    title: 'Konfirmasi',
                    description: 'Lanjutkan proses?',
                    confirmLabel: 'Ya',
                    cancelLabel: 'Batal',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan proses?'), findsOneWidget);

    await tester.tap(find.text('Ya'));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);

    await tester.tap(find.text('Buka Dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(dialogResult, isFalse);
  });

  testWidgets('AppBottomSheet opens and closes cleanly', (tester) async {
    await tester.pumpWidget(
      _wrapWithApp(
        Builder(
          builder: (context) => AppButton(
            label: 'Buka Sheet',
            onPressed: () {
              AppBottomSheet.show<void>(
                context,
                title: 'Judul Sheet',
                builder: (sheetContext) => const AppTextField(
                  label: 'Catatan',
                  hintText: 'Isi catatan',
                ),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Buka Sheet'));
    await tester.pumpAndSettle();

    expect(find.text('Judul Sheet'), findsOneWidget);
    expect(find.text('Catatan'), findsOneWidget);

    await tester.tap(find.byTooltip('Tutup'));
    await tester.pumpAndSettle();

    expect(find.text('Judul Sheet'), findsNothing);
  });

  testWidgets('AppSnackbar shows feedback without overlapping old snackbar', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrapWithApp(
        Builder(
          builder: (context) => Column(
            children: [
              AppButton(
                label: 'Pesan 1',
                onPressed: () => AppSnackbar.show(
                  context,
                  message: 'Pesan pertama',
                  type: AppSnackbarType.success,
                ),
              ),
              AppButton(
                label: 'Pesan 2',
                onPressed: () => AppSnackbar.show(
                  context,
                  message: 'Pesan kedua',
                  type: AppSnackbarType.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Pesan 1'));
    await tester.pump();
    expect(find.text('Pesan pertama'), findsOneWidget);

    await tester.tap(find.text('Pesan 2'));
    await tester.pumpAndSettle();
    expect(find.text('Pesan pertama'), findsNothing);
    expect(find.text('Pesan kedua'), findsOneWidget);
  });

  testWidgets('AppEmptyState and AppErrorState execute action callbacks', (
    tester,
  ) async {
    var emptyActionCalled = false;
    var retryCalled = false;

    await tester.pumpWidget(
      _wrapWithApp(
        SingleChildScrollView(
          child: Column(
            children: [
              AppEmptyState(
                icon: Icons.inbox_outlined,
                title: 'Kosong',
                description: 'Belum ada item.',
                actionLabel: 'Tambah',
                onAction: () => emptyActionCalled = true,
              ),
              AppErrorState(
                message: 'Gagal memuat.',
                onRetry: () => retryCalled = true,
              ),
              const AppLoadingState(message: 'Memuat...'),
              const AppCard(child: Text('Kartu')),
              const AppBadge(
                label: 'Aman',
                variant: AppBadgeVariant.success,
                icon: Icons.check_circle_outline_rounded,
              ),
              const AppSectionHeader(title: 'Bagian'),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.text('Tambah'));
    await tester.pump();
    expect(emptyActionCalled, isTrue);

    await tester.tap(find.text('Coba Lagi'));
    await tester.pump();
    expect(retryCalled, isTrue);
    expect(find.text('Memuat...'), findsOneWidget);
  });
}
