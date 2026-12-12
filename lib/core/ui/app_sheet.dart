import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'app_icons.dart';

/// Bottom sheet used for every picker and confirmation (the design never uses dropdown
/// menus or AlertDialogs). Drag handle, rounded top, safe-area aware.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required String title,
  String? trailingLabel,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: context.space.s4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(context.space.s5, 0, context.space.s5, context.space.s2),
              child: Row(
                children: [
                  Expanded(child: Semantics(header: true, child: Text(title, style: context.type.sectionTitle))),
                  if (trailingLabel != null)
                    Text(trailingLabel, style: context.type.caption.copyWith(color: context.colors.textTertiary)),
                ],
              ),
            ),
            Flexible(child: SingleChildScrollView(child: builder(context))),
          ],
        ),
      ),
    ),
  );
}

/// A 64 dp option row in a picker sheet, with a check on the selected one.
class SheetOption extends StatelessWidget {
  const SheetOption({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: ListTile(
        onTap: onTap,
        selected: selected,
        selectedTileColor: context.colors.brandSubtle,
        selectedColor: context.colors.textPrimary,
        contentPadding: EdgeInsets.symmetric(horizontal: context.space.s5),
        leading: leading,
        title: Text(title, style: context.type.bodyStrong),
        subtitle: subtitle == null ? null : Text(subtitle!, style: context.type.bodySm),
        trailing: selected ? Icon(AppIcons.check, color: context.colors.brandText) : null,
      ),
    );
  }
}
