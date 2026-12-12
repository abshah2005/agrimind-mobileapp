import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../application/pump_history.dart';

/// "Pump history": the latest five rows, "View all" expands (design: M-Pump).
class PumpHistoryCard extends StatefulWidget {
  const PumpHistoryCard({super.key, required this.rows, this.shown = 5});

  final List<HistoryRow> rows;
  final int shown;

  @override
  State<PumpHistoryCard> createState() => _PumpHistoryCardState();
}

class _PumpHistoryCardState extends State<PumpHistoryCard> {
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final rows = _all ? widget.rows : widget.rows.take(widget.shown).toList();
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s3, context.space.s3, context.space.s1),
            child: CardHeader(
              title: 'Pump history',
              trailing: widget.rows.length > widget.shown
                  ? TextAction(
                      label: _all ? 'Show less' : 'View all', icon: null, onTap: () => setState(() => _all = !_all))
                  : null,
            ),
          ),
          if (rows.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s2, context.space.s4, context.space.s4),
              child: Text('No pump activity yet.', style: context.type.bodySm),
            ),
          for (final r in rows) _HistoryTile(row: r),
          SizedBox(height: context.space.s2),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.row});

  final HistoryRow row;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: EdgeInsets.only(top: context.space.s1 + 2), child: StatusDot(tone: row.tone, small: true)),
          SizedBox(width: context.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.title, style: context.type.body),
                Text(row.subtitle, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
              ],
            ),
          ),
          if (row.litres != null || row.ledgerLabel != null) ...[
            SizedBox(width: context.space.s2),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (row.litres != null) Text(row.litres!, style: context.type.bodyStrong),
                if (row.ledgerLabel != null) StatusText(label: row.ledgerLabel!, tone: row.ledgerTone ?? Tone.neutral),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
