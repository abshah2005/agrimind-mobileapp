import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../auth/auth.dart';
import '../data/quota_repository.dart';
import '../models/ledger_record.dart';
import '../models/season_quota.dart';

/// The signed-in farmer's season quota. Null for accounts without a wallet (government).
final myQuotaProvider = FutureProvider.autoDispose<SeasonQuota?>((ref) async {
  final address = ref.watch(currentUserProvider)?.farmerAddress;
  if (address == null) return null;
  return (await ref.watch(quotaRepositoryProvider).forFarmer(address)).getOrThrow();
});

/// The farmer's ledger records, newest first.
final ledgerActivityProvider = FutureProvider.autoDispose<List<LedgerRecord>>((ref) async {
  ref.watch(currentUserProvider);
  return (await ref.watch(quotaRepositoryProvider).activity()).getOrThrow();
});
