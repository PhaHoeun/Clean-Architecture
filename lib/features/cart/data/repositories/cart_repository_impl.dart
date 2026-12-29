import 'dart:convert';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/storage/local_storage.dart';
import '../../../products/domain/entities/product.dart';
import '../../domain/entities/cart.dart';
import '../../domain/entities/cart_item.dart';
import '../../domain/repositories/cart_repository.dart';
import '../datasources/cart_remote_datasource.dart';
import '../models/cart_dto.dart';

class CartRepositoryImpl implements CartRepository {
  const CartRepositoryImpl({
    required this._remoteDataSource,
    required this._localStorage,
    required this._backendPersistsWrites,
  });

  final CartRemoteDataSource _remoteDataSource;
  final LocalStorage _localStorage;

  /// When false (DummyJSON), the cached cart is the only copy that holds the
  /// user's changes, so it takes priority over the server's.
  final bool _backendPersistsWrites;

  /// DummyJSON only accepts updates to its 50 built-in carts.
  static const _dummyJsonMaxCartId = 50;

  @override
  Future<Cart> getUserCart(int userId) async {
    try {
      return await _loadCart(userId);
    } on AppFailure catch (failure) {
      final cached = failure.isTransient ? _readCachedCart(userId) : null;
      if (cached == null) rethrow;
      return cached;
    }
  }

  /// Loads the cart that changes must be applied to.
  ///
  /// Unlike [getUserCart] this never falls back to a stale copy, because saving
  /// replaces the whole cart and would undo changes made on another device.
  Future<Cart> _loadCart(int userId) async {
    if (!_backendPersistsWrites) {
      final cached = _readCachedCart(userId);
      if (cached != null) return cached;
    }

    final cart = await guardApi(() async {
      final dto = await _remoteDataSource.getUserCart(userId);
      return dto?.toEntity() ?? Cart.empty(userId);
    });
    await _saveCartCache(cart);
    return cart;
  }

  @override
  Future<Cart> addItem({
    required int userId,
    required Product product,
    int quantity = 1,
  }) async {
    final current = await _loadCart(userId);
    final items = [...current.items];
    final existingIndex = items.indexWhere(
      (existing) => existing.productId == product.id,
    );

    if (existingIndex >= 0) {
      final existing = items[existingIndex];
      items[existingIndex] = existing.withQuantity(
        existing.quantity + quantity,
      );
    } else {
      final total = product.price * quantity;
      final discountedTotal = product.discountedPrice * quantity;
      items.add(
        CartItem(
          productId: product.id,
          title: product.title,
          price: product.price,
          quantity: quantity,
          total: total,
          discountPercentage: product.discountPercentage,
          discountedTotal: discountedTotal,
          thumbnail: product.thumbnail,
        ),
      );
    }

    return _syncCart(userId: userId, currentId: current.id, items: items);
  }

  @override
  Future<Cart> updateQuantity({
    required int userId,
    required int productId,
    required int quantity,
  }) async {
    if (quantity <= 0) {
      return removeItem(userId: userId, productId: productId);
    }

    final current = await _loadCart(userId);
    final items = [
      for (final item in current.items)
        if (item.productId == productId) item.withQuantity(quantity) else item,
    ];

    return _syncCart(userId: userId, currentId: current.id, items: items);
  }

  @override
  Future<Cart> removeItem({required int userId, required int productId}) async {
    final current = await _loadCart(userId);
    final items = current.items
        .where((item) => item.productId != productId)
        .toList(growable: false);

    if (items.isEmpty) {
      return clearCart(userId: userId);
    }
    return _syncCart(userId: userId, currentId: current.id, items: items);
  }

  @override
  Future<Cart> clearCart({required int userId}) async {
    final current = await _loadCart(userId);
    final cartId = current.id;

    if (cartId != null && _existsOnServer(cartId)) {
      try {
        await guardApi(() => _remoteDataSource.deleteCart(cartId));
      } on AppFailure catch (failure) {
        // Already gone on the server.
        if (failure.statusCode != 404) rethrow;
      }
    }

    final empty = Cart.empty(userId);
    await _saveCartCache(empty);
    return empty;
  }

  Future<Cart> _syncCart({
    required int userId,
    required int? currentId,
    required List<CartItem> items,
  }) async {
    final payload = items
        .map((e) => {'id': e.productId, 'quantity': e.quantity})
        .toList(growable: false);

    Future<CartDto> create() => guardApi(
      () => _remoteDataSource.addCart(userId: userId, products: payload),
    );

    CartDto saved;
    if (currentId != null && _existsOnServer(currentId)) {
      try {
        saved = await guardApi(
          () => _remoteDataSource.updateCart(
            cartId: currentId,
            products: payload,
          ),
        );
      } on AppFailure catch (failure) {
        // The cart was deleted on the server, so start a new one.
        if (failure.statusCode != 404) rethrow;
        saved = await create();
      }
    } else {
      saved = await create();
    }

    final updated = Cart.fromItems(
      id: saved.id ?? currentId,
      userId: userId,
      items: items,
    );
    await _saveCartCache(updated);
    return updated;
  }

  bool _existsOnServer(int cartId) =>
      _backendPersistsWrites || cartId <= _dummyJsonMaxCartId;

  Cart? _readCachedCart(int userId) {
    final raw = _localStorage.getCartJson(userId);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return CartDto.fromJson(decoded).toEntity();
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<void> _saveCartCache(Cart cart) {
    final json = jsonEncode(CartDto.fromEntity(cart).toJson());
    return _localStorage.saveCartJson(cart.userId, json);
  }
}
