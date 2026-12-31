import 'package:flutter/foundation.dart';

import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/services/booking_store.dart';

class BookingController extends ChangeNotifier {
  BookingController({BookingStore? store}) : _store = store ?? BookingStore();

  final BookingStore _store;
  List<Booking> _bookings = const [];
  bool _loading = true;
  bool _disposed = false;

  List<Booking> get bookings => _bookings;
  bool get loading => _loading;

  Future<void> load() async {
    _bookings = await _store.load();
    _loading = false;
    _notifyListeners();
  }

  Future<void> addBooking(Booking booking) async {
    final updated = [..._bookings, booking]
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    await _save(updated);
  }

  Future<void> updateBooking(Booking booking) async {
    final updated =
        _bookings.map((item) => item.id == booking.id ? booking : item).toList()
          ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    await _save(updated);
  }

  Future<void> deleteBooking(String bookingId) async {
    await _save(_bookings.where((booking) => booking.id != bookingId).toList());
  }

  Future<void> restoreBookings(List<Booking> bookings) async {
    final sorted = [...bookings]
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    await _save(sorted);
  }

  Future<void> recordPayment(Booking booking, double amount) async {
    if (amount <= 0) return;
    final current = _bookings.where((item) => item.id == booking.id);
    if (current.isEmpty || amount > current.first.balance) return;
    final now = DateTime.now();
    final currentBooking = current.first;
    final priorHistory =
        currentBooking.paymentHistory.isEmpty && currentBooking.paid > 0
        ? [
            PaymentEntry(
              id: '${currentBooking.id}-legacy-payment',
              amount: currentBooking.paid,
              date: null,
              note: 'Previously recorded payment',
            ),
          ]
        : currentBooking.paymentHistory;
    final updated = _bookings
        .map(
          (item) => item.id == booking.id
              ? item.copyWith(
                  paid: item.paid + amount,
                  paymentHistory: [
                    ...priorHistory,
                    PaymentEntry(
                      id: now.microsecondsSinceEpoch.toString(),
                      amount: amount,
                      date: now,
                      note: 'Additional payment',
                    ),
                  ],
                )
              : item,
        )
        .toList();
    await _save(updated);
  }

  Future<void> toggleReminder(Booking booking) async {
    final updated = _bookings
        .map(
          (item) => item.id == booking.id
              ? item.copyWith(reminderDone: !item.reminderDone)
              : item,
        )
        .toList();
    await _save(updated);
  }

  Future<void> _save(List<Booking> bookings) async {
    _bookings = bookings;
    _notifyListeners();
    await _store.save(bookings);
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
