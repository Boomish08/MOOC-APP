import 'package:shared_preferences/shared_preferences.dart';

import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/services/booking_database.dart';

class BookingStore {
  BookingStore({BookingDatabase? database})
      : _database = database ?? BookingDatabase();

  static const _legacyStorageKey = 'notifyloop.bookings.v1';
  final BookingDatabase _database;

  Future<List<Booking>> load() async {
    try {
      final stored = await _database.fetchBookings();
      if (stored.isNotEmpty) return stored;
    } catch (_) {
      // Fall back to SharedPreferences in environments without SQLite.
    }

    // Migrate legacy SharedPreferences bookings into SQLite if present.
    final preferences = await SharedPreferences.getInstance();
    final encoded = preferences.getString(_legacyStorageKey);
    if (encoded == null || encoded.isEmpty) return const [];
    try {
      final legacy = Booking.decodeList(encoded);
      if (legacy.isNotEmpty) {
        try {
          await _database.replaceAll(legacy);
          await preferences.remove(_legacyStorageKey);
        } catch (_) {}
      }
      return legacy;
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
  }

  Future<void> save(List<Booking> bookings) async {
    try {
      await _database.replaceAll(bookings);
    } catch (_) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_legacyStorageKey, Booking.encodeList(bookings));
    }
  }
}
