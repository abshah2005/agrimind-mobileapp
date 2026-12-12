import 'package:flutter/foundation.dart';

enum LedgerKind {
  water,
  fertilizer,
  register,
  quota;

  static LedgerKind parse(String raw) => switch (raw) {
        'water' => LedgerKind.water,
        'fertilizer' => LedgerKind.fertilizer,
        'register' => LedgerKind.register,
        _ => LedgerKind.quota,
      };

  String get title => switch (this) {
        LedgerKind.water => 'Water use',
        LedgerKind.fertilizer => 'Fertilizer use',
        LedgerKind.register => 'Registered',
        LedgerKind.quota => 'Quota set',
      };
}

/// A transaction on the quota ledger (public and permanent).
@immutable
class LedgerRecord {
  const LedgerRecord(
      {required this.kind, required this.time, required this.detail, required this.txHash, this.explorerLink});

  final LedgerKind kind;
  final DateTime time;

  /// Backend sentence, e.g. "404,686 L water use".
  final String detail;
  final String txHash;

  /// Block explorer page (public testnet only; null on the local chain).
  final String? explorerLink;

  String get shortHash =>
      txHash.length < 14 ? txHash : '${txHash.substring(0, 8)}…${txHash.substring(txHash.length - 4)}';
}
