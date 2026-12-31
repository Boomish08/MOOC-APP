import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'package:notifyloop/data/models/booking.dart';

/// Local SQLite database for persisting bookings and payment entries.
class BookingDatabase {
  BookingDatabase({DatabaseFactory? factory, String? dbName})
      : _factory = factory,
        _dbName = dbName ?? 'notifyloop.db';

  final DatabaseFactory? _factory;
  final String _dbName;
  Database? _database;

  static const _bookingsTable = 'bookings';
  static const _paymentsTable = 'payment_entries';

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    final factory = _factory ?? _resolveFactory();
    final path =
        (_dbName == inMemoryDatabasePath || (kIsWeb && _factory == null))
        ? _dbName
        : '${await factory.getDatabasesPath()}/$_dbName';
    _database = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE $_bookingsTable (
              id TEXT PRIMARY KEY,
              client_name TEXT NOT NULL,
              event_type TEXT NOT NULL,
              venue TEXT NOT NULL,
              event_date TEXT NOT NULL,
              reminder_date TEXT NOT NULL,
              payment_due_date TEXT,
              fee REAL NOT NULL,
              paid REAL NOT NULL,
              notes TEXT NOT NULL,
              category_id TEXT NOT NULL,
              reminder_done INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE $_paymentsTable (
              id TEXT PRIMARY KEY,
              booking_id TEXT NOT NULL,
              amount REAL NOT NULL,
              date TEXT,
              note TEXT NOT NULL,
              FOREIGN KEY (booking_id) REFERENCES $_bookingsTable(id) ON DELETE CASCADE
            )
          ''');
        },
      ),
    );
    return _database!;
  }

  DatabaseFactory _resolveFactory() {
    if (kIsWeb) return databaseFactoryFfiWeb;
    return databaseFactory;
  }

  Future<List<Booking>> fetchBookings() async {
    final db = await database;
    final bookingRows = await db.query(
      _bookingsTable,
      orderBy: 'event_date ASC',
    );
    if (bookingRows.isEmpty) return const [];

    final paymentRows = await db.query(_paymentsTable);
    final paymentsByBooking = <String, List<PaymentEntry>>{};
    for (final row in paymentRows) {
      final bookingId = row['booking_id'] as String;
      paymentsByBooking.putIfAbsent(bookingId, () => []).add(
            PaymentEntry(
              id: row['id'] as String,
              amount: (row['amount'] as num).toDouble(),
              date: row['date'] == null
                  ? null
                  : DateTime.parse(row['date'] as String),
              note: row['note'] as String? ?? '',
            ),
          );
    }

    return bookingRows.map((row) {
      final id = row['id'] as String;
      return Booking(
        id: id,
        clientName: row['client_name'] as String,
        eventType: row['event_type'] as String,
        venue: row['venue'] as String,
        eventDate: DateTime.parse(row['event_date'] as String),
        reminderDate: DateTime.parse(row['reminder_date'] as String),
        paymentDueDate: row['payment_due_date'] == null
            ? null
            : DateTime.parse(row['payment_due_date'] as String),
        fee: (row['fee'] as num).toDouble(),
        paid: (row['paid'] as num).toDouble(),
        notes: row['notes'] as String? ?? '',
        categoryId: row['category_id'] as String? ?? 'other',
        reminderDone: (row['reminder_done'] as int? ?? 0) == 1,
        paymentHistory: paymentsByBooking[id] ?? const [],
      );
    }).toList();
  }

  Future<void> replaceAll(List<Booking> bookings) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(_paymentsTable);
      await txn.delete(_bookingsTable);
      for (final booking in bookings) {
        await txn.insert(_bookingsTable, {
          'id': booking.id,
          'client_name': booking.clientName,
          'event_type': booking.eventType,
          'venue': booking.venue,
          'event_date': booking.eventDate.toIso8601String(),
          'reminder_date': booking.reminderDate.toIso8601String(),
          'payment_due_date': booking.paymentDueDate?.toIso8601String(),
          'fee': booking.fee,
          'paid': booking.paid,
          'notes': booking.notes,
          'category_id': booking.categoryId,
          'reminder_done': booking.reminderDone ? 1 : 0,
        });
        for (final payment in booking.paymentHistory) {
          await txn.insert(_paymentsTable, {
            'id': payment.id,
            'booking_id': booking.id,
            'amount': payment.amount,
            'date': payment.date?.toIso8601String(),
            'note': payment.note,
          });
        }
      }
    });
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}
