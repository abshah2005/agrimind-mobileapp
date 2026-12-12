import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/async/ref_x.dart';
import '../../../core/config/app_config.dart';
import '../../../core/error/result.dart';
import '../../../core/prefs/local_prefs.dart';
import '../../auth/auth.dart';
import '../data/fields_repository.dart';
import '../models/field.dart';
import '../models/field_event.dart';
import '../models/sensor_reading.dart';

/// The signed-in user's active fields. Empty while signed out.
final fieldsProvider = FutureProvider<List<Field>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return const <Field>[];
  return (await ref.watch(fieldsRepositoryProvider).list()).getOrThrow();
});

/// The field the farmer chose in the switcher, remembered on the device.
class SelectedFieldIdController extends Notifier<int?> {
  @override
  int? build() => ref.watch(localPrefsProvider).selectedFieldId;

  Future<void> select(int id) async {
    state = id;
    await ref.read(localPrefsProvider).setSelectedFieldId(id);
  }
}

final selectedFieldIdProvider = NotifierProvider<SelectedFieldIdController, int?>(SelectedFieldIdController.new);

/// The field every tab shows. Falls back to the first field when the remembered one is gone
/// (archived, or another farmer signed in on this phone). Null when there are no fields.
final selectedFieldProvider = Provider<AsyncValue<Field?>>((ref) {
  final fields = ref.watch(fieldsProvider);
  final id = ref.watch(selectedFieldIdProvider);
  return fields.whenData((list) {
    if (list.isEmpty) return null;
    return list.firstWhere((f) => f.id == id, orElse: () => list.first);
  });
});

/// Latest reading for a field, refreshed every 30 s while shown.
final sensorReadingProvider = FutureProvider.autoDispose.family<SensorReading, int>((ref, fieldId) async {
  ref.refreshEvery(AppConfig.livePollInterval);
  return (await ref.watch(fieldsRepositoryProvider).sensorReading(fieldId)).getOrThrow();
});

/// Soil-moisture history for a field over the last [hours].
final sensorHistoryProvider =
    FutureProvider.autoDispose.family<SensorHistory, ({int fieldId, int hours})>((ref, args) async {
  ref.refreshEvery(AppConfig.livePollInterval * 4);
  return (await ref.watch(fieldsRepositoryProvider).sensorHistory(args.fieldId, hours: args.hours)).getOrThrow();
});

/// A field's recent events (pump history, watered marks). One request shared by every screen.
final fieldEventsProvider = FutureProvider.autoDispose.family<List<FieldEvent>, int>((ref, fieldId) async {
  ref.refreshEvery(AppConfig.livePollInterval * 2);
  return (await ref.watch(fieldsRepositoryProvider).events(fieldId)).getOrThrow();
});

/// One field with its sensor status, for My field.
final fieldDetailProvider = FutureProvider.autoDispose.family<FieldDetail, int>((ref, fieldId) async {
  return (await ref.watch(fieldsRepositoryProvider).detail(fieldId)).getOrThrow();
});

/// Crops in the catalogue. Fixed per backend version, so kept for the session.
final cropsProvider = FutureProvider<List<String>>((ref) async {
  return (await ref.watch(fieldsRepositoryProvider).crops()).getOrThrow();
});

/// "GreenChilli" → "Green chilli" (the API sends catalogue keys).
String cropDisplayName(String key) {
  final words = key.split(RegExp(r'(?<=[a-z])(?=[A-Z])'));
  return [words.first, ...words.skip(1).map((w) => w.toLowerCase())].join(' ');
}
