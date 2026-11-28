import '../entities/auth_user.dart';

/// Contract for authentication operations.
///
/// Presentation depends only on this interface, never on Dio or DTOs.
abstract interface class AuthRepository {
  Future<AuthUser?> restoreSession();

  Future<AuthUser> login({
    required String username,
    required String password,
  });

  Future<void> logout();
}
