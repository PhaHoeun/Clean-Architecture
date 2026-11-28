import 'dart:convert';

import 'package:dio/dio.dart';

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
  });

  final CartRemoteDataSource _remoteDataSource;
  final LocalStorage _localStorage;

  @override
  Future<Cart> getUserCart(int userId) async {
    final cached = _readCachedCart(userId);
    if (cached != null) return cached;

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
    final current = await getUserCart(userId);
    final items = [...current.items];
    final existingIndex =
        items.indexWhere((existing) => existing.productId == product.id);

    if (existingIndex >= 0) {
      final existing = items[existingIndex];
      items[existingIndex] =
          existing.withQuantity(existing.quantity + quantity);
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

    final current = await getUserCart(userId);
    final items = [
      for (final item in current.items)
        if (item.productId == productId)
          item.withQuantity(quantity)
        else
          item,
    ];

    return _syncCart(userId: userId, currentId: current.id, items: items);
  }

  @override
  Future<Cart> removeItem({
    required int userId,
    required int productId,
  }) async {
    final current = await getUserCart(userId);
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
    final current = await getUserCart(userId);
    final cartId = current.id;

    if (cartId != null && cartId <= 50) {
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
      if (currentId != null && currentId <= 50) {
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
