import 'package:flutter_test/flutter_test.dart';

import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/features/bookings/booking_category.dart';

void main() {
  Booking createBooking({String categoryId = 'wedding'}) => Booking(
    id: 'booking-1',
    clientName: 'Taylor Client',
    eventType: 'Event service',
    venue: 'City venue',
    eventDate: DateTime(2027, 6, 12),
    reminderDate: DateTime(2027, 6, 1),
    fee: 1200,
    paid: 300,
    paymentDueDate: DateTime(2027, 5, 30),
    notes: 'Confirm floral delivery.',
    categoryId: categoryId,
  );

  test('provides all requested categories with distinct icons and pastels', () {
    expect(BookingCategory.values.map((category) => category.label), [
      'Wedding',
      'Birthday',
      'Corporate',
      'Party',
      'Other',
    ]);
    expect(
      BookingCategory.values.map((category) => category.icon).toSet().length,
      BookingCategory.values.length,
    );
    expect(
      BookingCategory.values.map((category) => category.pastel).toSet().length,
      BookingCategory.values.length,
    );
  });

  test('booking categories survive JSON round trips', () {
    final booking = createBooking(categoryId: 'corporate');
    final restored = Booking.decodeList(Booking.encodeList([booking])).single;

    expect(restored.categoryId, 'corporate');
    expect(restored.paymentDueDate, DateTime(2027, 5, 30));
    expect(restored.notes, 'Confirm floral delivery.');
    expect(restored.copyWith(paid: 500).categoryId, 'corporate');
  });

  test('older saved bookings default to Other', () {
    final restored = Booking.fromJson({
      'id': 'old-booking',
      'clientName': 'Existing Client',
      'eventType': 'Event',
      'venue': 'Venue',
      'eventDate': '2027-06-12T00:00:00.000',
      'reminderDate': '2027-06-01T00:00:00.000',
      'fee': 1200,
      'paid': 300,
    });

    expect(restored.categoryId, BookingCategory.other.id);
    expect(restored.paymentDueDate, isNull);
    expect(restored.notes, isEmpty);
  });
}
