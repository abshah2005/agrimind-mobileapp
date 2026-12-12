import 'package:agrimind/core/format/fmt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('grouped', () {
    expect(Fmt.grouped(0), '0');
    expect(Fmt.grouped(950), '950');
    expect(Fmt.grouped(9250), '9,250');
    expect(Fmt.grouped(6920000), '6,920,000');
    expect(Fmt.grouped(-1234), '-1,234');
    expect(Fmt.grouped(1234.6), '1,235');
  });

  test('decimal drops trailing zeros', () {
    expect(Fmt.decimal(23), '23');
    expect(Fmt.decimal(23.04), '23');
    expect(Fmt.decimal(1.34), '1.3');
    expect(Fmt.decimal(40.0), '40');
    expect(Fmt.decimal(2.5, places: 2), '2.5');
  });

  test('litres', () {
    expect(Fmt.litres(6920000), '6.92M L');
    expect(Fmt.litres(7000000), '7M L');
    expect(Fmt.litres(12500), '12,500 L');
  });

  test('rupees', () => expect(Fmt.rupees(9250), 'Rs 9,250'));
}
