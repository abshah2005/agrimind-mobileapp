import 'package:agrimind/core/validation/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('username', () {
    test('required', () {
      expect(Validators.username(null), isNotNull);
      expect(Validators.username('   '), isNotNull);
    });
    test('valid', () => expect(Validators.username('ali.raza'), isNull));
    test('too long', () => expect(Validators.username('a' * 65), isNotNull));
  });

  group('password', () {
    test('required', () => expect(Validators.password(''), isNotNull));
    test('any non-empty value is accepted at sign-in', () => expect(Validators.password('x'), isNull));
  });

  group('newPassword', () {
    test('at least 8 characters', () {
      expect(Validators.newPassword('1234567'), isNotNull);
      expect(Validators.newPassword('12345678'), isNull);
    });
    test('different from the current one', () {
      expect(Validators.newPassword('samesame1', current: 'samesame1'), isNotNull);
    });
    test('at most 256 characters', () => expect(Validators.newPassword('a' * 257), isNotNull));
  });

  group('confirmPassword', () {
    test('must match', () {
      expect(Validators.confirmPassword('abcdefgh', 'abcdefgi'), isNotNull);
      expect(Validators.confirmPassword('abcdefgh', 'abcdefgh'), isNull);
    });
    test('required', () => expect(Validators.confirmPassword('', 'abcdefgh'), isNotNull));
  });
}
