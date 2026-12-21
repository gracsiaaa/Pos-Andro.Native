import 'package:path/path.dart' as p;
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/database_schema.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:sqflite/sqflite.dart';

/// Centralized single-connection SQLite manager enforcing `PRAGMA foreign_keys = ON`.
class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    this._pathOverride,
    this.seedOnOpen = true,
  }) : _factory = factory ?? databaseFactory;

  final DatabaseFactory _factory;
  final String? _pathOverride;
  final bool seedOnOpen;

  Database? _database;
  Future<Database>? _openingFuture;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    return _openingFuture ??= _open();
  }

  Future<Database> _open() async {
    try {
      final dbPath =
          _pathOverride ??
          p.join(await _factory.getDatabasesPath(), AppConstants.databaseName);

      final db = await _factory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: DatabaseSchema.currentVersion,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON;');
          },
          onCreate: (db, version) async {
            await DatabaseSchema.createAll(db);
          },
          onUpgrade: (db, oldVersion, newVersion) async {
            await DatabaseSchema.upgrade(db, oldVersion, newVersion);
          },
          onOpen: (db) async {
            await db.execute('PRAGMA foreign_keys = ON;');
          },
        ),
      );

      if (seedOnOpen) {
        await db.transaction((txn) async {
          await DemoSeeder.seedIfEmpty(txn);
        });
      }

      _database = db;
      return db;
    } finally {
      _openingFuture = null;
    }
  }

  /// Atomically resets and re-seeds demo data using the single active connection.
  Future<void> resetDemoData({DateTime? referenceNow}) async {
    final db = await database;
    await db.transaction((txn) async {
      await DemoSeeder.resetAndSeed(txn, referenceNow: referenceNow);
    });
  }

  Future<void> close() async {
    final db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
