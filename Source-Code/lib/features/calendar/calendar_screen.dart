import 'package:material_ui/material_ui.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/features/bookings/booking_category.dart';
import 'package:notifyloop/features/bookings/payment_status.dart';
import 'package:notifyloop/features/bookings/payment_status_badge.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    super.key,
    required this.bookings,
    required this.onBookingTap,
  });

  final List<Booking> bookings;
  final ValueChanged<Booking> onBookingTap;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  static const _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  static const _weekdayLabels = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _hasEventOn(DateTime date) =>
      widget.bookings.any((b) => _isSameDay(b.eventDate, date));

  bool _hasPaymentDueOn(DateTime date) => widget.bookings.any(
    (b) =>
        b.paymentDueDate != null &&
        b.balance > 0 &&
        _isSameDay(b.paymentDueDate!, date),
  );

  List<Booking> _bookingsForDate(DateTime date) => widget.bookings.where((b) {
    final isEvent = _isSameDay(b.eventDate, date);
    final isDue =
        b.paymentDueDate != null && _isSameDay(b.paymentDueDate!, date);
    return isEvent || isDue;
  }).toList();

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + delta);
    });
  }

  void _jumpToToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month);
      _selectedDate = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateUtils.getDaysInMonth(
      _focusedMonth.year,
      _focusedMonth.month,
    );
    final firstWeekdayOffset =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday % 7;
    final totalCells = ((firstWeekdayOffset + daysInMonth + 6) ~/ 7) * 7;
    final selectedBookings = _bookingsForDate(_selectedDate);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 110),
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Calendar',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'See what is coming up at a glance.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: _jumpToToday,
              icon: const Icon(Icons.today_rounded, size: 18),
              label: const Text('Today'),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppTheme.line),
            boxShadow: AppTheme.softShadow,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    onPressed: () => _changeMonth(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final label in _weekdayLabels)
                    Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(color: AppTheme.muted),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: totalCells,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemBuilder: (context, index) {
                  final dayNumber = index - firstWeekdayOffset + 1;
                  if (dayNumber < 1 || dayNumber > daysInMonth) {
                    return const SizedBox.shrink();
                  }
                  final date = DateTime(
                    _focusedMonth.year,
                    _focusedMonth.month,
                    dayNumber,
                  );
                  final isSelected = _isSameDay(date, _selectedDate);
                  final isToday = _isSameDay(date, DateTime.now());
                  final hasEvent = _hasEventOn(date);
                  final hasPaymentDue = _hasPaymentDueOn(date);

                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => _selectedDate = date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.purple
                            : isToday
                            ? AppTheme.purple.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: AppTheme.purple.withValues(alpha: 0.4),
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '$dayNumber',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.black87,
                            ),
                          ),
                          if (hasEvent || hasPaymentDue) ...[
                            const SizedBox(height: 3),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasEvent)
                                  _MarkerDot(
                                    color: isSelected
                                        ? Colors.white
                                        : AppTheme.purple,
                                  ),
                                if (hasEvent && hasPaymentDue)
                                  const SizedBox(width: 3),
                                if (hasPaymentDue)
                                  _MarkerDot(
                                    color: isSelected
                                        ? Colors.amber.shade100
                                        : Colors.amber.shade700,
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _LegendItem(color: AppTheme.purple, label: 'Event'),
                  const SizedBox(width: 18),
                  _LegendItem(
                    color: Colors.amber.shade700,
                    label: 'Payment Due',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '${_monthNames[_selectedDate.month - 1]} ${_selectedDate.day}, ${_selectedDate.year}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (selectedBookings.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.line),
            ),
            child: Row(
              children: [
                Icon(Icons.event_available_rounded, color: AppTheme.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No events or payment deadlines on this date.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.muted,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          for (final booking in selectedBookings)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CalendarBookingCard(
                booking: booking,
                isEventDay: _isSameDay(booking.eventDate, _selectedDate),
                isPaymentDueDay:
                    booking.paymentDueDate != null &&
                    _isSameDay(booking.paymentDueDate!, _selectedDate),
                onTap: () => widget.onBookingTap(booking),
              ),
            ),
      ],
    );
  }
}

class _MarkerDot extends StatelessWidget {
  const _MarkerDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 6,
    height: 6,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _MarkerDot(color: color),
      const SizedBox(width: 6),
      Text(
        label,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: AppTheme.muted,
        ),
      ),
    ],
  );
}

class _CalendarBookingCard extends StatelessWidget {
  const _CalendarBookingCard({
    required this.booking,
    required this.isEventDay,
    required this.isPaymentDueDay,
    required this.onTap,
  });

  final Booking booking;
  final bool isEventDay;
  final bool isPaymentDueDay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final category = BookingCategory.fromId(booking.categoryId);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.line),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.purple.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(category.icon, color: AppTheme.purple),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    booking.clientName,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (isEventDay) 'Event: ${booking.eventType}',
                      if (isPaymentDueDay)
                        'Payment Due: ${booking.balance.toStringAsFixed(0)}',
                    ].join(' • '),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            PaymentStatusBadge(
              status: booking.balance <= 0
                  ? PaymentStatus.paid
                  : booking.paid > 0
                  ? PaymentStatus.partiallyPaid
                  : PaymentStatus.unpaid,
            ),
          ],
        ),
      ),
    );
  }
}
