import 'package:agrimind/core/format/wallet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('addresses compare whatever the letter case', () {
    const checksum = '0x70997970C51812dc3A010C7d01b50e0d17dc79C8';
    expect(Wallet.same(checksum, checksum.toLowerCase()), isTrue);
    expect(Wallet.same(checksum, '0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC'), isFalse);
    expect(Wallet.same(checksum, null), isFalse);
  });
}
