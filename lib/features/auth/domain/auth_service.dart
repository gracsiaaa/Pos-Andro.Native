import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/database/demo_seeder.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/utils/password_hasher.dart';
import 'package:pos_andro/features/auth/data/session_storage.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';

class AuthService {
  AuthService({
    required this._database,
    required this._userRepository,
    required this._sessionStorage,
  });

  final AppDatabase _database;
  final UserRepository _userRepository;
  final SessionStorage _sessionStorage;

  Future<UserModel> login({
    required String email,
    required String password,
    bool rememberDevice = false,
  }) async {
    final emailErr = BusinessValidators.validateEmail(email);
    if (emailErr != null) {
      throw ValidationException(emailErr);
    }
    final pwdErr = BusinessValidators.validateLoginPassword(password);
    if (pwdErr != null) {
      throw ValidationException(pwdErr);
    }

    final db = await _database.database;
    final user = await _userRepository.findByEmailWithRole(db, email);
    if (user == null || !PasswordHasher.verify(password, user.passwordHash)) {
      throw const AuthenticationException('Email atau kata sandi salah.');
    }

    if (!user.isActive) {
      await _sessionStorage.clear();
      throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
    }

    await _sessionStorage.save(userId: user.id, rememberDevice: rememberDevice);
    return user;
  }

  /// Restores remembered session only if user still exists and `is_active == 1` (`AUTH-BR-003`).
  Future<UserModel?> restoreRememberedSession() async {
    final persisted = await _sessionStorage.read();
    if (persisted == null || !persisted.rememberDevice) {
      return null;
    }

    final db = await _database.database;
    final user = await _userRepository.findByIdWithRole(db, persisted.userId);
    if (user == null || !user.isActive) {
      await _sessionStorage.clear();
      return null;
    }
    return user;
  }

  /// Re-validates currently held user against latest SQLite record (`AUTH-BR-001`, `AUTH-BR-003`).
  Future<UserModel?> revalidateUser(int userId) async {
    final db = await _database.database;
    final user = await _userRepository.findByIdWithRole(db, userId);
    if (user == null || !user.isActive) {
      await _sessionStorage.clear();
      return null;
    }
    return user;
  }

  Future<void> resetDemoData(UserModel actor) async {
    AuthorizationService.requireCanResetDemoData(actor);
    final db = await _database.database;
    await db.transaction((txn) async {
      final current = await _userRepository.findByIdWithRole(txn, actor.id);
      if (current == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      AuthorizationService.requireCanResetDemoData(current);
      // Reseeding reuses account IDs. Never restore an old session by ID.
      await _sessionStorage.clear();
      await DemoSeeder.resetAndSeed(txn);
    });
  }

  Future<void> logout() async {
    await _sessionStorage.clear();
  }

  Future<UserModel> updateOwnProfile(
    UserModel actor, {
    required String name,
    required String email,
  }) async {
    AuthorizationService.requireActiveUser(actor);
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama');
    final emailErr = BusinessValidators.validateEmail(email);
    if (emailErr != null) {
      throw ValidationException(emailErr);
    }

    final db = await _database.database;
    final existingByEmail = await _userRepository.findByEmailWithRole(
      db,
      email,
    );
    if (existingByEmail != null && existingByEmail.id != actor.id) {
      throw const ValidationException('Email sudah digunakan akun lain.');
    }

    await _userRepository.updateUser(
      db,
      id: actor.id,
      roleId: actor.roleId,
      name: cleanName,
      email: email.trim(),
    );

    final updated = await _userRepository.findByIdWithRole(db, actor.id);
    if (updated == null) {
      throw const NotFoundException('Pengguna tidak ditemukan.');
    }
    return updated;
  }

  Future<void> changeOwnPassword(
    UserModel actor, {
    required String currentPassword,
    required String newPassword,
  }) async {
    AuthorizationService.requireActiveUser(actor);
    final pwdErr = BusinessValidators.validateNewPassword(newPassword);
    if (pwdErr != null) {
      throw ValidationException(pwdErr);
    }

    final db = await _database.database;
    final fresh = await _userRepository.findByIdWithRole(db, actor.id);
    if (fresh == null || !fresh.isActive) {
      throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
    }
    if (!PasswordHasher.verify(currentPassword, fresh.passwordHash)) {
      throw const ValidationException('Kata sandi saat ini tidak sesuai.');
    }

    await _userRepository.updatePasswordHash(
      db,
      id: actor.id,
      passwordHash: PasswordHasher.hash(newPassword),
    );
  }
}
