import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/tokens.dart';
import '../../../core/format/fmt.dart';
import '../../../core/ui/ui.dart';
import '../../../core/validation/validators.dart';
import '../../fields/fields.dart';
import '../../pump/pump.dart';
import '../application/quota_check.dart';
import '../application/quota_providers.dart';
import '../models/ledger_record.dart';
import '../models/season_quota.dart';
import 'widgets/records_card.dart';
import 'widgets/usage_card.dart';

/// My quota (design: M-Quota): the season's water and fertilizer left, a calculator for a
/// planned use, and the farmer's records on the quota ledger.
class MyQuotaScreen extends ConsumerWidget {
  const MyQuotaScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(myQuotaProvider);
    ref.invalidate(ledgerActivityProvider);
    await ref.read(myQuotaProvider.future).then((_) {}, onError: (Object _) {});
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quota = ref.watch(myQuotaProvider);
    final label = quota.value?.seasonLabel;
    return AppScreen(
      title: 'My quota',
      subtitle: label == null || label.isEmpty ? null : label,
      showBack: true,
      onRefresh: () => _refresh(ref),
      body: switch (quota) {
        AsyncValue(hasValue: true, value: null) => const EmptyState(
            icon: AppIcons.quota,
            title: 'No quota account',
            message: 'Only farmer accounts have a water and fertilizer quota.',
          ),
        AsyncValue(:final SeasonQuota value) when !value.isSet => const EmptyState(
            icon: AppIcons.quota,
            title: 'No quota set yet',
            message: 'The agriculture department sets each farmer\'s quota for the season.',
          ),
        AsyncValue(:final SeasonQuota value) => _QuotaBody(quota: value),
        AsyncError(:final error) => ErrorState(error: error, onRetry: () => ref.invalidate(myQuotaProvider)),
        _ => const SkeletonList(count: 3),
      },
    );
  }
}

class _QuotaBody extends ConsumerWidget {
  const _QuotaBody({required this.quota});

  final SeasonQuota quota;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final field = ref.watch(selectedFieldProvider).value;
    final events = field == null ? null : ref.watch(fieldEventsProvider(field.id)).value;
    final runs = [
      for (final e in events ?? const <FieldEvent>[])
        if (e.kind == 'stop' && e.litres != null) e.litres!
    ];
    final more = waterings(quota.water.remaining, runs);
    final records = ref.watch(ledgerActivityProvider);

    return CardStack(
      children: [
        UsageCard(
          title: 'Water left',
          usage: quota.water,
          unit: 'L',
          color: context.colors.chart1,
          note: more == null ? null : 'About $more more ${more == 1 ? 'watering' : 'waterings'} at your average',
        ),
        UsageCard(title: 'Fertilizer left', usage: quota.fertilizer, unit: 'kg', color: context.colors.chart3),
        _CheckAmountCard(quota: quota, field: field),
        switch (records) {
          AsyncValue(:final List<LedgerRecord> value) => RecordsCard(
              records: value,
              onOpen: (url) => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
            ),
          AsyncError() => const SizedBox.shrink(),
          _ => SkeletonBox(height: 200, radius: context.shape.radiusLg),
        },
      ],
    );
  }
}

class _CheckAmountCard extends ConsumerStatefulWidget {
  const _CheckAmountCard({required this.quota, required this.field});

  final SeasonQuota quota;
  final Field? field;

  @override
  ConsumerState<_CheckAmountCard> createState() => _CheckAmountCardState();
}

class _CheckAmountCardState extends ConsumerState<_CheckAmountCard> {
  bool _water = true;
  final _amount = TextEditingController(text: '50,000');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final raw = int.tryParse(_amount.text.replaceAll(',', '').trim());
    final usage = _water ? widget.quota.water : widget.quota.fertilizer;
    final unit = _water ? 'L' : 'kg';
    final check = raw == null || raw <= 0 ? null : checkAmount(usage, raw);
    final field = widget.field;
    final lpm = field == null ? null : ref.watch(pumpStatusProvider(field.id)).value?.litresPerMinute;

    String? waterDetail() {
      if (!_water || raw == null || field == null) return null;
      final mm = litresToMm(raw, field.areaAcre);
      final pumping = lpm == null || lpm <= 0 ? null : Duration(minutes: (raw / lpm).round());
      return '≈ ${Fmt.decimal(mm)} mm on ${field.name}${pumping == null ? '' : ' · ${Fmt.duration(pumping)} of pumping'}';
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: 'Check an amount',
            subtitle: 'See if your quota covers it',
            trailing: AppSegmented<bool>(
              semanticLabel: 'Quota to check',
              segments: const [(true, 'Water'), (false, 'Fertilizer')],
              selected: _water,
              onChanged: (w) => setState(() {
                _water = w;
                _amount.text = w ? '50,000' : '50';
              }),
            ),
          ),
          SizedBox(height: context.space.s4),
          AppField(
            label: _water ? 'Water you plan to use' : 'Fertilizer you plan to use',
            controller: _amount,
            keyboardType: TextInputType.number,
            suffixText: unit,
            validator: Validators.amount,
            onChanged: (_) => setState(() {}),
          ),
          SizedBox(height: context.space.s3),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: EdgeInsets.all(context.space.s3),
              decoration: BoxDecoration(color: context.colors.subtle, borderRadius: context.shape.controlRadius),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: context.space.s1 + 2),
                    child: StatusDot(tone: check == null ? Tone.neutral : (check.fits ? Tone.success : Tone.danger)),
                  ),
                  SizedBox(width: context.space.s2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          check == null
                              ? 'Enter an amount'
                              : check.fits
                                  ? 'Within quota'
                                  : 'Over quota by ${Fmt.grouped(check.overBy)} $unit',
                          style: context.type.bodyStrong,
                        ),
                        if (check != null)
                          Text(
                            check.fits
                                ? 'Leaves ${Fmt.grouped(check.leftAfter)} $unit (${Fmt.decimal(check.leftPercent, places: 0)}%)'
                                : 'Only ${Fmt.grouped(usage.remaining)} $unit left this season',
                            style: context.type.bodySm,
                          ),
                        if (check != null && waterDetail() != null)
                          Text(waterDetail()!, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
