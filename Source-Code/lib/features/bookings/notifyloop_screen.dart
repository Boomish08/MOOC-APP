import 'package:material_ui/material_ui.dart';

import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/core/widgets/floating_bottom_navigation_bar.dart';
import 'package:notifyloop/core/widgets/notifyloop_logo.dart';
import 'package:notifyloop/data/models/booking.dart';
import 'package:notifyloop/features/bookings/booking_category.dart';
import 'package:notifyloop/features/bookings/payment_status.dart';
import 'package:notifyloop/features/bookings/payment_status_badge.dart';
import 'package:notifyloop/features/calendar/calendar_screen.dart';
import 'package:notifyloop/features/settings/settings_screen.dart';
import 'package:notifyloop/services/notification_service.dart';
import 'package:notifyloop/state/booking_controller.dart';
import 'package:notifyloop/state/settings_controller.dart';

class NotifyloopScreen extends StatefulWidget {
  const NotifyloopScreen({super.key});

  @override
  State<NotifyloopScreen> createState() => _NotifyloopScreenState();
}

class _NotifyloopScreenState extends State<NotifyloopScreen> {
  final BookingController _controller = BookingController();
  final SettingsController _settingsController = SettingsController();
  final NotificationService _notificationService = NotificationService();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_syncNotifications);
    _settingsController.addListener(_syncNotifications);
    _controller.load();
    _settingsController.load();
  }

  void _syncNotifications() {
    if (_controller.loading || _settingsController.loading) return;
    _notificationService.syncBookings(
      _controller.bookings,
      _settingsController.settings,
    );
  }

  @override
  void dispose() {
    _controller.removeListener(_syncNotifications);
    _settingsController.removeListener(_syncNotifications);
    _controller.dispose();
    _settingsController.dispose();
    super.dispose();
  }

  Future<void> _addBooking() async {
    final booking = await _showBookingForm();
    if (booking == null) return;
    await _controller.addBooking(booking);
  }

  Future<Booking?> _showBookingForm({Booking? initialBooking}) =>
      showModalBottomSheet<Booking>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (_) => BookingFormSheet(initialBooking: initialBooking),
      );

  Future<void> _editBooking(Booking booking) async {
    final updated = await _showBookingForm(initialBooking: booking);
    if (updated == null) return;
    await _controller.updateBooking(updated);
  }

  Future<void> _confirmDeleteBooking(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete booking?'),
        content: Text(
          'Remove the booking for ${booking.clientName}? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _controller.deleteBooking(booking.id);
    if (mounted) Navigator.of(context).maybePop();
  }

  Future<void> _recordPayment(Booking booking) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => PaymentDialog(booking: booking),
    );
    if (amount == null || amount <= 0) return;
    await _controller.recordPayment(booking, amount);
  }

  Future<void> _toggleReminder(Booking booking) async {
    await _controller.toggleReminder(booking);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final pages = [
          _HomePage(
            bookings: _controller.bookings,
            loading: _controller.loading,
            onAdd: _addBooking,
            onViewBookings: () => setState(() => _selectedIndex = 1),
            onCalendar: () => setState(() => _selectedIndex = 2),
            onRecordPayment: _recordPayment,
            onPayments: _openPayments,
            onReminders: _openReminders,
          ),
          _BookingsPage(
            bookings: _controller.bookings,
            loading: _controller.loading,
            onOpenBooking: _openBooking,
            onAddBooking: _addBooking,
          ),
          CalendarScreen(
            key: const ValueKey('calendar'),
            bookings: _controller.bookings,
            onBookingTap: _openBooking,
          ),
          SettingsScreen(
            key: const ValueKey('settings'),
            settingsController: _settingsController,
            bookings: _controller.bookings,
            onRestoreBookings: _controller.restoreBookings,
          ),
        ];

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0, 0.025),
                    end: Offset.zero,
                  ).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(_selectedIndex),
                child: pages[_selectedIndex],
              ),
            ),
          ),
          floatingActionButton: _selectedIndex <= 1
              ? FloatingActionButton.extended(
                  onPressed: _addBooking,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('New booking'),
                )
              : null,
          bottomNavigationBar: FloatingBottomNavigationBar(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) =>
                setState(() => _selectedIndex = index),
          ),
        );
      },
    );
  }

  void _openBooking(Booking booking) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final matches = _controller.bookings.where(
              (item) => item.id == booking.id,
            );
            if (matches.isEmpty) {
              return const Scaffold(
                body: Center(
                  child: Text('This booking is no longer available.'),
                ),
              );
            }
            final currentBooking = matches.first;
            return _BookingDetailsScreen(
              booking: currentBooking,
              onEdit: () => _editBooking(currentBooking),
              onDelete: () => _confirmDeleteBooking(currentBooking),
              onRecordPayment: () => _recordPayment(currentBooking),
            );
          },
        ),
      ),
    );
  }

  void _openPayments() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Payments')),
          body: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _PaymentsPage(
              bookings: _controller.bookings,
              loading: _controller.loading,
              onRecordPayment: _recordPayment,
              showHeader: false,
            ),
          ),
        ),
      ),
    );
  }

  void _openReminders() {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Reminders')),
          body: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => _RemindersPage(
              bookings: _controller.bookings,
              loading: _controller.loading,
              onToggle: _toggleReminder,
              showHeader: false,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomePage extends StatelessWidget {
  const _HomePage({
    required this.bookings,
    required this.loading,
    required this.onAdd,
    required this.onViewBookings,
    required this.onCalendar,
    required this.onRecordPayment,
    required this.onPayments,
    required this.onReminders,
  });

  final List<Booking> bookings;
  final bool loading;
  final VoidCallback onAdd;
  final VoidCallback onViewBookings;
  final VoidCallback onCalendar;
  final ValueChanged<Booking> onRecordPayment;
  final VoidCallback onPayments;
  final VoidCallback onReminders;

  @override
  Widget build(BuildContext context) {
    final upcoming = bookings
        .where((booking) => !booking.eventDate.isBefore(DateTime.now()))
        .length;
    final upcomingBookings =
        bookings
            .where((booking) => !booking.eventDate.isBefore(DateTime.now()))
            .toList()
          ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    final paymentDeadlines =
        bookings.where((booking) => booking.balance > 0).toList()..sort(
          (a, b) => (a.paymentDueDate ?? a.reminderDate).compareTo(
            b.paymentDueDate ?? b.reminderDate,
          ),
        );
    final collected = bookings.fold<double>(
      0,
      (total, booking) => total + booking.paid,
    );
    final outstandingCount = bookings
        .where((booking) => booking.balance > 0)
        .length;
    final openReminders = bookings
        .where((booking) => !booking.reminderDone)
        .length;
    final outstanding = bookings.fold<double>(
      0,
      (total, booking) => total + booking.balance,
    );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 104),
        children: [
          const _BrandHeader(),
          const SizedBox(height: 28),
          Text(
            _greeting(),
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            'Your event calendar, all in one place.',
            style: Theme.of(context).textTheme.bodyLarge
                ?.copyWith(color: AppTheme.muted),
          ),
          const SizedBox(height: 22),
          _DashboardMetricsHero(
            totalBookings: bookings.length,
            upcomingEvents: upcoming,
            outstanding: outstanding,
            collected: collected,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  title: 'Add booking',
                  subtitle: 'Plan a new event',
                  icon: Icons.add_circle_outline_rounded,
                  onTap: onAdd,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  title: 'Calendar',
                  subtitle: 'Browse event dates',
                  icon: Icons.calendar_month_outlined,
                  onTap: onCalendar,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _QuickActionCard(
                  title: 'Payments',
                  subtitle: '$outstandingCount to follow up',
                  icon: Icons.account_balance_wallet_outlined,
                  onTap: onPayments,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickActionCard(
                  title: 'Reminders',
                  subtitle: '$openReminders to check',
                  icon: Icons.notifications_active_outlined,
                  onTap: onReminders,
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Upcoming events',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (upcomingBookings.isNotEmpty)
                TextButton(
                  onPressed: onViewBookings,
                  child: const Text('See all'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            )
          else if (upcomingBookings.isEmpty)
            _DashboardEmptyPanel(
              icon: Icons.event_available_rounded,
              title: 'Your calendar is clear',
              message: bookings.isEmpty
                  ? 'Add your first event and it will show up here.'
                  : 'No upcoming events yet. Past bookings are still in your list.',
              actionLabel: 'Add booking',
              onAction: onAdd,
            )
          else
            ...upcomingBookings
                .take(3)
                .map((booking) => _DashboardEventCard(booking: booking)),
          const SizedBox(height: 26),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Payment deadlines',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (paymentDeadlines.isNotEmpty)
                TextButton(onPressed: onPayments, child: const Text('See all')),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Outstanding balances, ordered by reminder date.',
            style: TextStyle(color: AppTheme.muted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          if (loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (paymentDeadlines.isEmpty)
            _DashboardEmptyPanel(
              icon: Icons.task_alt_rounded,
              title: 'You’re all caught up',
              message: bookings.isEmpty
                  ? 'Payment deadlines will appear when you add a booking.'
                  : 'There are no outstanding balances to follow up.',
            )
          else
            ...paymentDeadlines
                .take(3)
                .map(
                  (booking) => _DashboardPaymentCard(
                    booking: booking,
                    onRecordPayment: () => onRecordPayment(booking),
                  ),
                ),
        ],
      ),
    );
  }
}

class _BookingsPage extends StatefulWidget {
  const _BookingsPage({
    required this.bookings,
    required this.loading,
    required this.onOpenBooking,
    required this.onAddBooking,
  });

  final List<Booking> bookings;
  final bool loading;
  final ValueChanged<Booking> onOpenBooking;
  final VoidCallback onAddBooking;

  @override
  State<_BookingsPage> createState() => _BookingsPageState();
}

class _BookingsPageState extends State<_BookingsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedQuery = _query.trim().toLowerCase();
    final matches = widget.bookings.where((booking) {
      if (normalizedQuery.isEmpty) return true;
      final category = BookingCategory.fromId(booking.categoryId).label;
      final searchable = [
        booking.clientName,
        booking.eventType,
        booking.venue,
        category,
        _date(booking.eventDate),
        _money(booking.fee),
        _money(booking.paid),
        _money(booking.balance),
        PaymentStatus.forBooking(booking).label,
      ].join(' ').toLowerCase();
      return searchable.contains(normalizedQuery);
    }).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 104),
        children: [
          const _BrandHeader(),
          const SizedBox(height: 28),
          Text(
            'Bookings',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'All your event details, dates and balances.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Search client, category, date or status',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear search',
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          if (widget.loading)
            const Center(child: CircularProgressIndicator())
          else if (widget.bookings.isEmpty)
            _DashboardEmptyPanel(
              icon: Icons.event_note_rounded,
              title: 'No bookings yet',
              message: 'Add your first client event to get started.',
              actionLabel: 'Add booking',
              onAction: widget.onAddBooking,
            )
          else if (matches.isEmpty)
            const _EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matching bookings',
              message: 'Try another client name, category, date or status.',
            )
          else
            ...matches.map(
              (booking) => _TappableBookingCard(
                booking: booking,
                onTap: () => widget.onOpenBooking(booking),
              ),
            ),
        ],
      ),
    );
  }
}

class _TappableBookingCard extends StatelessWidget {
  const _TappableBookingCard({required this.booking, required this.onTap});

  final Booking booking;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: _BookingCard(booking: booking),
    ),
  );
}

class _BookingDetailsScreen extends StatelessWidget {
  const _BookingDetailsScreen({
    required this.booking,
    required this.onEdit,
    required this.onDelete,
    required this.onRecordPayment,
  });

  final Booking booking;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onRecordPayment;

  @override
  Widget build(BuildContext context) {
    final status = PaymentStatus.forBooking(booking);
    final category = BookingCategory.fromId(booking.categoryId);
    final paymentHistory = [...booking.paymentHistory]
      ..sort((a, b) {
        if (a.date == null) return b.date == null ? 0 : 1;
        if (b.date == null) return -1;
        return b.date!.compareTo(a.date!);
      });
    final hasLegacyPaidAmount = booking.paid > 0 && paymentHistory.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Booking details'),
        actions: [
          IconButton(
            tooltip: 'Edit booking',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Delete booking',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.line),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: category.pastel,
                        borderRadius: BorderRadius.circular(17),
                      ),
                      child: Icon(
                        category.icon,
                        color: category.foreground,
                        size: 27,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.clientName,
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(
                                  color: AppTheme.navy,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            booking.eventType,
                            style: const TextStyle(color: AppTheme.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _CategoryBadge(category: category),
                    PaymentStatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: 18),
                _DetailRow(
                  icon: Icons.calendar_month_outlined,
                  label: 'Event date',
                  value: _date(booking.eventDate),
                ),
                const SizedBox(height: 13),
                _DetailRow(
                  icon: Icons.location_on_outlined,
                  label: 'Venue',
                  value: booking.venue,
                ),
                const SizedBox(height: 13),
                _DetailRow(
                  icon: Icons.notifications_active_outlined,
                  label: 'Reminder',
                  value: _date(booking.reminderDate),
                ),
                const SizedBox(height: 13),
                _DetailRow(
                  icon: Icons.payments_outlined,
                  label: 'Payment due',
                  value: _date(booking.paymentDueDate ?? booking.reminderDate),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppTheme.navy, AppTheme.purple],
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Payment summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 16),
                _PaymentSummaryRow(
                  label: 'Total price',
                  value: _money(booking.fee),
                ),
                const SizedBox(height: 10),
                _PaymentSummaryRow(label: 'Paid', value: _money(booking.paid)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    color: Colors.white.withValues(alpha: .25),
                  ),
                ),
                _PaymentSummaryRow(
                  label: 'Balance due',
                  value: _money(booking.balance),
                  emphasized: true,
                ),
                if (booking.balance > 0) ...[
                  const SizedBox(height: 15),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: onRecordPayment,
                      icon: const Icon(Icons.add_card_rounded),
                      label: const Text('Record payment'),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          Text(
            'Payment history',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (paymentHistory.isEmpty && !hasLegacyPaidAmount)
            const _DashboardEmptyPanel(
              icon: Icons.receipt_long_outlined,
              title: 'No payments recorded',
              message: 'Payments for this booking will appear here.',
            )
          else ...[
            if (hasLegacyPaidAmount)
              _PaymentHistoryCard(
                title: 'Previously recorded payment',
                dateLabel: 'Date not available for this older booking',
                amount: booking.paid,
              ),
            ...paymentHistory.map(
              (payment) => _PaymentHistoryCard(
                title: payment.note.isEmpty ? 'Payment received' : payment.note,
                dateLabel: payment.date == null
                    ? 'Date unavailable for this older booking'
                    : _date(payment.date!),
                amount: payment.amount,
              ),
            ),
          ],
          if (booking.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'Notes',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppTheme.line),
                boxShadow: AppTheme.softShadow,
              ),
              child: Text(
                booking.notes,
                style: const TextStyle(color: AppTheme.navy, height: 1.45),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CategoryBadge extends StatelessWidget {
  const _CategoryBadge({required this.category});

  final BookingCategory category;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      color: category.pastel,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(category.icon, size: 13, color: category.foreground),
        const SizedBox(width: 5),
        Text(
          category.label,
          style: TextStyle(
            color: category.foreground,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppTheme.purple),
      const SizedBox(width: 10),
      Expanded(
        child: Text(label, style: const TextStyle(color: AppTheme.muted)),
      ),
      Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style: const TextStyle(
            color: AppTheme.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class _PaymentSummaryRow extends StatelessWidget {
  const _PaymentSummaryRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: emphasized ? 1 : .76),
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w500,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          color: Colors.white,
          fontSize: emphasized ? 19 : 15,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _PaymentHistoryCard extends StatelessWidget {
  const _PaymentHistoryCard({
    required this.title,
    required this.dateLabel,
    required this.amount,
  });

  final String title;
  final String dateLabel;
  final double amount;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: AppTheme.line),
    ),
    child: Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: PaymentStatus.paid.color.withValues(alpha: .10),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check_rounded,
            color: PaymentStatus.paid.color,
            size: 19,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                dateLabel,
                style: const TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        Text(
          _money(amount),
          style: TextStyle(
            color: PaymentStatus.paid.color,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}

class _PaymentsPage extends StatelessWidget {
  const _PaymentsPage({
    required this.bookings,
    required this.loading,
    required this.onRecordPayment,
    this.showHeader = true,
  });

  final List<Booking> bookings;
  final bool loading;
  final ValueChanged<Booking> onRecordPayment;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final due = bookings.where((booking) => booking.balance > 0).toList();
    return _SectionPage(
      title: 'Payments',
      subtitle: 'Keep every payment in view.',
      loading: loading,
      isEmpty: due.isEmpty,
      emptyTitle: 'All clear for now',
      emptyMessage: bookings.isEmpty
          ? 'Add a booking to start tracking deposits and balances.'
          : 'You have no outstanding balances.',
      emptyIcon: Icons.payments_outlined,
      showHeader: showHeader,
      children: due
          .map(
            (booking) => _BookingCard(
              booking: booking,
              trailing: TextButton(
                onPressed: () => onRecordPayment(booking),
                child: const Text('Record payment'),
              ),
            ),
          )
          .toList(),
    );
  }
}

class _RemindersPage extends StatelessWidget {
  const _RemindersPage({
    required this.bookings,
    required this.loading,
    required this.onToggle,
    this.showHeader = true,
  });

  final List<Booking> bookings;
  final bool loading;
  final ValueChanged<Booking> onToggle;
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    final reminders = [...bookings]
      ..sort((a, b) => a.reminderDate.compareTo(b.reminderDate));
    return _SectionPage(
      title: 'Reminders',
      subtitle: 'A little nudge before every big day.',
      loading: loading,
      isEmpty: reminders.isEmpty,
      emptyTitle: 'Nothing on your list',
      emptyMessage: 'Reminders you add to bookings will show up here.',
      emptyIcon: Icons.notifications_none_rounded,
      showHeader: showHeader,
      children: reminders
          .map(
            (booking) => _ReminderCard(
              booking: booking,
              onToggle: () => onToggle(booking),
            ),
          )
          .toList(),
    );
  }
}

class _SectionPage extends StatelessWidget {
  const _SectionPage({
    required this.title,
    required this.subtitle,
    required this.loading,
    required this.isEmpty,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.children,
    this.showHeader = true,
  });

  final String title;
  final String subtitle;
  final bool loading;
  final bool isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final List<Widget> children;
  final bool showHeader;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
      children: [
        if (showHeader) ...[
          const _BrandHeader(),
          const SizedBox(height: 32),
          Text(
            title,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(color: AppTheme.muted)),
        ] else ...[
          Text(subtitle, style: const TextStyle(color: AppTheme.muted)),
        ],
        const SizedBox(height: 26),
        if (loading)
          const Center(child: CircularProgressIndicator())
        else if (isEmpty)
          _EmptyState(icon: emptyIcon, title: emptyTitle, message: emptyMessage)
        else
          ...children,
      ],
    ),
  );
}

class _CalendarPage extends StatefulWidget {
  const _CalendarPage({required this.bookings, required this.loading});

  final List<Booking> bookings;
  final bool loading;

  @override
  State<_CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<_CalendarPage> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime.now();

  bool _isSameDay(DateTime first, DateTime second) =>
      first.year == second.year &&
      first.month == second.month &&
      first.day == second.day;

  void _changeMonth(int amount) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + amount,
      );
      _selectedDate = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final firstOfMonth = DateTime(_visibleMonth.year, _visibleMonth.month);
    final gridStart = firstOfMonth.subtract(
      Duration(days: firstOfMonth.weekday - 1),
    );
    final dates = List.generate(
      42,
      (index) => gridStart.add(Duration(days: index)),
    );
    final selectedBookings = widget.bookings
        .where((booking) => _isSameDay(booking.eventDate, _selectedDate))
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
        children: [
          const _BrandHeader(),
          const SizedBox(height: 26),
          Text(
            'Calendar',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'See what is coming up at a glance.',
            style: TextStyle(color: AppTheme.muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppTheme.line),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Text(
                      '${_fullMonth(_visibleMonth.month)} ${_visibleMonth.year}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Previous month',
                      onPressed: () => _changeMonth(-1),
                      icon: const Icon(Icons.chevron_left_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                    IconButton(
                      tooltip: 'Next month',
                      onPressed: () => _changeMonth(1),
                      icon: const Icon(Icons.chevron_right_rounded),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: const ['M', 'T', 'W', 'T', 'F', 'S', 'S']
                      .map(
                        (day) => Expanded(
                          child: Center(
                            child: Text(
                              day,
                              style: const TextStyle(
                                color: AppTheme.muted,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: dates.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent: 46,
                  ),
                  itemBuilder: (context, index) {
                    final date = dates[index];
                    final inMonth = date.month == _visibleMonth.month;
                    final selected = _isSameDay(date, _selectedDate);
                    final hasBooking = widget.bookings.any(
                      (booking) => _isSameDay(booking.eventDate, date),
                    );
                    return InkWell(
                      onTap: () => setState(() {
                        _selectedDate = date;
                        if (!inMonth) {
                          _visibleMonth = DateTime(date.year, date.month);
                        }
                      }),
                      borderRadius: BorderRadius.circular(14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? AppTheme.purple : null,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${date.day}',
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : inMonth
                                    ? AppTheme.navy
                                    : AppTheme.muted.withValues(alpha: .5),
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              color: hasBooking
                                  ? (selected ? AppTheme.pink : AppTheme.purple)
                                  : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            _date(_selectedDate),
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          if (widget.loading)
            const Center(child: CircularProgressIndicator())
          else if (selectedBookings.isEmpty)
            const _EmptyState(
              icon: Icons.event_available_rounded,
              title: 'Nothing scheduled',
              message: 'Bookings on this date will appear here.',
            )
          else
            ...selectedBookings.map(
              (booking) => _BookingCard(booking: booking),
            ),
        ],
      ),
    );
  }
}

class _SettingsPage extends StatelessWidget {
  const _SettingsPage({required this.onPayments, required this.onReminders});

  final VoidCallback onPayments;
  final VoidCallback onReminders;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 112),
      children: [
        const _BrandHeader(),
        const SizedBox(height: 28),
        Text(
          'Settings',
          style: Theme.of(context).textTheme.headlineSmall
              ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Manage your workspace preferences.',
          style: TextStyle(color: AppTheme.muted),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.line),
            boxShadow: AppTheme.softShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.purple.withValues(alpha: .10),
                  shape: BoxShape.circle,
                ),
                child: const Text(
                  'N',
                  style: TextStyle(
                    color: AppTheme.purple,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Event professional',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppTheme.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  const Text(
                    'Your Notifyloop workspace',
                    style: TextStyle(color: AppTheme.muted, fontSize: 12),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(
          'Manage',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        _SettingsActionTile(
          icon: Icons.account_balance_wallet_outlined,
          title: 'Payments',
          subtitle: 'Review deposits and balances due',
          onTap: onPayments,
        ),
        _SettingsActionTile(
          icon: Icons.notifications_active_outlined,
          title: 'Reminders',
          subtitle: 'Review upcoming follow-ups',
          onTap: onReminders,
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.line),
          ),
          child: const Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: AppTheme.purple),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Your bookings are saved on this device.',
                  style: TextStyle(color: AppTheme.navy, height: 1.35),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SettingsActionTile extends StatelessWidget {
  const _SettingsActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.softShadow,
    ),
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Icon(icon, color: AppTheme.purple),
        title: Text(
          title,
          style: const TextStyle(
            color: AppTheme.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
      ),
    ),
  );
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const NotifyloopLogo(size: 42),
      const SizedBox(width: 11),
      Text(
        'notifyloop',
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: AppTheme.navy,
          fontWeight: FontWeight.w900,
          letterSpacing: -.7,
        ),
      ),
      const Spacer(),
      Container(
        width: 42,
        height: 42,
        decoration: const BoxDecoration(
          color: AppTheme.navy,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: const Text(
          'N',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ),
    ],
  );
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.line),
          boxShadow: AppTheme.softShadow,
        ),
        child: Row(
          children: [
            Icon(icon, color: AppTheme.purple, size: 22),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppTheme.navy,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppTheme.muted, fontSize: 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _DashboardEmptyPanel extends StatelessWidget {
  const _DashboardEmptyPanel({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.softShadow,
    ),
    child: Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppTheme.purple.withValues(alpha: .09),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppTheme.purple, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                message,
                style: const TextStyle(
                  color: AppTheme.muted,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 7),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      minimumSize: Size.zero,
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(actionLabel!),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _DashboardEventCard extends StatelessWidget {
  const _DashboardEventCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final category = BookingCategory.fromId(booking.categoryId);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 48,
            decoration: BoxDecoration(
              color: category.pastel,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  _month(booking.eventDate.month).toUpperCase(),
                  style: TextStyle(
                    color: category.foreground,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${booking.eventDate.day}',
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                PaymentStatusBadge(status: PaymentStatus.forBooking(booking)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.clientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Icon(category.icon, size: 13, color: category.foreground),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        '${category.label} · ${booking.eventType} · ${booking.venue}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
        ],
      ),
    );
  }
}

class _DashboardPaymentCard extends StatelessWidget {
  const _DashboardPaymentCard({
    required this.booking,
    required this.onRecordPayment,
  });

  final Booking booking;
  final VoidCallback onRecordPayment;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(14, 13, 10, 13),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.softShadow,
    ),
    child: Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.pink.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(
            Icons.payments_outlined,
            color: AppTheme.purple,
            size: 20,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.clientName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Due ${_date(booking.paymentDueDate ?? booking.reminderDate)}',
                style: const TextStyle(color: AppTheme.muted, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _money(booking.balance),
              style: const TextStyle(
                color: AppTheme.navy,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
            TextButton(
              onPressed: onRecordPayment,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.only(top: 3),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text('Record'),
            ),
          ],
        ),
      ],
    ),
  );
}

class _DashboardMetricsHero extends StatelessWidget {
  const _DashboardMetricsHero({
    required this.totalBookings,
    required this.upcomingEvents,
    required this.outstanding,
    required this.collected,
  });

  final int totalBookings;
  final int upcomingEvents;
  final double outstanding;
  final double collected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 17),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppTheme.navy, AppTheme.purple],
      ),
      borderRadius: BorderRadius.circular(24),
      boxShadow: [
        BoxShadow(
          color: AppTheme.navy.withValues(alpha: .20),
          blurRadius: 22,
          offset: const Offset(0, 10),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Your business at a glance',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white.withValues(alpha: .76),
              size: 19,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _HeroMetric(
                label: 'Total bookings',
                value: '$totalBookings',
                icon: Icons.event_note_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HeroMetric(
                label: 'Upcoming events',
                value: '$upcomingEvents',
                icon: Icons.event_available_rounded,
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Divider(height: 1, color: Colors.white.withValues(alpha: .22)),
        ),
        Row(
          children: [
            Expanded(
              child: _HeroMetric(
                label: 'Outstanding',
                value: _money(outstanding),
                icon: Icons.arrow_upward_rounded,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _HeroMetric(
                label: 'Collected',
                value: _money(collected),
                icon: Icons.check_circle_outline_rounded,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: Colors.white.withValues(alpha: .76), size: 18),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .76),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -.3,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 18),
    child: Column(
      children: [
        Icon(icon, color: AppTheme.purple, size: 42),
        const SizedBox(height: 14),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: AppTheme.navy, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 7),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTheme.muted, height: 1.4),
        ),
      ],
    ),
  );
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, this.trailing});

  final Booking booking;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final progress = booking.fee == 0 ? 0.0 : booking.paid / booking.fee;
    final category = BookingCategory.fromId(booking.categoryId);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: category.pastel,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(category.icon, color: category.foreground),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      booking.clientName,
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${booking.eventType} · ${_date(booking.eventDate)}',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: category.pastel,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        category.label,
                        style: TextStyle(
                          color: category.foreground,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    PaymentStatusBadge(
                      status: PaymentStatus.forBooking(booking),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              const Icon(
                Icons.location_on_outlined,
                size: 16,
                color: AppTheme.muted,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  booking.venue,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.muted, fontSize: 12),
                ),
              ),
              Text(
                '${(progress * 100).round()}% paid',
                style: const TextStyle(
                  color: AppTheme.purple,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (booking.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              booking.notes,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.muted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0, 1),
              minHeight: 6,
              backgroundColor: AppTheme.purple.withValues(alpha: .10),
              color: AppTheme.purple,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                '${_money(booking.fee)} total',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
              const SizedBox(width: 10),
              Text(
                '${_money(booking.paid)} paid',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
              const Spacer(),
              Text(
                '${_money(booking.balance)} due',
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          if (trailing != null) ...[
            const SizedBox(height: 6),
            Align(alignment: Alignment.centerRight, child: trailing!),
          ],
        ],
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  const _ReminderCard({required this.booking, required this.onToggle});

  final Booking booking;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.softShadow,
    ),
    child: Row(
      children: [
        Checkbox(value: booking.reminderDone, onChanged: (_) => onToggle()),
        const SizedBox(width: 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                booking.clientName,
                style: const TextStyle(
                  color: AppTheme.navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${booking.eventType} · ${_date(booking.reminderDate)}',
                style: const TextStyle(color: AppTheme.muted, fontSize: 12),
              ),
            ],
          ),
        ),
        if (booking.reminderDone)
          const Icon(
            Icons.check_circle_rounded,
            color: AppTheme.purple,
            size: 20,
          ),
      ],
    ),
  );
}

class BookingFormSheet extends StatefulWidget {
  const BookingFormSheet({super.key, this.initialBooking});

  final Booking? initialBooking;

  @override
  State<BookingFormSheet> createState() => _BookingFormSheetState();
}

class _BookingFormSheetState extends State<BookingFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _clientController = TextEditingController();
  final _eventController = TextEditingController();
  final _venueController = TextEditingController();
  final _feeController = TextEditingController();
  final _paidController = TextEditingController(text: '0');
  final _notesController = TextEditingController();
  String _selectedCategoryId = BookingCategory.other.id;
  DateTime _eventDate = DateTime.now().add(const Duration(days: 30));
  DateTime _reminderDate = DateTime.now().add(const Duration(days: 23));
  DateTime _paymentDueDate = DateTime.now().add(const Duration(days: 14));
  String? _dateValidationMessage;

  @override
  void initState() {
    super.initState();
    final booking = widget.initialBooking;
    if (booking == null) return;
    _clientController.text = booking.clientName;
    _eventController.text = booking.eventType;
    _venueController.text = booking.venue;
    _feeController.text = _amountInput(booking.fee);
    _paidController.text = _amountInput(booking.paid);
    _notesController.text = booking.notes;
    _selectedCategoryId = BookingCategory.fromId(booking.categoryId).id;
    _eventDate = booking.eventDate;
    _reminderDate = booking.reminderDate;
    _paymentDueDate = booking.paymentDueDate ?? booking.reminderDate;
  }

  String _amountInput(double amount) =>
      amount == amount.roundToDouble() ? amount.toStringAsFixed(0) : '$amount';

  @override
  void dispose() {
    _clientController.dispose();
    _eventController.dispose();
    _venueController.dispose();
    _feeController.dispose();
    _paidController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({
    required bool reminder,
    bool paymentDue = false,
  }) async {
    final initialDate = paymentDue
        ? _paymentDueDate
        : reminder
        ? _reminderDate
        : _eventDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _dateValidationMessage = null;
      if (paymentDue) {
        _paymentDueDate = selected;
      } else if (reminder) {
        _reminderDate = selected;
      } else {
        _eventDate = selected;
        if (_reminderDate.isAfter(_eventDate)) _reminderDate = _eventDate;
      }
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final today = DateTime.now();
    final eventDay = DateTime(
      _eventDate.year,
      _eventDate.month,
      _eventDate.day,
    );
    final todayDay = DateTime(today.year, today.month, today.day);
    if (widget.initialBooking == null && eventDay.isBefore(todayDay)) {
      setState(
        () => _dateValidationMessage = 'Choose today or a future event date.',
      );
      return;
    }
    if (_paymentDueDate.isBefore(DateTime(2020)) ||
        _paymentDueDate.isAfter(DateTime(2100, 12, 31))) {
      setState(
        () => _dateValidationMessage = 'Choose a valid payment due date.',
      );
      return;
    }
    final reminderDay = DateTime(
      _reminderDate.year,
      _reminderDate.month,
      _reminderDate.day,
    );
    if (reminderDay.isAfter(eventDay)) {
      setState(
        () => _dateValidationMessage =
            'The reminder must be on or before the event date.',
      );
      return;
    }
    final fee = double.parse(_feeController.text.trim());
    final paid = double.tryParse(_paidController.text.trim()) ?? 0;
    if (paid > fee) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The deposit cannot be greater than the fee.'),
        ),
      );
      return;
    }
    final bookingId =
        widget.initialBooking?.id ??
        DateTime.now().microsecondsSinceEpoch.toString();
    final initialHistory =
        widget.initialBooking?.paymentHistory ??
        (paid > 0
            ? [
                PaymentEntry(
                  id: DateTime.now().microsecondsSinceEpoch.toString(),
                  amount: paid,
                  date: DateTime.now(),
                  note: 'Advance payment',
                ),
              ]
            : const <PaymentEntry>[]);
    Navigator.of(context).pop(
      Booking(
        id: bookingId,
        clientName: _clientController.text.trim(),
        eventType: _eventController.text.trim(),
        venue: _venueController.text.trim(),
        eventDate: _eventDate,
        reminderDate: _reminderDate,
        paymentDueDate: _paymentDueDate,
        fee: fee,
        paid: paid,
        categoryId: _selectedCategoryId,
        notes: _notesController.text.trim(),
        paymentHistory: initialHistory,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppTheme.line),
              boxShadow: AppTheme.softShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  widget.initialBooking == null
                      ? 'New booking'
                      : 'Edit booking',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Keep the important details together.',
                  style: TextStyle(color: AppTheme.muted),
                ),
                const SizedBox(height: 20),
                _FormField(
                  controller: _clientController,
                  label: 'Client name',
                  icon: Icons.person_outline_rounded,
                ),
                const SizedBox(height: 12),
                Text(
                  'Service category',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BookingCategory.values.map((category) {
                    final selected = _selectedCategoryId == category.id;
                    return ChoiceChip(
                      selected: selected,
                      showCheckmark: false,
                      avatar: Icon(
                        category.icon,
                        size: 16,
                        color: category.foreground,
                      ),
                      label: Text(category.label),
                      labelStyle: TextStyle(
                        color: category.foreground,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      selectedColor: category.pastel,
                      backgroundColor: Colors.white,
                      side: BorderSide(
                        color: selected ? category.foreground : AppTheme.line,
                        width: selected ? 1.2 : 1,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = category.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                _FormField(
                  controller: _eventController,
                  label: 'Event type',
                  icon: Icons.celebration_outlined,
                ),
                const SizedBox(height: 12),
                _FormField(
                  controller: _venueController,
                  label: 'Venue or location',
                  icon: Icons.location_on_outlined,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _DateField(
                        label: 'Event date',
                        date: _eventDate,
                        onTap: () => _pickDate(reminder: false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _DateField(
                        label: 'Payment due',
                        date: _paymentDueDate,
                        onTap: () =>
                            _pickDate(reminder: false, paymentDue: true),
                      ),
                    ),
                  ],
                ),
                if (_dateValidationMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    _dateValidationMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _DateField(
                  label: 'Reminder date',
                  date: _reminderDate,
                  onTap: () => _pickDate(reminder: true),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _FormField(
                        controller: _feeController,
                        label: 'Total price',
                        icon: Icons.attach_money_rounded,
                        numeric: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _FormField(
                        controller: _paidController,
                        label: 'Advance paid',
                        icon: Icons.check_circle_outline_rounded,
                        numeric: true,
                        readOnly: widget.initialBooking != null,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    alignLabelWithHint: true,
                    prefixIcon: Padding(
                      padding: EdgeInsets.only(bottom: 48),
                      child: Icon(Icons.notes_rounded, size: 20),
                    ),
                  ),
                ),
                if (widget.initialBooking != null) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'Use Record payment in booking details to add payments to history.',
                    style: TextStyle(color: AppTheme.muted, fontSize: 11),
                  ),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _submit,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 13),
                      child: Text('Save booking'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FormField extends StatelessWidget {
  const _FormField({
    required this.controller,
    required this.label,
    required this.icon,
    this.numeric = false,
    this.readOnly = false,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool numeric;
  final bool readOnly;

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    readOnly: readOnly,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    validator: (value) {
      if (value == null || value.trim().isEmpty) return 'Required';
      if (numeric &&
          (double.tryParse(value.trim()) == null ||
              double.parse(value.trim()) < 0)) {
        return 'Enter a valid amount';
      }
      return null;
    },
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, size: 20),
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.calendar_today_rounded, size: 18),
      ),
      child: Text(_date(date), style: const TextStyle(fontSize: 12)),
    ),
  );
}

class PaymentDialog extends StatefulWidget {
  const PaymentDialog({super.key, required this.booking});

  final Booking booking;

  @override
  State<PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends State<PaymentDialog> {
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Record a payment'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Balance due: ${_money(widget.booking.balance)}'),
        const SizedBox(height: 14),
        TextField(
          controller: _amountController,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Amount received',
            prefixText: '\$ ',
          ),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final amount = double.tryParse(_amountController.text.trim());
          if (amount == null ||
              amount <= 0 ||
              amount > widget.booking.balance) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Enter an amount up to the balance due.'),
              ),
            );
            return;
          }
          Navigator.pop(context, amount);
        },
        child: const Text('Save payment'),
      ),
    ],
  );
}

String _money(double value) => '\$${value.toStringAsFixed(2)}';

String _date(DateTime date) =>
    '${_month(date.month)} ${date.day}, ${date.year}';

String _month(int month) => const [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
][month - 1];

String _fullMonth(int month) => const [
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
][month - 1];

String _greeting() {
  final hour = DateTime.now().hour;
  if (hour < 12) return 'Good morning';
  if (hour < 17) return 'Good afternoon';
  return 'Good evening';
}
