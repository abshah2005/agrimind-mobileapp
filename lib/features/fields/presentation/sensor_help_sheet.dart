import 'package:flutter/material.dart';

import '../../../core/design/tokens.dart';
import '../../../core/ui/ui.dart';

/// Steps to bring an offline sensor box back (Home, My field).
void showSensorHelpSheet(BuildContext context) {
  final steps = [
    'Check the sensor box has power: its light should be on.',
    'Make sure the Wi-Fi it uses is working near the field.',
    'Switch the box off, wait 10 seconds, and switch it on again.',
    'Still offline after 5 minutes? Call your agriculture office.',
  ];
  showAppSheet<void>(
    context: context,
    title: 'Reconnect the sensor',
    builder: (context) => Padding(
      padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Until it reconnects, AgriMind simulates readings so advice keeps working.',
            style: context.type.body.copyWith(color: context.colors.textSecondary),
          ),
          SizedBox(height: context.space.s4),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(bottom: context.space.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: context.colors.subtle, shape: BoxShape.circle),
                    child: Text('${i + 1}', style: context.type.label),
                  ),
                  SizedBox(width: context.space.s3),
                  Expanded(child: Text(steps[i], style: context.type.body)),
                ],
              ),
            ),
          SizedBox(height: context.space.s2),
          AppButton(
              label: 'Done',
              variant: AppButtonVariant.secondary,
              expand: true,
              onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    ),
  );
}
