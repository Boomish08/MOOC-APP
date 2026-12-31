import 'package:flutter_test/flutter_test.dart';

import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/features/bookings/payment_status.dart';

void main() {
  Booking booking({required double fee, required double paid, DateTime? due}) =>
      Booking(
        id: 'status-test',
        clientName: 'Client',
        eventType: 'Event',
        venue: 'Venue',
        eventDate: DateTime(2027, 8, 1),
        reminderDate: DateTime(2027, 7, 1),
        paymentDueDate: due ?? DateTime(2027, 7, 1),
        fee: fee,
        paid: paid,
      );

  final today = DateTime(2027, 6, 15);

  test('classifies all requested payment statuses', () {
    expect(
      PaymentStatus.forBooking(booking(fee: 500, paid: 500), today: today),
      PaymentStatus.paid,
    );
    expect(
      PaymentStatus.forBooking(booking(fee: 500, paid: 100), today: today),
      PaymentStatus.partiallyPaid,
    );
    expect(
      PaymentStatus.forBooking(booking(fee: 500, paid: 0), today: today),
      PaymentStatus.unpaid,
    );
    expect(
      PaymentStatus.forBooking(
        booking(fee: 500, paid: 100, due: DateTime(2027, 6, 14)),
        today: today,
      ),
      PaymentStatus.overdue,
    );
  });
}
