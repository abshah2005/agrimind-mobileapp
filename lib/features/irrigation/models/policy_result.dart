import 'package:flutter/foundation.dart';

enum PolicyKind {
  model,
  rule,
  fixed,
  other;

  /// The backend names policies in prose ("LSTM policy", "Expert rule", "Fixed 30 mm / 5 days").
  static PolicyKind of(String policy) {
    final p = policy.toLowerCase();
    if (p.startsWith('fixed')) return PolicyKind.fixed;
    if (p.startsWith('lstm')) return PolicyKind.model;
    if (p.contains('rule') || p.contains('expert')) return PolicyKind.rule;
    return PolicyKind.other;
  }
}

/// One row of the irrigation policy comparison: a simulated season under each policy.
@immutable
class PolicyResult {
  const PolicyResult({
    required this.policy,
    required this.waterMm,
    required this.stressDays,
    required this.wastedMm,
    required this.savingPct,
  });

  final String policy;
  final double waterMm;
  final double stressDays;
  final double wastedMm;

  /// Water saved compared with the fixed schedule, %.
  final double savingPct;

  PolicyKind get kind => PolicyKind.of(policy);

  String get displayName => switch (kind) {
        PolicyKind.model => 'LSTM model',
        PolicyKind.rule => 'Expert rule',
        PolicyKind.fixed => 'Fixed schedule',
        PolicyKind.other => policy,
      };

  /// Whether the advice [method] ("lstm" / "rule") is this policy.
  bool isInUse(String method) =>
      (method == 'lstm' && kind == PolicyKind.model) || (method == 'rule' && kind == PolicyKind.rule);
}
