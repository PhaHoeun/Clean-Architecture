import 'package:dio/dio.dart';

import '../../../../core/error/app_failure.dart';
import '../../../../core/network/dio_error_mapper.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required this._remoteDataSource,
    required this._secureStorage,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorage _secureStorage;

  @override
  Future<AuthUser?> restoreSession() async {
    final token = await _secureStorage.getAccessToken();
    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final dto = await _remoteDataSource.getCurrentUser();
      return dto.toEntity();
    } on DioException catch (error) {
      final failure = mapDioError(error);
      if (failure is AuthFailure) {
        await _secureStorage.clearTokens();
        return null;
      }
      throw failure;
    }
  }

  @override
  Future<AuthUser> login({
    required String username,
    required String password,
  }) async {
    try {
      final dto = await _remoteDataSource.login(
        username: username.trim(),
        password: password,
      );

      final accessToken = dto.accessToken;
      final refreshToken = dto.refreshToken;
      if (accessToken == null || refreshToken == null) {
        throw const AuthFailure('Missing authentication tokens from server.');
      }

      await _secureStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );

      return dto.toEntity();
    } on DioException catch (error) {
      throw mapDioError(error);
    }
  }

  @override
  Future<void> logout() async {
    await _secureStorage.clearTokens();
  }
}
