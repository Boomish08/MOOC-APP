import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/features/calendar/calendar_screen.dart';
import 'package:notifyloop/features/settings/settings_screen.dart';
import 'package:notifyloop/services/backup_export_service.dart';
import 'package:notifyloop/services/booking_database.dart';
import 'package:notifyloop/state/settings_controller.dart';

void main() {
  sqfliteFfiInit();

  Booking sampleBooking({
    String id = 'b-1',
    DateTime? eventDate,
    DateTime? paymentDueDate,
  }) => Booking(
    id: id,
    clientName: 'Aria & Leo',
    eventType: 'Wedding',
    venue: 'Grand Pavilion',
    eventDate: eventDate ?? DateTime(2026, 12, 20),
    reminderDate: DateTime(2026, 12, 19),
    paymentDueDate: paymentDueDate ?? DateTime(2026, 12, 18),
    fee: 50000,
    paid: 20000,
    notes: 'Full day coverage',
    categoryId: 'wedding',
    paymentHistory: [
      PaymentEntry(
        id: 'p-1',
        amount: 20000,
        date: DateTime(2026, 12, 1),
        note: 'Advance deposit',
      ),
    ],
  );

  test('SQLite BookingDatabase saves and loads bookings and payments', () async {
    final db = BookingDatabase(
      factory: databaseFactoryFfi,
      dbName: inMemoryDatabasePath,
    );
    final booking = sampleBooking();

    await db.replaceAll([booking]);
    final loaded = await db.fetchBookings();

    expect(loaded, hasLength(1));
    expect(loaded.first.clientName, 'Aria & Leo');
    expect(loaded.first.paid, 20000);
    expect(loaded.first.paymentHistory, hasLength(1));
    expect(loaded.first.paymentHistory.first.note, 'Advance deposit');

    await db.close();
  });

  test('BackupExportService round-trips JSON and exports CSV', () {
    final service = BackupExportService();
    final booking = sampleBooking();

    final json = service.exportJson([booking]);
    final parsed = service.parseJsonBackup(json);
    expect(parsed, hasLength(1));
    expect(parsed.first.id, booking.id);
    expect(parsed.first.paymentHistory, hasLength(1));

    expect(
      () => service.parseJsonBackup('{"invalid": true}'),
      throwsFormatException,
    );

    final csv = service.exportCsv([booking]);
    expect(csv, contains('ID,Client Name,Event Type'));
    expect(csv, contains('"Aria & Leo"'));
    expect(csv, contains('50000.00'));
  });

  test('SettingsController updates and persists reminder preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = SettingsController();
    await controller.load();

    expect(controller.settings.notificationsEnabled, isTrue);
    expect(controller.settings.advanceDays, 1);

    await controller.updateAdvanceDays(3);
    await controller.updateNotificationTime(const TimeOfDay(hour: 8, minute: 30));
    await controller.updatePaymentRemindersEnabled(false);

    final reloaded = SettingsController();
    await reloaded.load();
    expect(reloaded.settings.advanceDays, 3);
    expect(reloaded.settings.notificationHour, 8);
    expect(reloaded.settings.notificationMinute, 30);
    expect(reloaded.settings.paymentRemindersEnabled, isFalse);
  });

  testWidgets('CalendarScreen displays bookings for selected date', (tester) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final booking = sampleBooking(eventDate: today, paymentDueDate: today);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CalendarScreen(
            bookings: [booking],
            onBookingTap: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Calendar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Aria & Leo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Aria & Leo'), findsOneWidget);
  });

  testWidgets('SettingsScreen renders reminder controls and backup actions', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settingsController = SettingsController();
    await settingsController.load();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsScreen(
            settingsController: settingsController,
            bookings: [sampleBooking()],
            onRestoreBookings: (_) async {},
          ),
        ),
      ),
    );

    expect(find.text('Notifications & Reminders'), findsOneWidget);
    expect(find.text('Export JSON backup'), findsOneWidget);
    expect(find.text('Restore JSON backup'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('App Information'), 200);
    expect(find.text('App Information'), findsOneWidget);
  });
}
