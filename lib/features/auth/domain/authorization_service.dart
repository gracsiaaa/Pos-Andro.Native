import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/features/auth/domain/user_models.dart';
import 'package:pos_andro/features/transactions/data/transaction_models.dart';

/// Centralized role-based & active-account authorization guard (`DEC-015`, `MOB-BR-012`).
abstract final class AuthorizationService {
  static void requireActiveUser(UserModel user) {
    if (!user.isActive) {
      throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
    }
  }

  static String defaultRouteForRole(String roleName) {
    return switch (roleName) {
      AppConstants.roleOwner => '/dashboard',
      AppConstants.roleAdmin || AppConstants.roleCashier => '/pos',
      _ => '/login',
    };
  }

  static bool canAccessDashboard(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canAccessPos(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin || user.isCashier);

  static bool canManageProducts(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canManageStock(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canManageCash(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canViewReports(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canViewAllTransactions(UserModel user) =>
      user.isActive && (user.isOwner || user.isAdmin);

  static bool canVoidTransaction(UserModel user) =>
      user.isActive && user.isAdmin;

  static bool canManageUsers(UserModel user) => user.isActive && user.isAdmin;

  static bool canResetDemoData(UserModel user) => user.isActive && user.isAdmin;

  static void requireCanAccessDashboard(UserModel user) {
    requireActiveUser(user);
    if (!canAccessDashboard(user)) {
      throw const UnauthorizedException(
        'Kasir tidak memiliki akses ke Dashboard.',
      );
    }
  }

  static void requireCanAccessPos(UserModel user) {
    requireActiveUser(user);
    if (!canAccessPos(user)) {
      throw const UnauthorizedException();
    }
  }

  static void requireCanManageProducts(UserModel user) {
    requireActiveUser(user);
    if (!canManageProducts(user)) {
      throw const UnauthorizedException(
        'Anda tidak memiliki izin mengelola produk atau inventori.',
      );
    }
  }

  static void requireCanManageStock(UserModel user) {
    requireActiveUser(user);
    if (!canManageStock(user)) {
      throw const UnauthorizedException(
        'Anda tidak memiliki izin mengelola stok.',
      );
    }
  }

  static void requireCanManageCash(UserModel user) {
    requireActiveUser(user);
    if (!canManageCash(user)) {
      throw const UnauthorizedException(
        'Anda tidak memiliki izin mengakses manajemen kas.',
      );
    }
  }

  static void requireCanViewReports(UserModel user) {
    requireActiveUser(user);
    if (!canViewReports(user)) {
      throw const UnauthorizedException(
        'Anda tidak memiliki izin melihat laporan.',
      );
    }
  }

  static void requireCanViewTransaction(
    UserModel user,
    TransactionModel transaction,
  ) {
    requireActiveUser(user);
    if (canViewAllTransactions(user)) {
      return;
    }
    if (user.isCashier && transaction.userId == user.id) {
      return;
    }
    throw const UnauthorizedException(
      'Kasir hanya dapat melihat riwayat transaksi miliknya sendiri.',
    );
  }

  static void requireCanVoidTransaction(UserModel user) {
    requireActiveUser(user);
    if (!canVoidTransaction(user)) {
      throw const UnauthorizedException(
        'Hanya Administrator yang dapat membatalkan transaksi.',
      );
    }
  }

  static void requireCanManageUsers(UserModel user) {
    requireActiveUser(user);
    if (!canManageUsers(user)) {
      throw const UnauthorizedException(
        'Hanya Administrator yang dapat mengelola pengguna.',
      );
    }
  }

  static void requireCanResetDemoData(UserModel user) {
    requireActiveUser(user);
    if (!canResetDemoData(user)) {
      throw const UnauthorizedException(
        'Hanya Administrator yang dapat mereset data demo.',
      );
    }
  }
}
