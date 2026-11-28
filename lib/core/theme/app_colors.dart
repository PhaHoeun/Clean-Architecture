import 'package:material_ui/material_ui.dart';

/// Core brand and semantic color palette for the app.
abstract final class AppColors {
  static const Color primary = Color(0xFF0F766E);
  static const Color secondary = Color(0xFF0284C7);
  static const Color tertiary = Color(0xFFF59E0B);

  static const Color lightBackground = Color(0xFFF8FAFC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF1F5F9);

  static const Color darkBackground = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkSurfaceVariant = Color(0xFF1E293B);

  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFD97706);
  static const Color error = Color(0xFFDC2626);
  static const Color ratingStar = Color(0xFFF59E0B);
}

/// Custom semantic colors attached to [ThemeData.extensions].
@immutable
class AppSemanticColors extends ThemeExtension<AppSemanticColors> {
  const AppSemanticColors({
    required this.success,
    required this.warning,
    required this.ratingStar,
    required this.discountBadge,
  });

  final Color success;
  final Color warning;
  final Color ratingStar;
  final Color discountBadge;

  static const light = AppSemanticColors(
    success: AppColors.success,
    warning: AppColors.warning,
    ratingStar: AppColors.ratingStar,
    discountBadge: AppColors.error,
  );

  static const dark = AppSemanticColors(
    success: Color(0xFF4ADE80),
    warning: Color(0xFFFBBF24),
    ratingStar: Color(0xFFFBBF24),
    discountBadge: Color(0xFFF87171),
  );

  @override
  AppSemanticColors copyWith({
    Color? success,
    Color? warning,
    Color? ratingStar,
    Color? discountBadge,
  }) {
    return AppSemanticColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      ratingStar: ratingStar ?? this.ratingStar,
      discountBadge: discountBadge ?? this.discountBadge,
    );
  }

  @override
  AppSemanticColors lerp(
    covariant ThemeExtension<AppSemanticColors>? other,
    double t,
  ) {
    if (other is! AppSemanticColors) return this;
    return AppSemanticColors(
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      ratingStar: Color.lerp(ratingStar, other.ratingStar, t) ?? ratingStar,
      discountBadge:
          Color.lerp(discountBadge, other.discountBadge, t) ?? discountBadge,
    );
  }
}

extension AppThemeColorsX on BuildContext {
  AppSemanticColors get appColors =>
      Theme.of(this).extension<AppSemanticColors>() ?? AppSemanticColors.light;
}
