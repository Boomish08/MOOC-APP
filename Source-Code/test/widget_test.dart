import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:notifyloop/core/app.dart';
import 'package:notifyloop/core/splash_screen.dart';

void main() {
  testWidgets('Notifyloop starts with an empty booking list', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NotifyloopApp());
    expect(find.byType(NotifyloopSplashScreen), findsOneWidget);
    expect(find.text('Every event, in sync.'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(
      find.text('Every booking, beautifully in one place.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();

    expect(find.text('notifyloop'), findsOneWidget);
    expect(find.text('Add booking'), findsOneWidget);
    expect(find.text('Payments'), findsWidgets);
    expect(find.text('Reminders'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Bookings'), findsOneWidget);
    expect(find.text('Calendar'), findsWidgets);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Your business at a glance'), findsOneWidget);
    expect(find.text('Total bookings'), findsOneWidget);
    expect(find.text('Outstanding'), findsOneWidget);
    expect(find.text('Collected'), findsOneWidget);
    expect(find.text('\$0.00'), findsNWidgets(2));
    await tester.scrollUntilVisible(find.text('Your calendar is clear'), 280);
    expect(find.text('Upcoming events'), findsWidgets);
    expect(find.text('Your calendar is clear'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Payment deadlines'), 280);
    expect(find.text('Payment deadlines'), findsOneWidget);
    expect(find.text('You’re all caught up'), findsOneWidget);
    expect(find.text('Sample booking'), findsNothing);
  });

  testWidgets('onboarding pages lead to the app with Get started', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const NotifyloopApp());
    await tester.pumpAndSettle();

    expect(
      find.text('Every booking, beautifully in one place.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text("Know what's paid and what's due."), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(
      find.text('Never miss a celebration or a due date.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Your business at a glance'), findsOneWidget);
  });

  testWidgets('floating navigation opens each primary section', (tester) async {
    SharedPreferences.setMockInitialValues({
      'notifyloop.onboarding.completed.v1': true,
    });
    await tester.pumpWidget(const NotifyloopApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bookings'));
    await tester.pumpAndSettle();
    expect(
      find.text('All your event details, dates and balances.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Calendar').first);
    await tester.pumpAndSettle();
    expect(find.text('See what is coming up at a glance.'), findsOneWidget);

    await tester.tap(find.text('Settings').first);
    await tester.pumpAndSettle();
    expect(find.text('Manage your workspace preferences.'), findsOneWidget);
  });

  testWidgets('booking form offers service categories and saves selection', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'notifyloop.onboarding.completed.v1': true,
    });
    await tester.pumpWidget(const NotifyloopApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New booking'));
    await tester.pumpAndSettle();

    for (final category in [
      'Wedding',
      'Birthday',
      'Corporate',
      'Party',
      'Other',
    ]) {
      expect(find.text(category), findsOneWidget);
    }
    await tester.tap(find.text('Wedding'));

    await tester.enterText(find.byType(TextFormField).at(0), 'Alex Client');
    await tester.enterText(find.byType(TextFormField).at(1), 'Planning');
    await tester.enterText(find.byType(TextFormField).at(2), 'Garden Hall');
    await tester.enterText(find.byType(TextFormField).at(3), '1000');
    await tester.enterText(
      find.byType(TextFormField).at(5),
      'Confirm floral delivery.',
    );
    await tester.ensureVisible(find.text('Save booking'));
    await tester.tap(find.text('Save booking'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    expect(find.text('Wedding'), findsOneWidget);
    expect(find.text('Confirm floral delivery.'), findsOneWidget);
    expect(find.text('Alex Client'), findsWidgets);
  });

  testWidgets('search, details, payments, editing and deletion work together', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'notifyloop.onboarding.completed.v1': true,
    });
    await tester.pumpWidget(const NotifyloopApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('New booking'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Morgan Client');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'Wedding planning',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'Rose Garden');
    await tester.enterText(find.byType(TextFormField).at(3), '800');
    await tester.enterText(find.byType(TextFormField).at(4), '200');
    await tester.enterText(find.byType(TextFormField).at(5), 'First notes');
    await tester.ensureVisible(find.text('Save booking'));
    await tester.tap(find.text('Save booking'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bookings').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Morgan Client');
    expect(find.text('Morgan Client'), findsNWidgets(2));
    final bookingResult = find.text('Morgan Client').last;
    await tester.ensureVisible(bookingResult);
    await tester.tap(bookingResult);
    await tester.pumpAndSettle();

    expect(find.text('Booking details'), findsOneWidget);
    expect(find.text('Partially Paid'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Payment history'), 240);
    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('Advance payment'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Record payment'), -240);
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '300');
    await tester.tap(find.text('Save payment'));
    await tester.pumpAndSettle();
    expect(find.text('Additional payment'), findsOneWidget);
    expect(find.text(r'$500.00'), findsWidgets);

    await tester.tap(find.byTooltip('Edit booking'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(5), 'Updated notes');
    await tester.ensureVisible(find.text('Save booking'));
    await tester.tap(find.text('Save booking'));
    await tester.pumpAndSettle();
    expect(find.text('Updated notes'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(find.text('Morgan Client'), findsOneWidget);
  });
}
