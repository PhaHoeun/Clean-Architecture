import 'dart:convert';

import 'package:dio/dio.dart';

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

    try {
      final remoteCart = await _remoteDataSource.getUserCart(userId);
      final cart = remoteCart?.toEntity() ?? Cart.empty(userId);
      await _saveCartCache(cart);
      return cart;
    } on DioException catch (error) {
      throw mapDioError(error);
    }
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
        await _remoteDataSource.deleteCart(cartId);
      } on DioException catch (error) {
        if (error.response?.statusCode != 404) {
          throw mapDioError(error);
        }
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

    int? syncedId = currentId;

    try {
      if (currentId != null && _existsOnServer(currentId)) {
        final dto = await _remoteDataSource.updateCart(
          cartId: currentId,
          products: payload,
        );
        syncedId = dto.id ?? currentId;
      } else {
        final dto = await _remoteDataSource.addCart(
          userId: userId,
          products: payload,
        );
        syncedId = dto.id ?? currentId;
      }
    } on DioException catch (error) {
      if (error.response?.statusCode == 404 && currentId != null) {
        try {
          final dto = await _remoteDataSource.addCart(
            userId: userId,
            products: payload,
          );
          syncedId = dto.id ?? currentId;
        } on DioException catch (retryError) {
          throw mapDioError(retryError);
        }
      } else {
        throw mapDioError(error);
      }
    }

    final updated = Cart.fromItems(id: syncedId, userId: userId, items: items);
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
