import 'package:flutter/material.dart';

import '../design/tokens.dart';
import '../error/app_exception.dart';
import 'app_button.dart';
import 'app_icons.dart';

/// Cross-fades between loading / empty / error / data so a screen never jumps.
/// [stateKey] names the state; the child changes only animate when it changes.
class AsyncStateSwitcher extends StatelessWidget {
  const AsyncStateSwitcher({super.key, required this.stateKey, required this.child});

  final String stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: context.motion.standard,
        switchInCurve: context.motion.enter,
        switchOutCurve: context.motion.exit,
        layoutBuilder: (current, previous) => Stack(
          alignment: Alignment.topCenter,
          children: [...previous, if (current != null) current],
        ),
        child: KeyedSubtree(key: ValueKey(stateKey), child: child),
      );
}

/// Centered icon, title, message and optional action.
class MessageState extends StatelessWidget {
  const MessageState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.space.s8, horizontal: context.space.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: context.shape.minTapTarget,
            height: context.shape.minTapTarget,
            decoration: BoxDecoration(color: context.colors.subtle, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor ?? context.colors.textSecondary, size: context.shape.iconMd + 4),
          ),
          SizedBox(height: context.space.s4),
          Text(title, style: context.type.sectionTitle, textAlign: TextAlign.center),
          if (message != null) ...[
            SizedBox(height: context.space.s2),
            Text(message!,
                style: context.type.body.copyWith(color: context.colors.textSecondary), textAlign: TextAlign.center),
          ],
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: context.space.s6),
            AppButton(label: actionLabel!, onPressed: onAction, variant: AppButtonVariant.secondary),
          ],
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(
      {super.key, required this.title, this.message, this.icon = AppIcons.empty, this.actionLabel, this.onAction});

  final String title;
  final String? message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) =>
      MessageState(icon: icon, title: title, message: message, actionLabel: actionLabel, onAction: onAction);
}

/// Shows only the safe AppException message (never raw errors or codes), with Try again.
class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (error) {
      NetworkException(:final message) => (AppIcons.offline, 'You are offline', message),
      AppException(:final message) => (AppIcons.error, 'Could not load this', message),
      _ => (AppIcons.error, 'Could not load this', 'Something went wrong. Try again.'),
    };
    return MessageState(
      icon: icon,
      iconColor: context.colors.textSecondary,
      title: title,
      message: message,
      actionLabel: onRetry == null ? null : 'Try again',
      onAction: onRetry,
    );
  }
}
