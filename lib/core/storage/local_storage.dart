import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main.dart` with the initialized [SharedPreferences] instance.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope.',
  );
});

final localStorageProvider = Provider<LocalStorage>((ref) {
  return LocalStorage(ref.watch(sharedPreferencesProvider));
});

/// Non-sensitive key-value storage wrapper (UI preferences, non-secret caches).
///
/// Sensitive credentials such as auth tokens live in [SecureStorage].
class LocalStorage {
  const LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _cartCachePrefix = 'cart_cache_user_';

  String? getCartJson(int userId) =>
      _prefs.getString('$_cartCachePrefix$userId');

  Future<void> saveCartJson(int userId, String json) {
    return _prefs.setString('$_cartCachePrefix$userId', json);
  }

  Future<void> clearCartJson(int userId) {
    return _prefs.remove('$_cartCachePrefix$userId');
  }
}
