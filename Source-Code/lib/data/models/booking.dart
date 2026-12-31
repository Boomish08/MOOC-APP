import 'dart:convert';

class Booking {
  const Booking({
    required this.id,
    required this.clientName,
    required this.eventType,
    required this.venue,
    required this.eventDate,
    required this.reminderDate,
    required this.fee,
    required this.paid,
    this.paymentDueDate,
    this.notes = '',
    this.paymentHistory = const [],
    this.categoryId = 'other',
    this.reminderDone = false,
  });

  final String id;
  final String clientName;
  final String eventType;
  final String venue;
  final DateTime eventDate;
  final DateTime reminderDate;
  final DateTime? paymentDueDate;
  final double fee;
  final double paid;
  final String notes;
  final List<PaymentEntry> paymentHistory;
  final String categoryId;
  final bool reminderDone;

  double get balance => (fee - paid).clamp(0, double.infinity);

  Booking copyWith({
    double? paid,
    bool? reminderDone,
    String? categoryId,
    DateTime? paymentDueDate,
    String? notes,
    List<PaymentEntry>? paymentHistory,
  }) => Booking(
    id: id,
    clientName: clientName,
    eventType: eventType,
    venue: venue,
    eventDate: eventDate,
    reminderDate: reminderDate,
    paymentDueDate: paymentDueDate ?? this.paymentDueDate,
    fee: fee,
    paid: paid ?? this.paid,
    notes: notes ?? this.notes,
    paymentHistory: paymentHistory ?? this.paymentHistory,
    categoryId: categoryId ?? this.categoryId,
    reminderDone: reminderDone ?? this.reminderDone,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'clientName': clientName,
    'eventType': eventType,
    'venue': venue,
    'eventDate': eventDate.toIso8601String(),
    'reminderDate': reminderDate.toIso8601String(),
    'paymentDueDate': paymentDueDate?.toIso8601String(),
    'fee': fee,
    'paid': paid,
    'notes': notes,
    'paymentHistory': paymentHistory
        .map((payment) => payment.toJson())
        .toList(),
    'categoryId': categoryId,
    'reminderDone': reminderDone,
  };

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: json['id'] as String,
    clientName: json['clientName'] as String,
    eventType: json['eventType'] as String,
    venue: json['venue'] as String,
    eventDate: DateTime.parse(json['eventDate'] as String),
    reminderDate: DateTime.parse(json['reminderDate'] as String),
    paymentDueDate: json['paymentDueDate'] == null
        ? null
        : DateTime.parse(json['paymentDueDate'] as String),
    fee: (json['fee'] as num).toDouble(),
    paid: (json['paid'] as num).toDouble(),
    notes: json['notes'] as String? ?? '',
    paymentHistory: (json['paymentHistory'] as List<dynamic>? ?? const [])
        .map((item) => PaymentEntry.fromJson(item as Map<String, dynamic>))
        .toList(),
    categoryId: json['categoryId'] as String? ?? 'other',
    reminderDone: json['reminderDone'] as bool? ?? false,
  );

  static String encodeList(List<Booking> bookings) =>
      jsonEncode(bookings.map((booking) => booking.toJson()).toList());

  static List<Booking> decodeList(String value) =>
      (jsonDecode(value) as List<dynamic>)
          .map((item) => Booking.fromJson(item as Map<String, dynamic>))
          .toList();
}

class PaymentEntry {
  const PaymentEntry({
    required this.id,
    required this.amount,
    required this.date,
    this.note = '',
  });

  final String id;
  final double amount;
  final DateTime? date;
  final String note;

  Map<String, Object?> toJson() => {
    'id': id,
    'amount': amount,
    'date': date?.toIso8601String(),
    'note': note,
  };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) => PaymentEntry(
    id: json['id'] as String,
    amount: (json['amount'] as num).toDouble(),
    date: json['date'] == null ? null : DateTime.parse(json['date'] as String),
    note: json['note'] as String? ?? '',
  );
}
