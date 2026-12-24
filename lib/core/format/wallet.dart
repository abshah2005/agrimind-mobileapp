/// Wallet addresses (backend ADR-0023). The server sends EIP-55 checksum case; people may type
/// lower case. A wallet is never a user's identity: a farmer can be moved to a new one, so the
/// app identifies users by username and reads the current address from `GET /auth/me`.
abstract final class Wallet {
  /// Same address, whatever the letter case.
  static bool same(String? a, String? b) => a != null && b != null && a.toLowerCase() == b.toLowerCase();
}
