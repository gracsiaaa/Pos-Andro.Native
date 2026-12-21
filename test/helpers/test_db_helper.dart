import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:pos_andro/core/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class TestDatabaseContext {
  TestDatabaseContext({required this.database, required this.tempDir});

  final AppDatabase database;
  final Directory tempDir;

  Future<void> dispose() async {
    await database.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  }
}

Future<TestDatabaseContext> createTestDatabaseContext({
  bool seedOnOpen = true,
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  sqfliteFfiInit();
  SharedPreferences.setMockInitialValues(initialPrefs);

  final tempDir = Directory.systemTemp.createTempSync('pos_andro_test_');
  final dbPath = p.join(tempDir.path, 'pos_andro_test.db');
  final appDb = AppDatabase(
    factory: databaseFactoryFfi,
    pathOverride: dbPath,
    seedOnOpen: seedOnOpen,
  );
  await appDb.database;
  return TestDatabaseContext(database: appDb, tempDir: tempDir);
}

Future<TestDatabaseContext> createWidgetTestDatabaseContext(
  WidgetTester tester, {
  bool seedOnOpen = true,
  Map<String, Object> initialPrefs = const <String, Object>{},
}) async {
  final ctx = await tester.runAsync(
    () => createTestDatabaseContext(
      seedOnOpen: seedOnOpen,
      initialPrefs: initialPrefs,
    ),
  );
  if (ctx == null) {
    throw StateError('Failed to create TestDatabaseContext');
  }
  addTearDown(() async {
    await tester.runAsync(ctx.dispose);
  });
  return ctx;
}

Future<void> pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  int maxAttempts = 60,
}) async {
  for (var i = 0; i < maxAttempts; i++) {
    await tester.pump();
    if (finder.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 50));
      return;
    }
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  await tester.pump();
}

/// Yields a short real-async slice and pumps frames so non-navigation DB updates render.
Future<void> pumpRealAsync(WidgetTester tester, {int steps = 6}) async {
  for (var i = 0; i < steps; i++) {
    await tester.pump(const Duration(milliseconds: 20));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 25)),
    );
  }
  await tester.pump();
}
