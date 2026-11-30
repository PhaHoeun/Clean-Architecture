import 'package:clean_architecture/core/utils/formatters.dart';
import 'package:clean_architecture/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('required returns error on blank input and null on valid input', () {
      expect(
        AppValidators.required('   ', fieldName: 'Username'),
        'Username is required',
      );
      expect(AppValidators.required('emilys', fieldName: 'Username'), isNull);
    });

    test('email validates format', () {
      expect(AppValidators.email('invalid'), 'Enter a valid email address');
      expect(AppValidators.email('user@example.com'), isNull);
    });
  });

  group('AppFormatters', () {
    test('currency formats USD amounts cleanly', () {
      expect(AppFormatters.currency(12.5), r'$12.50');
      expect(AppFormatters.currency(1250), r'$1,250.00');
    });

    test('discountPercent rounds percentage', () {
      expect(AppFormatters.discountPercent(7.6), '-8%');
    });
  });
}
