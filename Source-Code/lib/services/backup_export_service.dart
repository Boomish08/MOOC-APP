import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

import 'package:notifyloop/data/models/booking.dart';

/// Handles JSON backup/restore and CSV export for bookings and payments.
class BackupExportService {
  static const _backupVersion = 1;

  String exportJson(List<Booking> bookings) {
    final payload = {
      'app': 'Notifyloop',
      'version': _backupVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'bookings': bookings.map((b) => b.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  List<Booking> parseJsonBackup(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is List) {
      return decoded
          .map((item) => Booking.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    if (decoded is Map<String, dynamic> && decoded['bookings'] is List) {
      return (decoded['bookings'] as List<dynamic>)
          .map((item) => Booking.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw const FormatException('Invalid Notifyloop backup format.');
  }

  String exportCsv(List<Booking> bookings) {
    final buffer = StringBuffer();
    buffer.writeln(
      'ID,Client Name,Event Type,Category,Venue,Event Date,Payment Due Date,Fee,Paid,Balance,Reminder Done,Notes',
    );
    for (final b in bookings) {
      buffer.writeln(
        [
          _csvCell(b.id),
          _csvCell(b.clientName),
          _csvCell(b.eventType),
          _csvCell(b.categoryId),
          _csvCell(b.venue),
          _csvCell(b.eventDate.toIso8601String()),
          _csvCell(b.paymentDueDate?.toIso8601String() ?? ''),
          b.fee.toStringAsFixed(2),
          b.paid.toStringAsFixed(2),
          b.balance.toStringAsFixed(2),
          b.reminderDone ? 'Yes' : 'No',
          _csvCell(b.notes),
        ].join(','),
      );
    }
    return buffer.toString();
  }

  String _csvCell(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }

  Future<void> shareTextFile({
    required String content,
    required String fileName,
    required String mimeType,
    required String subject,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(content));
    final file = XFile.fromData(bytes, name: fileName, mimeType: mimeType);
    await SharePlus.instance.share(
      ShareParams(files: [file], subject: subject),
    );
  }

  Future<String?> pickJsonBackupFile() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    final bytes = await files.single.xFile.readAsBytes();
    return utf8.decode(bytes);
  }
}
