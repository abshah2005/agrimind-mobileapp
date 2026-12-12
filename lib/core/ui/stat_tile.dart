import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'status.dart';
import 'tone.dart';

/// Small stat card from the home grid: label (+ status word), big number with unit, footnote.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.footnote,
    this.status,
    this.statusTone = Tone.neutral,
    this.valueTone,
  });

  final String label;
  final String value;
  final String? unit;
  final String? footnote;
  final String? status;
  final Tone statusTone;

  /// Colours the value itself ("Offline" in amber). Null = normal text colour.
  final Tone? valueTone;

  @override
  Widget build(BuildContext context) {
    final type = context.type;
    return Semantics(
      container: true,
      label: '$label: $value${unit ?? ''}${status == null ? '' : ', $status'}${footnote == null ? '' : '. $footnote'}',
      excludeSemantics: true,
      child: Container(
        padding: EdgeInsets.all(context.space.s3 + 2),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: context.shape.cardRadius,
          border: Border.all(color: context.colors.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: type.label.copyWith(color: context.colors.textTertiary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                ),
                if (status != null) StatusText(label: status!, tone: statusTone),
              ],
            ),
            SizedBox(height: context.space.s2),
            Text.rich(
              TextSpan(
                text: value,
                style: valueTone == null ? type.statMd : type.statMd.copyWith(color: valueTone!.colorsOf(context).fg),
                children: [
                  if (unit != null)
                    TextSpan(text: unit, style: type.statUnit.copyWith(color: context.colors.textTertiary))
                ],
              ),
              maxLines: 1,
            ),
            if (footnote != null) ...[
              SizedBox(height: context.space.s1),
              Text(footnote!, style: type.bodySm, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ],
        ),
      ),
    );
  }
}
