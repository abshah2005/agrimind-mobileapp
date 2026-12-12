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

  group('field details', () {
    test('name', () {
      expect(Validators.fieldName(' '), isNotNull);
      expect(Validators.fieldName('a' * 81), isNotNull);
      expect(Validators.fieldName('Canal plot'), isNull);
    });
    test('area', () {
      expect(Validators.areaAcre('abc'), isNotNull);
      expect(Validators.areaAcre('0'), isNotNull);
      expect(Validators.areaAcre('1001'), isNotNull);
      expect(Validators.areaAcre('2.5'), isNull);
    });
    test('location: both or neither, inside Pakistan', () {
      expect(Validators.latitude('', ''), isNull);
      expect(Validators.latitude('31.45', ''), isNull);
      expect(Validators.longitude('', '31.45'), isNotNull);
      expect(Validators.latitude('51.5', '74.2'), contains('Pakistan'));
      expect(Validators.longitude('74.2', '31.45'), isNull);
    });
    test('amount', () {
      expect(Validators.amount('50,000'), isNull);
      expect(Validators.amount('0'), isNotNull);
      expect(Validators.amount('x'), isNotNull);
    });
  });
}
