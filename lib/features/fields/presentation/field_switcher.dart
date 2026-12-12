import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/tokens.dart';
import '../../../core/ui/ui.dart';
import '../application/fields_providers.dart';
import '../models/field.dart';

/// The field pill under every tab header (design: M-Home, "Raiwind Road Cabbage · Day 52").
/// Opens the switcher sheet when the farmer has more than one field.
class FieldSwitcher extends ConsumerWidget {
  const FieldSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedFieldProvider);
    final count = ref.watch(fieldsProvider).value?.length ?? 0;
    final field = selected.value;
    if (field == null) {
      return selected.isLoading
          ? SkeletonBox(height: 40, width: 220, radius: context.shape.radiusMd)
          : const SizedBox.shrink();
    }
    return Align(
      alignment: Alignment.centerLeft,
      child: FieldPill(
        field: field,
        canSwitch: count > 1,
        onTap: () => showFieldSwitcherSheet(context, ref),
      ),
    );
  }
}

/// Shows the switcher sheet (design: M-Sheet). The selection is applied immediately.
Future<void> showFieldSwitcherSheet(BuildContext context, WidgetRef ref) async {
  final fields = ref.read(fieldsProvider).value ?? const <Field>[];
  final selectedId = ref.read(selectedFieldProvider).value?.id;
  final chosen = await showAppSheet<int>(
    context: context,
    title: 'Switch field',
    trailingLabel: '${fields.length} ${fields.length == 1 ? 'field' : 'fields'}',
    builder: (context) => Column(
      children: [
        for (final f in fields)
          SheetOption(
            title: f.name,
            subtitle: f.summary,
            leading: StatusDot(tone: fieldTone(f)),
            selected: f.id == selectedId,
            onTap: () => Navigator.of(context).pop(f.id),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s3, context.space.s5, 0),
          child: Text(
            'To add a field, ask your agriculture office or use the AgriMind dashboard.',
            style: context.type.caption.copyWith(color: context.colors.textTertiary),
          ),
        ),
      ],
    ),
  );
  if (chosen != null) await ref.read(selectedFieldIdProvider.notifier).select(chosen);
}

/// Dot colour for a field: amber when its sensor is offline, green when live, grey with none.
Tone fieldTone(Field f) => !f.hasDevice ? Tone.neutral : (f.deviceOnline ? Tone.success : Tone.warning);

/// The pill itself, plain params so it is reusable and testable.
class FieldPill extends StatelessWidget {
  const FieldPill({super.key, required this.field, required this.canSwitch, required this.onTap});

  final Field field;
  final bool canSwitch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: canSwitch,
      label: '${field.name}, day ${field.cropDay}${canSwitch ? '. Switch field' : ''}',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape:
            RoundedRectangleBorder(borderRadius: context.shape.controlRadius, side: BorderSide(color: c.borderStrong)),
        child: InkWell(
          onTap: canSwitch ? onTap : null,
          borderRadius: context.shape.controlRadius,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: context.shape.controlHeightSm),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: context.space.s3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusDot(tone: fieldTone(field), small: true),
                  SizedBox(width: context.space.s2),
                  Flexible(child: Text(field.name, style: context.type.bodyStrong, overflow: TextOverflow.ellipsis)),
                  SizedBox(width: context.space.s2),
                  Text('Day ${field.cropDay}', style: context.type.caption.copyWith(color: c.textTertiary)),
                  if (canSwitch) ...[
                    SizedBox(width: context.space.s1),
                    Icon(AppIcons.chevronDown, size: context.shape.iconMd, color: c.textTertiary),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
