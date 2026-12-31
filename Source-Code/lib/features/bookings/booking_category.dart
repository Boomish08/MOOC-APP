import 'package:material_ui/material_ui.dart';

class BookingCategory {
  const BookingCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.pastel,
    required this.foreground,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color pastel;
  final Color foreground;

  static const wedding = BookingCategory(
    id: 'wedding',
    label: 'Wedding',
    icon: Icons.favorite_rounded,
    pastel: Color(0xFFF2EAFE),
    foreground: Color(0xFF7655B5),
  );
  static const birthday = BookingCategory(
    id: 'birthday',
    label: 'Birthday',
    icon: Icons.cake_rounded,
    pastel: Color(0xFFFFE8EF),
    foreground: Color(0xFFC24D77),
  );
  static const corporate = BookingCategory(
    id: 'corporate',
    label: 'Corporate',
    icon: Icons.business_center_rounded,
    pastel: Color(0xFFE5F0FF),
    foreground: Color(0xFF3D70B3),
  );
  static const party = BookingCategory(
    id: 'party',
    label: 'Party',
    icon: Icons.celebration_rounded,
    pastel: Color(0xFFFFF0D9),
    foreground: Color(0xFFB77925),
  );
  static const other = BookingCategory(
    id: 'other',
    label: 'Other',
    icon: Icons.event_note_rounded,
    pastel: Color(0xFFE4F4EE),
    foreground: Color(0xFF438574),
  );

  static const values = [wedding, birthday, corporate, party, other];

  static BookingCategory fromId(String id) =>
      values.firstWhere((category) => category.id == id, orElse: () => other);
}
