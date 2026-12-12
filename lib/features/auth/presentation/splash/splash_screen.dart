import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';

/// Shown while the saved session is restored (design: M-Splash). The router leaves it as
/// soon as the session is known; it never navigates itself.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandMark(size: 72),
                  SizedBox(height: context.space.s4),
                  Text('AgriMind', style: context.type.display),
                  SizedBox(height: context.space.s1),
                  Text('Water, pumps and prices for your fields',
                      style: context.type.body.copyWith(color: context.colors.textSecondary)),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: context.space.s12,
              child: Column(
                children: [
                  SizedBox(
                    width: 120,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(context.shape.radiusXs),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        semanticsLabel: 'Loading',
                        value: context.prefersReducedMotion ? 0.45 : null,
                      ),
                    ),
                  ),
                  SizedBox(height: context.space.s3),
                  Text('University of South Asia, Lahore',
                      style: context.type.caption.copyWith(color: context.colors.textTertiary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
