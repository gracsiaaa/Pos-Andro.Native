import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/database/app_database.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/utils/business_validators.dart';
import 'package:pos_andro/core/utils/password_hasher.dart';
import 'package:pos_andro/features/auth/data/user_repository.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';

class UserService {
  UserService({required this._database, required this._userRepository});

  final AppDatabase _database;
  final UserRepository _userRepository;

  Future<List<UserModel>> listUsers(UserModel actor) async {
    AuthorizationService.requireCanManageUsers(actor);
    final db = await _database.database;
    return _userRepository.getAllWithRoles(db);
  }

  Future<List<RoleModel>> listRoles(UserModel actor) async {
    AuthorizationService.requireCanManageUsers(actor);
    final db = await _database.database;
    return _userRepository.getAllRoles(db);
  }

  Future<UserModel> createUser(
    UserModel actor, {
    required String name,
    required String email,
    required int roleId,
    required String password,
  }) async {
    AuthorizationService.requireCanManageUsers(actor);
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama pengguna');
    final emailErr = BusinessValidators.validateEmail(email);
    if (emailErr != null) {
      throw ValidationException(emailErr);
    }
    final pwdErr = BusinessValidators.validateNewPassword(password);
    if (pwdErr != null) {
      throw ValidationException(pwdErr);
    }

    final db = await _database.database;
    return db.transaction((txn) async {
      final role = await _userRepository.findRoleById(txn, roleId);
      if (role == null) {
        throw const ValidationException('Peran pengguna tidak valid.');
      }
      final existing = await _userRepository.findByEmailWithRole(txn, email);
      if (existing != null) {
        throw const ValidationException('Email pengguna sudah terdaftar.');
      }

      final id = await _userRepository.createUser(
        txn,
        roleId: roleId,
        name: cleanName,
        email: email.trim(),
        passwordHash: PasswordHasher.hash(password),
      );
      final created = await _userRepository.findByIdWithRole(txn, id);
      return created!;
    });
  }

  Future<UserModel> updateUser(
    UserModel actor, {
    required int targetUserId,
    required String name,
    required String email,
    required int roleId,
    String? newPassword,
  }) async {
    AuthorizationService.requireCanManageUsers(actor);
    final cleanName = BusinessValidators.requireNonEmpty(name, 'Nama pengguna');
    final emailErr = BusinessValidators.validateEmail(email);
    if (emailErr != null) {
      throw ValidationException(emailErr);
    }
    if (newPassword != null && newPassword.isNotEmpty) {
      final pwdErr = BusinessValidators.validateNewPassword(newPassword);
      if (pwdErr != null) {
        throw ValidationException(pwdErr);
      }
    }

    final db = await _database.database;
    return db.transaction((txn) async {
      final target = await _userRepository.findByIdWithRole(txn, targetUserId);
      if (target == null) {
        throw const NotFoundException('Pengguna tidak ditemukan.');
      }
      final nextRole = await _userRepository.findRoleById(txn, roleId);
      if (nextRole == null) {
        throw const ValidationException('Peran pengguna tidak valid.');
      }

      // `MOB-BR-011`: Protect last active Admin against role reassignment.
      if (target.isActive &&
          target.roleName == AppConstants.roleAdmin &&
          nextRole.name != AppConstants.roleAdmin) {
        final activeAdmins = await _userRepository.countActiveAdmins(txn);
        if (activeAdmins <= 1) {
          throw const ValidationException(
            'Admin aktif terakhir tidak dapat diubah perannya.',
          );
        }
      }

      final duplicate = await _userRepository.findByEmailWithRole(txn, email);
      if (duplicate != null && duplicate.id != targetUserId) {
        throw const ValidationException('Email pengguna sudah digunakan.');
      }

      await _userRepository.updateUser(
        txn,
        id: targetUserId,
        roleId: roleId,
        name: cleanName,
        email: email.trim(),
      );

      if (newPassword != null && newPassword.isNotEmpty) {
        await _userRepository.updatePasswordHash(
          txn,
          id: targetUserId,
          passwordHash: PasswordHasher.hash(newPassword),
        );
      }

      return (await _userRepository.findByIdWithRole(txn, targetUserId))!;
    });
  }

  Future<UserModel> toggleActive(UserModel actor, int targetUserId) async {
    AuthorizationService.requireCanManageUsers(actor);
    if (actor.id == targetUserId) {
      throw const ValidationException(
        'Anda tidak dapat menonaktifkan akun Anda sendiri.',
      );
    }

    final db = await _database.database;
    return db.transaction((txn) async {
      final target = await _userRepository.findByIdWithRole(txn, targetUserId);
      if (target == null) {
        throw const NotFoundException('Pengguna tidak ditemukan.');
      }

      final nextActive = !target.isActive;
      if (!nextActive && target.roleName == AppConstants.roleAdmin) {
        final activeAdmins = await _userRepository.countActiveAdmins(txn);
        if (activeAdmins <= 1) {
          throw const ValidationException(
            'Admin aktif terakhir tidak dapat dinonaktifkan.',
          );
        }
      }

      await _userRepository.setActive(
        txn,
        id: targetUserId,
        isActive: nextActive,
      );
      return (await _userRepository.findByIdWithRole(txn, targetUserId))!;
    });
  }

  Future<void> deleteUser(UserModel actor, int targetUserId) async {
    AuthorizationService.requireCanManageUsers(actor);
    if (actor.id == targetUserId) {
      throw const ValidationException(
        'Anda tidak dapat menghapus akun Anda sendiri.',
      );
    }

    final db = await _database.database;
    await db.transaction((txn) async {
      final target = await _userRepository.findByIdWithRole(txn, targetUserId);
      if (target == null) {
        throw const NotFoundException('Pengguna tidak ditemukan.');
      }

      if (target.isActive && target.roleName == AppConstants.roleAdmin) {
        final activeAdmins = await _userRepository.countActiveAdmins(txn);
        if (activeAdmins <= 1) {
          throw const ValidationException(
            'Admin aktif terakhir tidak dapat dihapus.',
          );
        }
      }

      final hasRefs = await _userRepository.hasUserReferences(
        txn,
        targetUserId,
      );
      if (hasRefs) {
        throw const ValidationException(
          'Pengguna memiliki riwayat transaksi/mutasi dan tidak boleh dihapus permanen. Nonaktifkan akun saja.',
        );
      }

      await _userRepository.deleteUser(txn, targetUserId);
    });
  }
}
