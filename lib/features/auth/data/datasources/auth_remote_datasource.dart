import 'package:dio/dio.dart';

import '../models/auth_user_dto.dart';

class AuthRemoteDataSource {
  const AuthRemoteDataSource(this._dio);

  final Dio _dio;

  Future<AuthUserDto> login({
    required String username,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {
        'username': username,
        'password': password,
        'expiresInMins': 30,
      },
    );

    return AuthUserDto.fromJson(response.data!);
  }

  Future<AuthUserDto> getCurrentUser() async {
    final response = await _dio.get<Map<String, dynamic>>('/auth/me');
    return AuthUserDto.fromJson(response.data!);
  }
}
