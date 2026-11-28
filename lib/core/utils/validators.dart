/// Reusable form field validators across features.
abstract final class AppValidators {
  static String? required(String? value, {String fieldName = 'This field'}) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? minLength(
    String? value,
    int min, {
    String fieldName = 'This field',
  }) {
    final req = required(value, fieldName: fieldName);
    if (req != null) return req;
    if (value!.length < min) {
      return '$fieldName must be at least $min characters';
    }
    return null;
  }

  static String? email(String? value) {
    final req = required(value, fieldName: 'Email');
    if (req != null) return req;
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!regex.hasMatch(value!.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }
}
