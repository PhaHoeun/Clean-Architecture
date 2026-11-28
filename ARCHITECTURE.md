# Pragmatic Flutter Clean Architecture with Riverpod & Freezed

A **fast, readable, scalable Clean Architecture** built with **Riverpod 3**, **Freezed**, **Dio**, **GoRouter**, **FlutterSecureStorage**, and **DummyJSON** (`https://dummyjson.com`) for **Auth**, **Products**, and **Cart**.

---

## Folder Structure

```text
config/
├── dev.json                           # Development flags (--dart-define-from-file)
├── uat.json                           # UAT flags
└── prod.json                          # Production flags
assets/
└── images/                            # Bundled app assets
lib/
├── main.dart                          # Bootstrap + ProviderObserver + ProviderScope
├── app.dart                           # MaterialApp.router + AppTheme + dev/uat banner
├── core/
│   ├── config/app_config.dart         # AppEnvironment & AppConfig (dev / uat / prod)
│   ├── constants/app_assets.dart      # Typed asset path constants
│   ├── error/app_failure.dart         # Sealed AppFailure hierarchy
│   ├── logging/app_provider_observer.dart
│   ├── network/
│   │   ├── api_client.dart            # Dio + Bearer token & 401 refresh interceptor
│   │   └── dio_error_mapper.dart      # DioException -> AppFailure
│   ├── router/
│   │   ├── app_router.dart            # All GoRouter routes & auth redirect in one place
│   │   └── app_routes.dart            # Centralized route path constants
│   ├── storage/
│   │   ├── local_storage.dart         # Non-sensitive cache (SharedPreferences)
│   │   └── secure_storage.dart        # Encrypted tokens (FlutterSecureStorage)
│   ├── theme/
│   │   ├── app_colors.dart            # Palette + AppSemanticColors ThemeExtension
│   │   └── app_theme.dart             # Light & Dark Material 3 ThemeData
│   └── widgets/async_value_view.dart
└── features/
    ├── auth/                          # domain/, data/, presentation/
    ├── products/                      # domain/, data/, presentation/
    └── cart/                          # domain/ (incl. CheckoutCartUseCase), data/, presentation/
```

---

## Key Design Decisions

1. **Direct Riverpod DI (No extra `di/` or `contracts/` indirection):**
   - Riverpod handles both state and dependency injection directly via `Provider` and `AsyncNotifierProvider`.
2. **Freezed + `json_serializable`:**
   - Entities, DTOs, and controller states use `@freezed` for immutable `copyWith`, value equality, `toString`, and JSON serialization.
   - Regenerate models after editing `@freezed` files with:
     ```bash
     dart run build_runner build
     ```
3. **Selective UseCases:**
   - Simple CRUD calls repositories directly; multi-step business logic (like `CheckoutCartUseCase`) lives in `domain/usecases/`.
4. **Centralized Routing:**
   - All routes live together in [app_router.dart](file:///Users/daro/Workspace/clean_architecture/lib/core/router/app_router.dart) and path constants in [app_routes.dart](file:///Users/daro/Workspace/clean_architecture/lib/core/router/app_routes.dart) so every screen is easy to find in one place.
