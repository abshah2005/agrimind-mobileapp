import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/design/tokens.dart';
import '../core/error/app_exception.dart';
import '../core/ui/ui.dart';

/// Shown instead of the whole app once the backend answers `426 APP_UPDATE_REQUIRED`: this build
/// is older than the server accepts. The only way on is a newer build.
class UpdateRequiredScreen extends StatelessWidget {
  const UpdateRequiredScreen({super.key, required this.reason});

  final UpdateRequiredException reason;

  /// Where to get the app when the backend gives no link.
  static const String fallbackUrl = 'https://play.google.com/store/apps/details?id=com.agrimind.mobile';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.space;
    final url = reason.updateUrl ?? fallbackUrl;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(s.s6, s.s12, s.s6, s.s5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(alignment: Alignment.centerLeft, child: BrandMark()),
              SizedBox(height: s.s8),
              Text('Update AgriMind', style: context.type.pageTitle.copyWith(fontSize: 26)),
              SizedBox(height: s.s2),
              Text(
                reason.minimumVersion == null
                    ? 'This version of the app is too old to work with AgriMind any more.'
                    : 'This version of the app is too old. Version ${reason.minimumVersion} or later is needed.',
                style: context.type.body.copyWith(color: c.textSecondary, fontSize: 15),
              ),
              SizedBox(height: s.s2),
              Text(
                reason.messageUr ?? 'App purani ho gayi hai. Barah-e-karam app update karein.',
                style: context.type.bodySm.copyWith(color: c.textTertiary),
              ),
              SizedBox(height: s.s4),
              Text(
                'Your fields, history and quota are safe on the server; nothing is lost by updating.',
                style: context.type.bodySm,
              ),
              const Spacer(),
              AppButton(
                label: 'Update the app',
                icon: AppIcons.external,
                size: AppButtonSize.large,
                expand: true,
                onPressed: () => launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
