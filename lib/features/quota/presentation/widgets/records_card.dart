import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../models/ledger_record.dart';

enum RecordFilter { all, water, quota }

/// "Chain records" (design: M-Quota): the farmer's ledger transactions with a filter and a
/// link to the block explorer where there is one.
class RecordsCard extends StatefulWidget {
  const RecordsCard({super.key, required this.records, required this.onOpen, this.shown = 5});

  final List<LedgerRecord> records;
  final ValueChanged<String> onOpen;
  final int shown;

  @override
  State<RecordsCard> createState() => _RecordsCardState();
}

class _RecordsCardState extends State<RecordsCard> {
  RecordFilter _filter = RecordFilter.all;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final filtered = [
      for (final r in widget.records)
        if (switch (_filter) {
          RecordFilter.all => true,
          RecordFilter.water => r.kind == LedgerKind.water,
          RecordFilter.quota => r.kind == LedgerKind.quota || r.kind == LedgerKind.register,
        })
          r,
    ];
    final rows = _all ? filtered : filtered.take(widget.shown).toList();
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s3 + 2, context.space.s4, context.space.s2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardHeader(title: 'Chain records', subtitle: "Public and can't be changed later"),
                SizedBox(height: context.space.s3),
                AppSegmented<RecordFilter>(
                  semanticLabel: 'Show records',
                  segments: const [
                    (RecordFilter.all, 'All'),
                    (RecordFilter.water, 'Water'),
                    (RecordFilter.quota, 'Quota')
                  ],
                  selected: _filter,
                  onChanged: (f) => setState(() => _filter = f),
                ),
              ],
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s2, context.space.s4, context.space.s4),
              child: Text('No records yet.', style: context.type.bodySm),
            ),
          for (final r in rows) _RecordRow(record: r, onOpen: widget.onOpen),
          if (filtered.length > widget.shown)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: context.space.s2),
              child: TextButton(
                onPressed: () => setState(() => _all = !_all),
                child: Text(_all ? 'Show fewer' : 'Show all ${filtered.length} records'),
              ),
            ),
          SizedBox(height: context.space.s2),
        ],
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({required this.record, required this.onOpen});

  final LedgerRecord record;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final link = record.explorerLink;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.kind.title, style: context.type.bodyStrong),
                Text(
                  '${PkTime.dayTime(record.time)} · ${record.detail}',
                  style: context.type.bodySm.copyWith(color: context.colors.textTertiary),
                ),
              ],
            ),
          ),
          SizedBox(width: context.space.s2),
          if (link != null)
            TextButton.icon(
              onPressed: () => onOpen(link),
              iconAlignment: IconAlignment.end,
              icon: Icon(AppIcons.external, size: context.shape.iconSm),
              label: const Text('View tx'),
            )
          else
            Text(record.shortHash, style: context.type.mono),
        ],
      ),
    );
  }
}
