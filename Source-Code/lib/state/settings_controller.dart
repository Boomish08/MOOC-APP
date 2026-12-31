import 'package:material_ui/material_ui.dart';

import 'package:notifyloop/data/models/app_settings.dart';
import 'package:notifyloop/services/settings_store.dart';

class SettingsController extends ChangeNotifier {
  SettingsController({SettingsStore? store}) : _store = store ?? SettingsStore();

  final SettingsStore _store;
  AppSettings _settings = const AppSettings();
  bool _loading = true;
  bool _disposed = false;

  AppSettings get settings => _settings;
  bool get loading => _loading;

  Future<void> load() async {
    _settings = await _store.load();
    _loading = false;
    _notifyListeners();
  }

  Future<void> updateNotificationsEnabled(bool value) =>
      _update(_settings.copyWith(notificationsEnabled: value));

  Future<void> updateEventRemindersEnabled(bool value) =>
      _update(_settings.copyWith(eventRemindersEnabled: value));

  Future<void> updatePaymentRemindersEnabled(bool value) =>
      _update(_settings.copyWith(paymentRemindersEnabled: value));

  Future<void> updateAdvanceDays(int days) =>
      _update(_settings.copyWith(advanceDays: days.clamp(0, 30)));

  Future<void> updateNotificationTime(TimeOfDay time) => _update(
    _settings.copyWith(
      notificationHour: time.hour,
      notificationMinute: time.minute,
    ),
  );

  Future<void> _update(AppSettings next) async {
    _settings = next;
    _notifyListeners();
    await _store.save(next);
  }

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
