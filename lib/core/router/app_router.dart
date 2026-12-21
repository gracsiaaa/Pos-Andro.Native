import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pos_andro/features/auth/domain/authorization_service.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/auth/presentation/login_screen.dart';
import 'package:pos_andro/features/auth/presentation/splash_screen.dart';
import 'package:pos_andro/features/cash/presentation/cash_screen.dart';
import 'package:pos_andro/features/categories/presentation/categories_screen.dart';
import 'package:pos_andro/features/dashboard/presentation/dashboard_screen.dart';
import 'package:pos_andro/features/pos/presentation/cart_screen.dart';
import 'package:pos_andro/features/pos/presentation/checkout_screen.dart';
import 'package:pos_andro/features/pos/presentation/pos_screen.dart';
import 'package:pos_andro/features/pos/presentation/receipt_screen.dart';
import 'package:pos_andro/features/products/presentation/products_screen.dart';
import 'package:pos_andro/features/profile/presentation/profile_screen.dart';
import 'package:pos_andro/features/reports/presentation/reports_screen.dart';
import 'package:pos_andro/features/stock/presentation/stock_screen.dart';
import 'package:pos_andro/features/suppliers/presentation/suppliers_screen.dart';
import 'package:pos_andro/features/transactions/presentation/transactions_screen.dart';
import 'package:pos_andro/features/users/presentation/users_screen.dart';

abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String dashboard = '/dashboard';
  static const String pos = '/pos';
  static const String cart = '/cart';
  static const String checkout = '/checkout';
  static const String receipt = '/receipt/:transactionId';
  static const String products = '/products';
  static const String categories = '/categories';
  static const String suppliers = '/suppliers';
  static const String stock = '/stock';
  static const String transactions = '/transactions';
  static const String cash = '/cash';
  static const String reports = '/reports';
  static const String users = '/users';
  static const String profile = '/profile';

  static String receiptPath(int transactionId) => '/receipt/$transactionId';
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthState>(authStateProvider, (_, _) {
    refreshNotifier.refresh();
  });
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (authState.status == AuthStatus.initializing) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (authState.status == AuthStatus.unauthenticated ||
          authState.user == null) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      final user = authState.user!;
      if (!user.isActive) {
        return AppRoutes.login;
      }

      if (location == AppRoutes.splash ||
          location == AppRoutes.login ||
          location == '/') {
        return AuthorizationService.defaultRouteForRole(user.roleName);
      }

      if (location == AppRoutes.dashboard &&
          !AuthorizationService.canAccessDashboard(user)) {
        return AppRoutes.pos;
      }

      if ((location == AppRoutes.pos ||
              location == AppRoutes.cart ||
              location == AppRoutes.checkout ||
              location == AppRoutes.transactions ||
              location == AppRoutes.profile ||
              location.startsWith('/receipt')) &&
          !AuthorizationService.canAccessPos(user)) {
        return AppRoutes.login;
      }

      if ((location == AppRoutes.products ||
              location == AppRoutes.categories ||
              location == AppRoutes.suppliers) &&
          !AuthorizationService.canManageProducts(user)) {
        return AppRoutes.pos;
      }

      if (location == AppRoutes.stock &&
          !AuthorizationService.canManageStock(user)) {
        return AppRoutes.pos;
      }

      if (location == AppRoutes.cash &&
          !AuthorizationService.canManageCash(user)) {
        return AuthorizationService.defaultRouteForRole(user.roleName);
      }

      if (location == AppRoutes.reports &&
          !AuthorizationService.canViewReports(user)) {
        return AuthorizationService.defaultRouteForRole(user.roleName);
      }

      if (location == AppRoutes.users &&
          !AuthorizationService.canManageUsers(user)) {
        return AuthorizationService.defaultRouteForRole(user.roleName);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: AppRoutes.pos,
        builder: (context, state) => const PosScreen(),
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) => const CartScreen(),
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) => const CheckoutScreen(),
      ),
      GoRoute(
        path: AppRoutes.receipt,
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['transactionId'] ?? '');
          return ReceiptScreen(transactionId: id ?? -1);
        },
      ),
      GoRoute(
        path: AppRoutes.products,
        builder: (context, state) => const ProductsScreen(),
      ),
      GoRoute(
        path: AppRoutes.categories,
        builder: (context, state) => const CategoriesScreen(),
      ),
      GoRoute(
        path: AppRoutes.suppliers,
        builder: (context, state) => const SuppliersScreen(),
      ),
      GoRoute(
        path: AppRoutes.stock,
        builder: (context, state) => const StockScreen(),
      ),
      GoRoute(
        path: AppRoutes.transactions,
        builder: (context, state) => const TransactionsScreen(),
      ),
      GoRoute(
        path: AppRoutes.cash,
        builder: (context, state) => const CashScreen(),
      ),
      GoRoute(
        path: AppRoutes.reports,
        builder: (context, state) => const ReportsScreen(),
      ),
      GoRoute(
        path: AppRoutes.users,
        builder: (context, state) => const UsersScreen(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfileScreen(),
      ),
    ],
  );
});
