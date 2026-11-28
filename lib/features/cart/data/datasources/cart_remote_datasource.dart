import 'package:dio/dio.dart';

import '../models/cart_dto.dart';

class CartRemoteDataSource {
  const CartRemoteDataSource(this._dio);

  final Dio _dio;

  Future<CartDto?> getUserCart(int userId) async {
    final response =
        await _dio.get<Map<String, dynamic>>('/carts/user/$userId');
    final carts = response.data?['carts'] as List<dynamic>? ?? const [];
    if (carts.isEmpty) return null;
    final first = carts.first;
    if (first is Map<String, dynamic>) {
      return CartDto.fromJson(first);
    }
    return null;
  }

  Future<CartDto> addCart({
    required int userId,
    required List<Map<String, dynamic>> products,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/carts/add',
      data: {
        'userId': userId,
        'products': products,
      },
    );
    return CartDto.fromJson(response.data!);
  }

  Future<CartDto> updateCart({
    required int cartId,
    required List<Map<String, dynamic>> products,
  }) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/carts/$cartId',
      data: {
        'merge': false,
        'products': products,
      },
    );
    return CartDto.fromJson(response.data!);
  }

  Future<void> deleteCart(int cartId) async {
    await _dio.delete<Map<String, dynamic>>('/carts/$cartId');
  }
}
