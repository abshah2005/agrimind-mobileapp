import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';
import '../../../core/time/day_key.dart';
import '../data/fields_repository.dart';
import '../models/field.dart';
import 'fields_providers.dart';

/// What the My field form holds. Text values are kept as typed; [fieldChanges] parses them
/// after validation.
@immutable
class FieldDraft {
  const FieldDraft({
    required this.name,
    required this.crop,
    required this.sownOn,
    required this.areaAcre,
    required this.locationName,
    required this.latitude,
    required this.longitude,
  });

  factory FieldDraft.of(Field f) => FieldDraft(
        name: f.name,
        crop: f.crop,
        sownOn: f.sownOn,
        areaAcre: _num(f.areaAcre),
        locationName: f.locationName ?? '',
        latitude: f.latitude == null ? '' : _num(f.latitude!),
        longitude: f.longitude == null ? '' : _num(f.longitude!),
      );

  final String name;
  final String crop;
  final DayKey sownOn;
  final String areaAcre;
  final String locationName;
  final String latitude;
  final String longitude;

  @override
  bool operator ==(Object other) =>
      other is FieldDraft &&
      other.name == name &&
      other.crop == crop &&
      other.sownOn == sownOn &&
      other.areaAcre == areaAcre &&
      other.locationName == locationName &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(name, crop, sownOn, areaAcre, locationName, latitude, longitude);

  static String _num(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  FieldDraft copyWith({
    String? name,
    String? crop,
    DayKey? sownOn,
    String? areaAcre,
    String? locationName,
    String? latitude,
    String? longitude,
  }) =>
      FieldDraft(
        name: name ?? this.name,
        crop: crop ?? this.crop,
        sownOn: sownOn ?? this.sownOn,
        areaAcre: areaAcre ?? this.areaAcre,
        locationName: locationName ?? this.locationName,
        latitude: latitude ?? this.latitude,
        longitude: longitude ?? this.longitude,
      );
}

/// The PATCH body for what the farmer actually changed (the API changes only what is sent).
/// Empty when nothing changed. Latitude and longitude always travel together; clearing them
/// sends nulls; an emptied place name sends null.
Map<String, Object?> fieldChanges(Field f, FieldDraft d) {
  final out = <String, Object?>{};
  final name = d.name.trim();
  if (name != f.name) out['name'] = name;
  if (d.crop != f.crop) out['crop'] = d.crop;
  if (d.sownOn != f.sownOn) out['sown_on'] = d.sownOn.value;
  final area = double.tryParse(d.areaAcre.trim());
  if (area != null && area != f.areaAcre) out['area_acre'] = area;
  final place = d.locationName.trim();
  if (place != (f.locationName ?? '')) out['location_name'] = place.isEmpty ? null : place;
  final lat = double.tryParse(d.latitude.trim());
  final lon = double.tryParse(d.longitude.trim());
  if (lat != f.latitude || lon != f.longitude) {
    out['latitude'] = lat;
    out['longitude'] = lon;
  }
  return out;
}

enum FieldEditStatus { idle, saving, removing }

@immutable
class FieldEditState {
  const FieldEditState({this.status = FieldEditStatus.idle, this.error});

  final FieldEditStatus status;
  final AppException? error;

  bool get isBusy => status != FieldEditStatus.idle;
}

/// Save and remove for My field. After a change the field list and detail refetch, so every
/// tab (advice, fertilizer, forecast) follows the new crop, size or location.
class FieldEditViewModel extends Notifier<FieldEditState> {
  FieldEditViewModel(this.fieldId);
  final int fieldId;

  @override
  FieldEditState build() => const FieldEditState();

  Future<bool> save(Map<String, Object?> changes) => _run(
        FieldEditStatus.saving,
        () => ref.read(fieldsRepositoryProvider).update(fieldId, changes),
      );

  Future<bool> remove() => _run(FieldEditStatus.removing, () => ref.read(fieldsRepositoryProvider).remove(fieldId));

  Future<bool> _run(FieldEditStatus status, Future<Result<void>> Function() action) async {
    if (state.isBusy) return false;
    state = FieldEditState(status: status);
    final result = await action();
    if (!ref.mounted) return result.isSuccess;
    switch (result) {
      case Success():
        state = const FieldEditState();
        ref.invalidate(fieldsProvider);
        ref.invalidate(fieldDetailProvider(fieldId));
        return true;
      case Failure(:final error):
        state = FieldEditState(error: error);
        return false;
    }
  }
}

final fieldEditViewModelProvider =
    NotifierProvider.autoDispose.family<FieldEditViewModel, FieldEditState, int>(FieldEditViewModel.new);
