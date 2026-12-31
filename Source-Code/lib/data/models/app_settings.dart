import 'package:material_ui/material_ui.dart';

/// User preferences for local event and payment reminders.
class AppSettings {
  const AppSettings({
    this.notificationsEnabled = true,
    this.eventRemindersEnabled = true,
    this.paymentRemindersEnabled = true,
    this.advanceDays = 1,
    this.notificationHour = 9,
    this.notificationMinute = 0,
  });

  final bool notificationsEnabled;
  final bool eventRemindersEnabled;
  final bool paymentRemindersEnabled;
  final int advanceDays;
  final int notificationHour;
  final int notificationMinute;

  TimeOfDay get notificationTime =>
      TimeOfDay(hour: notificationHour, minute: notificationMinute);

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? eventRemindersEnabled,
    bool? paymentRemindersEnabled,
    int? advanceDays,
    int? notificationHour,
    int? notificationMinute,
  }) => AppSettings(
    notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
    eventRemindersEnabled: eventRemindersEnabled ?? this.eventRemindersEnabled,
    paymentRemindersEnabled:
        paymentRemindersEnabled ?? this.paymentRemindersEnabled,
    advanceDays: advanceDays ?? this.advanceDays,
    notificationHour: notificationHour ?? this.notificationHour,
    notificationMinute: notificationMinute ?? this.notificationMinute,
  );

  Map<String, Object?> toJson() => {
    'notificationsEnabled': notificationsEnabled,
    'eventRemindersEnabled': eventRemindersEnabled,
    'paymentRemindersEnabled': paymentRemindersEnabled,
    'advanceDays': advanceDays,
    'notificationHour': notificationHour,
    'notificationMinute': notificationMinute,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
    eventRemindersEnabled: json['eventRemindersEnabled'] as bool? ?? true,
    paymentRemindersEnabled: json['paymentRemindersEnabled'] as bool? ?? true,
    advanceDays: (json['advanceDays'] as num?)?.toInt() ?? 1,
    notificationHour: (json['notificationHour'] as num?)?.toInt() ?? 9,
    notificationMinute: (json['notificationMinute'] as num?)?.toInt() ?? 0,
  );
}
