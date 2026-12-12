import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/time/day_key.dart';
import '../../../core/ui/ui.dart';

/// Home tab: "Your farm today" (design: M-Home).
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return AppScreen(
      title: 'Your farm today',
      subtitle: today.longLabel,
      body: const MessageState(
        icon: AppIcons.home,
        title: 'Coming soon',
        message: 'Today\'s tasks, field readings, price and quota arrive in the next phase.',
      ),
    );
  }
}
