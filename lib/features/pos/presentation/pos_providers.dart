import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/categories/data/category_model.dart';
import 'package:pos_andro/features/products/data/product_model.dart';

class PosFilterState {
  const PosFilterState({this.search = '', this.categoryId});

  final String search;
  final int? categoryId;

  PosFilterState copyWith({
    String? search,
    int? categoryId,
    bool clearCategory = false,
  }) {
    return PosFilterState(
      search: search ?? this.search,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
    );
  }
}

class PosFilterNotifier extends Notifier<PosFilterState> {
  @override
  PosFilterState build() {
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return const PosFilterState();
  }

  void setSearch(String value) {
    state = state.copyWith(search: value);
  }

  void setCategory(int? categoryId) {
    state = categoryId == null
        ? state.copyWith(clearCategory: true)
        : state.copyWith(categoryId: categoryId);
  }

  void reset() {
    state = const PosFilterState();
  }
}

final posFilterProvider = NotifierProvider<PosFilterNotifier, PosFilterState>(
  PosFilterNotifier.new,
);

final posCategoriesProvider = FutureProvider.autoDispose<List<CategoryModel>>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  return ref.read(productServiceProvider).listCategories(user);
});

final posCatalogProvider = FutureProvider.autoDispose<List<PosProductItem>>((
  ref,
) async {
  final user = ref.watch(authStateProvider.select((s) => s.user));
  if (user == null) {
    throw const AuthenticationException('Sesi tidak aktif.');
  }
  final filter = ref.watch(posFilterProvider);
  return ref
      .read(productServiceProvider)
      .getPosCatalog(
        user,
        search: filter.search,
        categoryId: filter.categoryId,
      );
});

enum CartAddResult { added, stockLimitReached }

class CartItem {
  const CartItem({required this.product, required this.quantity});

  final PosProductItem product;
  final int quantity;

  int get subtotal => product.sellingPrice * quantity;

  CartItem copyWith({PosProductItem? product, int? quantity}) {
    return CartItem(
      product: product ?? this.product,
      quantity: quantity ?? this.quantity,
    );
  }
}

class CartState {
  const CartState({this.items = const <CartItem>[]});

  static const CartState empty = CartState();

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;
  int get totalItems => items.fold(0, (sum, item) => sum + item.quantity);
  int get subtotal => items.fold(0, (sum, item) => sum + item.subtotal);
  int get discount => 0; // DEC-017: mobile UI discount = 0
  int get tax => 0; // DEC-017: mobile UI tax = 0
  int get total => subtotal - discount + tax;

  int quantityOf(int productId) {
    for (final item in items) {
      if (item.product.id == productId) return item.quantity;
    }
    return 0;
  }

  String get fingerprint => items
      .map(
        (item) =>
            '${item.product.id}:${item.quantity}:${item.product.sellingPrice}',
      )
      .join('|');
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() {
    // Automatically reset cart when user logs out or switches account (`DEC-015`).
    ref.watch(authStateProvider.select((s) => s.user?.id));
    return CartState.empty;
  }

  CartAddResult addProduct(PosProductItem product) {
    if (product.stock <= 0) {
      return CartAddResult.stockLimitReached;
    }

    final current = List<CartItem>.from(state.items);
    final idx = current.indexWhere((e) => e.product.id == product.id);
    if (idx == -1) {
      current.add(CartItem(product: product, quantity: 1));
      state = CartState(items: List.unmodifiable(current));
      return CartAddResult.added;
    }

    final existing = current[idx];
    if (existing.quantity >= product.stock) {
      return CartAddResult.stockLimitReached;
    }

    current[idx] = existing.copyWith(
      product: product,
      quantity: existing.quantity + 1,
    );
    state = CartState(items: List.unmodifiable(current));
    return CartAddResult.added;
  }

  bool incrementQuantity(int productId) {
    final current = List<CartItem>.from(state.items);
    final idx = current.indexWhere((e) => e.product.id == productId);
    if (idx == -1) return false;

    final existing = current[idx];
    if (existing.quantity >= existing.product.stock) {
      return false;
    }

    current[idx] = existing.copyWith(quantity: existing.quantity + 1);
    state = CartState(items: List.unmodifiable(current));
    return true;
  }

  void decrementQuantity(int productId) {
    final current = List<CartItem>.from(state.items);
    final idx = current.indexWhere((e) => e.product.id == productId);
    if (idx == -1) return;

    final existing = current[idx];
    if (existing.quantity <= 1) {
      current.removeAt(idx);
    } else {
      current[idx] = existing.copyWith(quantity: existing.quantity - 1);
    }
    state = CartState(items: List.unmodifiable(current));
  }

  void removeProduct(int productId) {
    final updated = state.items
        .where((item) => item.product.id != productId)
        .toList(growable: false);
    state = CartState(items: updated);
  }

  void clear() {
    state = CartState.empty;
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(
  CartNotifier.new,
);
