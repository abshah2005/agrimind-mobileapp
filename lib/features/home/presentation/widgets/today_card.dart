import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../application/today_tasks.dart';

/// "To do today" (design: M-Home first card). Rows are separated by subtle dividers.
class TodayCard extends StatelessWidget {
  const TodayCard(
      {super.key, required this.tasks, required this.updatedLabel, required this.onAction, this.loading = false});

  final List<TodayTask> tasks;
  final String? updatedLabel;
  final ValueChanged<TodayAction> onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(space.s4, space.s3 + 2, space.s4, space.s2),
            child: Row(
              children: [
                Expanded(child: Semantics(header: true, child: Text('To do today', style: context.type.cardTitle))),
                if (updatedLabel != null)
                  Text(updatedLabel!, style: context.type.caption.copyWith(color: context.colors.textTertiary)),
              ],
            ),
          ),
          if (tasks.isEmpty && loading)
            Padding(
              padding: EdgeInsets.fromLTRB(space.s4, space.s2, space.s4, space.s4),
              child: const Column(children: [SkeletonBox(height: 18), SizedBox(height: 8), SkeletonBox(height: 32)]),
            )
          else if (tasks.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(space.s4, space.s1, space.s4, space.s4),
              child: Text('Nothing to do right now.', style: context.type.bodySm),
            ),
          for (var i = 0; i < tasks.length; i++) ...[
            Divider(height: 1, color: context.colors.borderSubtle),
            _TaskRow(task: tasks[i], onAction: onAction),
          ],
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.onAction});

  final TodayTask task;
  final ValueChanged<TodayAction> onAction;

  @override
  Widget build(BuildContext context) {
    final action = task.action;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s3 + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(padding: EdgeInsets.only(top: context.space.s1 + 2), child: StatusDot(tone: task.tone)),
          SizedBox(width: context.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(task.title, style: context.type.bodyStrong),
                SizedBox(height: context.space.s1 / 2),
                Text(task.detail, style: context.type.bodySm),
                if (action != null) ...[
                  SizedBox(height: context.space.s3),
                  switch (action) {
                    TodayAction.startIrrigation => AppButton(
                        label: 'Start irrigation',
                        icon: AppIcons.play,
                        size: AppButtonSize.small,
                        onPressed: () => onAction(action),
                      ),
                    TodayAction.seePrices => AppButton(
                        label: 'See prices',
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => onAction(action),
                      ),
                    TodayAction.sensorHelp => AppButton(
                        label: 'How to reconnect',
                        size: AppButtonSize.small,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => onAction(action),
                      ),
                  },
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
