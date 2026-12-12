import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/error/result.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/location/location_service.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/validation/validators.dart';
import '../../application/field_edit.dart';
import '../../application/fields_providers.dart';
import '../../models/field.dart';
import '../sensor_help_sheet.dart';

/// My field (design: M-Field): the selected field's details, location and sensor. Changes are
/// collected in a draft; a sticky bar offers Discard / Save while anything is unsaved.
class MyFieldScreen extends ConsumerWidget {
  const MyFieldScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedFieldProvider);
    return switch (selected) {
      AsyncValue(hasValue: true, value: final Field f) => _MyFieldForm(key: ValueKey(f.id), field: f),
      AsyncValue(hasValue: true) => const AppScreen(
          title: 'My field',
          showBack: true,
          body:
              EmptyState(icon: AppIcons.field, title: 'No fields yet', message: 'Your agriculture office adds fields.'),
        ),
      AsyncError(:final error) => AppScreen(
          title: 'My field',
          showBack: true,
          body: ErrorState(error: error, onRetry: () => ref.invalidate(fieldsProvider)),
        ),
      _ => const AppScreen(title: 'My field', showBack: true, body: SkeletonList(count: 3)),
    };
  }
}

class _MyFieldForm extends ConsumerStatefulWidget {
  const _MyFieldForm({super.key, required this.field});

  final Field field;

  @override
  ConsumerState<_MyFieldForm> createState() => _MyFieldFormState();
}

class _MyFieldFormState extends ConsumerState<_MyFieldForm> {
  final _formKey = GlobalKey<FormState>();
  late Field _original = widget.field;
  late FieldDraft _draft = FieldDraft.of(_original);
  late final _name = TextEditingController(text: _draft.name);
  late final _area = TextEditingController(text: _draft.areaAcre);
  late final _place = TextEditingController(text: _draft.locationName);
  late final _lat = TextEditingController(text: _draft.latitude);
  late final _lon = TextEditingController(text: _draft.longitude);
  late final _sown = TextEditingController(text: _dateLabel(_draft.sownOn));
  bool _locating = false;

  /// What was last saved, until the refetched field arrives and replaces [_original].
  FieldDraft? _saved;

  FieldDraft get _baseline => _saved ?? FieldDraft.of(_original);
  bool get _dirty => _draft != _baseline;

  static String _dateLabel(DayKey d) => '${d.shortLabel} ${d.year}';

  @override
  void didUpdateWidget(covariant _MyFieldForm old) {
    super.didUpdateWidget(old);
    // The field was refetched (after Save, or a change elsewhere): start from it unless the
    // farmer is in the middle of editing.
    if (widget.field != _original && !_dirty) _reset(widget.field);
  }

  @override
  void dispose() {
    for (final c in [_name, _area, _place, _lat, _lon, _sown]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Back to [f] (Discard, or the refetched field after a save).
  void _reset(Field f) {
    setState(() {
      _original = f;
      _saved = null;
      _draft = FieldDraft.of(f);
      _sown.text = _dateLabel(_draft.sownOn);
      _name.text = _draft.name;
      _area.text = _draft.areaAcre;
      _place.text = _draft.locationName;
      _lat.text = _draft.latitude;
      _lon.text = _draft.longitude;
    });
  }

  void _update(FieldDraft d) => setState(() {
        _draft = d;
        _sown.text = _dateLabel(d.sownOn);
      });

  void _discard() {
    final base = _baseline;
    setState(() {
      _draft = base;
      _name.text = base.name;
      _area.text = base.areaAcre;
      _place.text = base.locationName;
      _lat.text = base.latitude;
      _lon.text = base.longitude;
      _sown.text = _dateLabel(base.sownOn);
    });
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final changes = fieldChanges(_original, _draft);
    if (changes.isEmpty) return _discard();
    final ok = await ref.read(fieldEditViewModelProvider(_original.id).notifier).save(changes);
    if (!mounted) return;
    if (ok) {
      setState(() => _saved = _draft);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Field saved. Advice now uses the new details.')));
    }
  }

  Future<void> _pickCrop() async {
    final crops = await ref.read(cropsProvider.future).catchError((Object _) => <String>[_draft.crop]);
    if (!mounted) return;
    final chosen = await showAppSheet<String>(
      context: context,
      title: 'Crop',
      builder: (context) => Column(
        children: [
          for (final c in crops)
            SheetOption(
                title: cropDisplayName(c), selected: c == _draft.crop, onTap: () => Navigator.of(context).pop(c)),
        ],
      ),
    );
    if (chosen != null) _update(_draft.copyWith(crop: chosen));
  }

  Future<void> _pickDate() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: _draft.sownOn.asUtcDate,
      firstDate: today.addDays(-365).asUtcDate,
      lastDate: today.asUtcDate,
      helpText: 'Sowing date',
    );
    if (picked != null) _update(_draft.copyWith(sownOn: DayKey.fromDate(picked)));
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    final result = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() => _locating = false);
    switch (result) {
      case Success(:final data):
        _lat.text = data.latitude.toStringAsFixed(5);
        _lon.text = data.longitude.toStringAsFixed(5);
        _update(_draft.copyWith(latitude: _lat.text, longitude: _lon.text));
      case Failure(:final error):
        await showAppSheet<void>(
          context: context,
          title: 'Location not available',
          builder: (context) => _MessageSheet(
            message: error.message,
            action: error is PermissionDeniedException && error.isPermanent ? 'Open settings' : null,
            onAction: () => ref.read(locationServiceProvider).openSettings(),
          ),
        );
    }
  }

  Future<void> _remove() async {
    final confirmed = await showAppSheet<bool>(
      context: context,
      title: 'Remove ${_original.name}?',
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'It disappears from your fields and its sensor is released. Its history is kept by the '
              'agriculture department. Only they can add it back.',
              style: context.type.body.copyWith(color: context.colors.textSecondary),
            ),
            SizedBox(height: context.space.s6),
            AppButton(
                label: 'Remove field',
                variant: AppButtonVariant.danger,
                expand: true,
                onPressed: () => Navigator.of(context).pop(true)),
            SizedBox(height: context.space.s2),
            AppButton(
                label: 'Keep it',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
    if (!(confirmed ?? false) || !mounted) return;
    final name = _original.name;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final ok = await ref.read(fieldEditViewModelProvider(_original.id).notifier).remove();
    if (ok) {
      navigator.maybePop();
      messenger.showSnackBar(SnackBar(content: Text('$name removed')));
    }
  }

  Future<bool> _confirmDiscard() async {
    final discard = await showAppSheet<bool>(
      context: context,
      title: 'Discard your changes?',
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppButton(
                label: 'Discard',
                variant: AppButtonVariant.danger,
                expand: true,
                onPressed: () => Navigator.of(context).pop(true)),
            SizedBox(height: context.space.s2),
            AppButton(
                label: 'Keep editing',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final edit = ref.watch(fieldEditViewModelProvider(_original.id));
    final detail = ref.watch(fieldDetailProvider(_original.id)).value;
    final today = ref.watch(todayProvider);
    final day = _draft.sownOn.daysUntil(today);
    final space = context.space;

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmDiscard()) {
          _discard();
          navigator.pop();
        }
      },
      child: AppScreen(
        title: 'My field',
        subtitle: _baseline.name,
        showBack: true,
        bottom: _dirty || edit.status == FieldEditStatus.saving
            ? Row(
                children: [
                  Expanded(child: Text('Unsaved changes', style: context.type.bodySm)),
                  AppButton(
                    label: 'Discard',
                    variant: AppButtonVariant.secondary,
                    onPressed: edit.isBusy ? null : _discard,
                  ),
                  SizedBox(width: space.s2),
                  AppButton(label: 'Save', loading: edit.status == FieldEditStatus.saving, onPressed: _save),
                ],
              )
            : null,
        body: Form(
          key: _formKey,
          child: CardStack(
            children: [
              if (edit.error != null) FormErrorBanner(message: edit.error!.message),
              _Section(
                title: 'Field details',
                subtitle: 'Crop and sowing date set the advice.',
                children: [
                  AppField(
                    label: 'Field name',
                    controller: _name,
                    validator: Validators.fieldName,
                    textInputAction: TextInputAction.next,
                    onChanged: (v) => _update(_draft.copyWith(name: v)),
                  ),
                  _SelectRow(label: 'Crop', value: cropDisplayName(_draft.crop), onTap: _pickCrop),
                  AppField(
                    label: 'Sowing date',
                    controller: _sown,
                    readOnly: true,
                    onTap: _pickDate,
                    suffix: Icon(AppIcons.chevronDown, color: context.colors.textTertiary),
                    helper: 'Day ${day.clamp(0, 365)} of the season',
                  ),
                  AppField(
                    label: 'Field size',
                    controller: _area,
                    validator: Validators.areaAcre,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    suffixText: 'acres',
                    onChanged: (v) => _update(_draft.copyWith(areaAcre: v)),
                  ),
                ],
              ),
              _Section(
                title: 'Location',
                subtitle: 'Gives this field its own forecast.',
                children: [
                  AppField(
                    label: 'Village or town',
                    controller: _place,
                    validator: Validators.placeName,
                    onChanged: (v) => _update(_draft.copyWith(locationName: v)),
                  ),
                  AppButton(
                    label: 'Use my location',
                    icon: AppIcons.location,
                    variant: AppButtonVariant.secondary,
                    loading: _locating,
                    expand: true,
                    onPressed: _useMyLocation,
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppField(
                          label: 'Latitude',
                          controller: _lat,
                          validator: (v) => Validators.latitude(v, _lon.text),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          onChanged: (v) => _update(_draft.copyWith(latitude: v)),
                        ),
                      ),
                      SizedBox(width: space.s3),
                      Expanded(
                        child: AppField(
                          label: 'Longitude',
                          controller: _lon,
                          validator: (v) => Validators.longitude(v, _lat.text),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                          onChanged: (v) => _update(_draft.copyWith(longitude: v)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _SensorSection(field: _original, device: detail?.device),
              Align(
                child: AppButton(
                  label: 'Remove field',
                  variant: AppButtonVariant.ghost,
                  loading: edit.status == FieldEditStatus.removing,
                  onPressed: edit.isBusy ? null : _remove,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.subtitle, required this.children});

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(header: true, child: Text(title, style: context.type.cardTitle)),
            Text(subtitle, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
            SizedBox(height: context.space.s4),
            CardStack(gap: context.space.s4, children: children),
          ],
        ),
      );
}

/// A form row that opens a picker sheet, styled like an input.
class _SelectRow extends StatelessWidget {
  const _SelectRow({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.type.bodySm.copyWith(fontWeight: FontWeight.w500)),
        SizedBox(height: context.space.s1 + 2),
        Semantics(
          button: true,
          label: '$label: $value. Change',
          excludeSemantics: true,
          child: Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
                borderRadius: context.shape.controlRadius, side: BorderSide(color: c.borderStrong)),
            child: InkWell(
              onTap: onTap,
              borderRadius: context.shape.controlRadius,
              child: Container(
                height: context.shape.controlHeight,
                padding: EdgeInsets.symmetric(horizontal: context.space.s3 + 2),
                child: Row(
                  children: [
                    Expanded(child: Text(value, style: context.type.body.copyWith(fontSize: 16))),
                    Icon(AppIcons.chevronDown, color: c.textTertiary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SensorSection extends StatelessWidget {
  const _SensorSection({required this.field, required this.device});

  final Field field;
  final DeviceStatus? device;

  @override
  Widget build(BuildContext context) {
    final d = device;
    final online = d?.online ?? field.deviceOnline;
    final seen = d?.lastSeenSecondsAgo;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text('Sensor', style: context.type.cardTitle)),
          Text('Assigned by the agriculture department.',
              style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
          SizedBox(height: context.space.s4),
          if (!field.hasDevice)
            Text(
              'No sensor on this field. Readings are simulated until the agriculture department installs one.',
              style: context.type.bodySm,
            )
          else ...[
            Row(
              children: [
                Expanded(
                    child: Text(field.deviceId!, style: context.type.mono.copyWith(color: context.colors.textPrimary))),
                AppBadge(label: online ? 'Online' : 'Offline', tone: online ? Tone.success : Tone.warning, dot: true),
              ],
            ),
            if (seen != null) ...[
              SizedBox(height: context.space.s1),
              Text(
                seen < 60
                    ? 'Last reading just now'
                    : 'Last reading ${Fmt.duration(Duration(seconds: seen.round()))} ago',
                style: context.type.bodySm,
              ),
            ],
            if (!online) ...[
              SizedBox(height: context.space.s3),
              Align(
                alignment: Alignment.centerLeft,
                child: AppButton(
                  label: 'How to reconnect',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: () => showSensorHelpSheet(context),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _MessageSheet extends StatelessWidget {
  const _MessageSheet({required this.message, this.action, this.onAction});

  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s1, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(message, style: context.type.body.copyWith(color: context.colors.textSecondary)),
            SizedBox(height: context.space.s6),
            if (action != null) ...[
              AppButton(
                label: action!,
                expand: true,
                onPressed: () {
                  Navigator.of(context).pop();
                  onAction?.call();
                },
              ),
              SizedBox(height: context.space.s2),
            ],
            AppButton(
                label: 'OK',
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: () => Navigator.of(context).pop()),
          ],
        ),
      );
}
