import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/request_guard.dart';
import '../../../core/error/result.dart';
import '../../../core/network/dio_provider.dart';
import '../../../core/network/json.dart';
import '../models/ledger_record.dart';
import '../models/season_quota.dart';
import 'dto/quota_dto.dart';
import 'mappers/quota_mapper.dart';

class QuotaRepository {
  QuotaRepository(this._dio);

  final Dio _dio;

  /// Read from the blockchain ledger by the backend. Fails with a 503 when the ledger is not
  /// configured or unreachable; callers show that as "quota unavailable", not as a crash.
  Future<Result<SeasonQuota>> forFarmer(String farmerAddress) => guardRequest(() async {
        final res = await _dio.get<Object?>('/quota/$farmerAddress');
        return QuotaDto.fromJson(asJson(res.data)).toModel();
      });

  /// Ledger transactions this backend sent; a farmer sees only their own. Newest first.
  Future<Result<List<LedgerRecord>>> activity({int limit = 100}) => guardRequest(() async {
        final res = await _dio.get<Object?>('/activity', queryParameters: {'limit': limit});
        return [
          for (final r in asJson(res.data).objList('items'))
            LedgerRecord(
              kind: LedgerKind.parse(r.str('kind')),
              time: r.dateTime('time'),
              detail: r.strOrNull('detail') ?? '',
              txHash: r.str('tx_hash'),
              explorerLink: r.strOrNull('explorer_link'),
            ),
        ];
      });
}

final quotaRepositoryProvider = Provider<QuotaRepository>((ref) => QuotaRepository(ref.watch(dioProvider)));
