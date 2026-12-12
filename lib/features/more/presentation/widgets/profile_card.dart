import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';

/// Avatar with initials, name and a detail line (wallet address or username).
class ProfileCard extends StatelessWidget {
  const ProfileCard({super.key, required this.name, required this.initials, required this.detail});

  final String name;
  final String initials;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: context.colors.brandSubtle, shape: BoxShape.circle),
              child: Text(initials, style: context.type.bodyStrong.copyWith(color: context.colors.brandText)),
            ),
          ),
          SizedBox(width: context.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.type.cardTitle),
                SizedBox(height: context.space.s1 / 2),
                Text(detail, style: context.type.mono.copyWith(color: context.colors.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
