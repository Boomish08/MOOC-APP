import 'package:material_ui/material_ui.dart';

import 'package:notifyloop/data/models/booking.dart';

class PaymentStatus {
  const PaymentStatus({required this.label, required this.color});

  final String label;
  final Color color;

  static const paid = PaymentStatus(
    label: 'Paid',
    color: Color(0xFF2E8B57),
  );
  static const partiallyPaid = PaymentStatus(
    label: 'Partially Paid',
    color: Color(0xFFB87900),
  );
  static const unpaid = PaymentStatus(
    label: 'Unpaid',
    color: Color(0xFF52617C),
  );
  static const overdue = PaymentStatus(
    label: 'Overdue',
    color: Color(0xFFD64545),
  );

  static PaymentStatus forBooking(Booking booking, {DateTime? today}) {
    final date = today ?? DateTime.now();
    final dueDate = booking.paymentDueDate ?? booking.reminderDate;
    final deadlinePassed = DateTime(
      dueDate.year,
      dueDate.month,
      dueDate.day,
    ).isBefore(DateTime(date.year, date.month, date.day));

    if (booking.fee > 0 && booking.balance <= 0) return paid;
    if (booking.balance > 0 && deadlinePassed) return overdue;
    if (booking.paid > 0) return partiallyPaid;
    return unpaid;
  }
}
