import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:notifyloop/data/models/app_settings.dart';
import 'package:notifyloop/data/models/booking.dart';

/// Schedules local reminders for upcoming events and payment deadlines.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  static const _channelId = 'notifyloop_reminders';
  static const _channelName = 'Booking & Payment Reminders';
  static const _channelDescription =
      'Local reminders for upcoming events and payment deadlines';

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      tz.initializeTimeZones();
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));

      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinSettings = DarwinInitializationSettings();
      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );
      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Gracefully skip on unsupported platforms or test environments.
    }
  }

  Future<void> syncBookings(
    List<Booking> bookings,
    AppSettings settings,
  ) async {
    if (kIsWeb) return;
    await initialize();
    if (!_initialized) return;

    try {
      await _plugin.cancelAll();
      if (!settings.notificationsEnabled) return;

      final now = tz.TZDateTime.now(tz.local);
      for (final booking in bookings) {
        if (booking.reminderDone) continue;

        if (settings.eventRemindersEnabled) {
          final eventTrigger = _triggerDateTime(
            booking.eventDate,
            settings.advanceDays,
            settings.notificationHour,
            settings.notificationMinute,
          );
          if (eventTrigger.isAfter(now)) {
            await _schedule(
              id: _notificationId(booking.id, 'event'),
              title: 'Upcoming Event: ${booking.clientName}',
              body:
                  '${booking.eventType} at ${booking.venue} is in ${settings.advanceDays} day(s).',
              scheduledDate: eventTrigger,
            );
          }
        }

        if (settings.paymentRemindersEnabled &&
            booking.paymentDueDate != null &&
            booking.balance > 0) {
          final paymentTrigger = _triggerDateTime(
            booking.paymentDueDate!,
            settings.advanceDays,
            settings.notificationHour,
            settings.notificationMinute,
          );
          if (paymentTrigger.isAfter(now)) {
            await _schedule(
              id: _notificationId(booking.id, 'payment'),
              title: 'Payment Due: ${booking.clientName}',
              body:
                  'Balance of ${booking.balance.toStringAsFixed(0)} is due soon.',
              scheduledDate: paymentTrigger,
            );
          }
        }
      }
    } catch (_) {
      // Avoid crashing UI if notification scheduling is unavailable.
    }
  }

  Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
  }) async {
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  tz.TZDateTime _triggerDateTime(
    DateTime targetDate,
    int advanceDays,
    int hour,
    int minute,
  ) {
    final triggerDay = targetDate.subtract(Duration(days: advanceDays));
    return tz.TZDateTime(
      tz.local,
      triggerDay.year,
      triggerDay.month,
      triggerDay.day,
      hour,
      minute,
    );
  }

  int _notificationId(String bookingId, String kind) =>
      Object.hash(bookingId, kind) & 0x7fffffff;
}
