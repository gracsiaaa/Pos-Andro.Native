import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/utils/date_formatter.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:sqflite/sqflite.dart';

class UserRepository {
  static const String _selectWithRole = '''
SELECT u.*, r.name AS role_name, r.display_name AS role_display_name
FROM users u
INNER JOIN roles r ON r.id = u.role_id
''';

  Future<UserModel?> findByEmailWithRole(
    DatabaseExecutor db,
    String email,
  ) async {
    final rows = await db.rawQuery(
      '$_selectWithRole WHERE LOWER(u.email) = LOWER(?) LIMIT 1',
      [email.trim()],
    );
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<UserModel?> findByIdWithRole(DatabaseExecutor db, int id) async {
    final rows = await db.rawQuery('$_selectWithRole WHERE u.id = ? LIMIT 1', [
      id,
    ]);
    if (rows.isEmpty) return null;
    return UserModel.fromMap(rows.first);
  }

  Future<List<UserModel>> getAllWithRoles(DatabaseExecutor db) async {
    final rows = await db.rawQuery('$_selectWithRole ORDER BY u.id ASC');
    return rows.map(UserModel.fromMap).toList();
  }

  Future<List<RoleModel>> getAllRoles(DatabaseExecutor db) async {
    final rows = await db.query('roles', orderBy: 'id ASC');
    return rows.map(RoleModel.fromMap).toList();
  }

  Future<RoleModel?> findRoleById(DatabaseExecutor db, int roleId) async {
    final rows = await db.query(
      'roles',
      where: 'id = ?',
      whereArgs: [roleId],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RoleModel.fromMap(rows.first);
  }

  Future<RoleModel?> findRoleByName(DatabaseExecutor db, String name) async {
    final rows = await db.query(
      'roles',
      where: 'name = ?',
      whereArgs: [name],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return RoleModel.fromMap(rows.first);
  }

  Future<int> countActiveAdmins(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      '''
SELECT COUNT(*) AS cnt
FROM users u
INNER JOIN roles r ON r.id = u.role_id
WHERE r.name = ? AND u.is_active = 1
''',
      [AppConstants.roleAdmin],
    );
    return Sqflite.firstIntValue(rows) ?? 0;
  }

  Future<bool> hasUserReferences(DatabaseExecutor db, int userId) async {
    final txCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM transactions WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;
    if (txCount > 0) return true;

    final stockCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM stock_movements WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;
    if (stockCount > 0) return true;

    final cashCount =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM cash_transactions WHERE user_id = ?',
            [userId],
          ),
        ) ??
        0;
    return cashCount > 0;
  }

  Future<int> createUser(
    DatabaseExecutor db, {
    required int roleId,
    required String name,
    required String email,
    required String passwordHash,
    bool isActive = true,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    return db.insert('users', {
      'role_id': roleId,
      'name': name,
      'email': email.toLowerCase(),
      'password_hash': passwordHash,
      'is_active': isActive ? 1 : 0,
      'created_at': now,
      'updated_at': now,
    });
  }

  Future<void> updateUser(
    DatabaseExecutor db, {
    required int id,
    required int roleId,
    required String name,
    required String email,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'users',
      {
        'role_id': roleId,
        'name': name,
        'email': email.toLowerCase(),
        'updated_at': now,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> setActive(
    DatabaseExecutor db, {
    required int id,
    required bool isActive,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'users',
      {'is_active': isActive ? 1 : 0, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> updatePasswordHash(
    DatabaseExecutor db, {
    required int id,
    required String passwordHash,
  }) async {
    final now = DateFormatter.toIsoTimestamp(DateTime.now());
    await db.update(
      'users',
      {'password_hash': passwordHash, 'updated_at': now},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteUser(DatabaseExecutor db, int id) async {
    await db.delete('users', where: 'id = ?', whereArgs: [id]);
  }
}
