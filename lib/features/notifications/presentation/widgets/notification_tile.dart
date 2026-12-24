import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../models/app_notification.dart';

Tone noticeTone(NoticeSeverity s) => switch (s) {
      NoticeSeverity.good => Tone.success,
      NoticeSeverity.info => Tone.info,
      NoticeSeverity.warn => Tone.warning,
      NoticeSeverity.bad => Tone.danger,
    };

/// "16:59" today, "Yesterday", else "10 Dec" (Pakistan time).
String noticeTime(DateTime at, DayKey today) {
  final day = DayKey.ofInstant(at);
  if (day == today) return PkTime.hm(at);
  if (day == today.addDays(-1)) return 'Yesterday';
  return day.shortLabel;
}

/// One inbox row (design: M-Notifs): severity dot, title (bold while unread), time, body.
/// Texts are shown as the server sent them; Urdu script reads right to left.
class NotificationTile extends StatelessWidget {
  const NotificationTile(
      {super.key, required this.notice, required this.today, required this.rtl, required this.onTap});

  final AppNotification notice;
  final DayKey today;
  final bool rtl;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unread = !notice.isRead;
    final title = unread ? context.type.bodyStrong.copyWith(fontWeight: FontWeight.w600) : context.type.body;
    final direction = rtl ? TextDirection.rtl : TextDirection.ltr;
    return Semantics(
      button: true,
      label: '${unread ? 'Unread. ' : ''}${notice.title}. ${notice.body}. ${noticeTime(notice.createdAt, today)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Container(
          color: unread ? c.subtle.withValues(alpha: 0.5) : null,
          padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s3 + 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: context.space.s1 + 2),
                child: StatusDot(tone: noticeTone(notice.severity)),
              ),
              SizedBox(width: context.space.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(notice.title, style: title, textDirection: direction)),
                        SizedBox(width: context.space.s2),
                        Text(
                          noticeTime(notice.createdAt, today),
                          style: context.type.caption.copyWith(color: c.textTertiary),
                        ),
                      ],
                    ),
                    if (notice.body.isNotEmpty) ...[
                      SizedBox(height: context.space.s1 / 2),
                      Text(notice.body, style: context.type.bodySm, textDirection: direction),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
