import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/products/data/product_model.dart';
import 'package:pos_andro/features/products/domain/product_service.dart';
import 'package:pos_andro/features/stock/data/stock_movement_model.dart';
import 'package:pos_andro/features/suppliers/data/supplier_model.dart';

enum ProductStatusFilter { all, active, inactive }

class ProductsFilterState {
  const ProductsFilterState({
    this.search = '',
    this.categoryId,
    this.status = ProductStatusFilter.all,
  });

  final String search;
  final int? categoryId;
  final ProductStatusFilter status;

  bool? get isActiveParam => switch (status) {
    ProductStatusFilter.all => null,
    ProductStatusFilter.active => true,
    ProductStatusFilter.inactive => false,
  };

  ProductsFilterState copyWith({
    String? search,
    int? categoryId,
    bool clearCategory = false,
    ProductStatusFilter? status,
  }) {
    return ProductsFilterState(
      search: search ?? this.search,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      status: status ?? this.status,
    );
  }
}

class ProductsFilterNotifier extends Notifier<ProductsFilterState> {
  @override
  ProductsFilterState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return const ProductsFilterState();
  }

  void setSearch(String value) => state = state.copyWith(search: value);

  void setCategory(int? categoryId) {
    state = categoryId == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(categoryId: categoryId);
  }

  void setStatus(ProductStatusFilter status) =>
      state = state.copyWith(status: status);
}

final productsFilterProvider =
    NotifierProvider<ProductsFilterNotifier, ProductsFilterState>(
      ProductsFilterNotifier.new,
    );

final productsListProvider = FutureProvider.autoDispose<List<ProductModel>>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  final filter = ref.watch(productsFilterProvider);
  return ref
      .read(productServiceProvider)
      .listProducts(
        user,
        search: filter.search,
        categoryId: filter.categoryId,
        isActive: filter.isActiveParam,
      );
});

final categoryProductsProvider = FutureProvider.autoDispose
    .family<List<ProductModel>, int>((ref, categoryId) async {
      final user = ref.watch(authStateProvider.select((s) => s.user));
      if (user == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      final service = ref.read(productServiceProvider);
      return service.listProducts(user, categoryId: categoryId);
    });

final categoriesListProvider = FutureProvider.autoDispose<List<CategoryModel>>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  return ref.read(productServiceProvider).listCategories(user);
});

final suppliersListProvider = FutureProvider.autoDispose<List<SupplierModel>>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  return ref.read(productServiceProvider).listSuppliers(user);
});

final supplierDetailProvider = FutureProvider.autoDispose
    .family<SupplierDetailData, int>((ref, supplierId) async {
      final user = ref.watch(authStateProvider.select((s) => s.user));
      if (user == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      return ref
          .read(productServiceProvider)
          .getSupplierDetail(user, supplierId);
    });

class StockMovementsFilterState {
  const StockMovementsFilterState({
    this.type,
    this.productId,
    this.startDate,
    this.endDate,
  });

  final String? type;
  final int? productId;
  final String? startDate;
  final String? endDate;

  StockMovementsFilterState copyWith({
    String? type,
    bool clearType = false,
    int? productId,
    bool clearProduct = false,
    String? startDate,
    String? endDate,
    bool clearDates = false,
  }) {
    return StockMovementsFilterState(
      type: clearType ? null : (type ?? this.type),
      productId: clearProduct ? null : (productId ?? this.productId),
      startDate: clearDates ? null : (startDate ?? this.startDate),
      endDate: clearDates ? null : (endDate ?? this.endDate),
    );
  }
}

class StockMovementsFilterNotifier extends Notifier<StockMovementsFilterState> {
  @override
  StockMovementsFilterState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return const StockMovementsFilterState();
  }

  void setType(String? type) {
    state = (type == null || type.isEmpty)
        ? state.copyWith(clearType: true)
        : state.copyWith(type: type);
  }

  void setProduct(int? productId) {
    state = productId == null
        ? state.copyWith(clearProduct: true)
        : state.copyWith(productId: productId);
  }

  void setDateRange(String? startDate, String? endDate) {
    if (startDate == null && endDate == null) {
      state = state.copyWith(clearDates: true);
    } else {
      state = state.copyWith(startDate: startDate, endDate: endDate);
    }
  }
}

final stockMovementsFilterProvider =
    NotifierProvider<StockMovementsFilterNotifier, StockMovementsFilterState>(
      StockMovementsFilterNotifier.new,
    );

final stockMovementsProvider =
    FutureProvider.autoDispose<List<StockMovementModel>>((ref) async {
      final user = ref.watch(authStateProvider.select((s) => s.user));
      if (user == null) {
        throw const AuthenticationException('Sesi tidak aktif.');
      }
      final filter = ref.watch(stockMovementsFilterProvider);
      return ref
          .read(stockServiceProvider)
          .getMovements(
            user,
            type: filter.type,
            productId: filter.productId,
            startDate: filter.startDate,
            endDate: filter.endDate,
          );
    });
