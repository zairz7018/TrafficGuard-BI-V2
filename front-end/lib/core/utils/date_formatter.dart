import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static String formatDate(DateTime date, [String locale = 'fr']) {
    return DateFormat('dd/MM/yyyy', locale).format(date);
  }

  static String formatDateTime(DateTime date, [String locale = 'fr']) {
    return DateFormat('dd/MM/yyyy HH:mm', locale).format(date);
  }

  static String formatTime(DateTime date) {
    return DateFormat('HH:mm').format(date);
  }

  static String formatRelative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inSeconds < 60) return 'À l\'instant';
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} j';
    return formatDate(date);
  }

  static String formatMonth(DateTime date, [String locale = 'fr']) {
    return DateFormat('MMMM yyyy', locale).format(date);
  }

  static String formatShortDate(DateTime date, [String locale = 'fr']) {
    return DateFormat('dd MMM', locale).format(date);
  }

  static DateTime? tryParse(String? value) {
    if (value == null) return null;
    return DateTime.tryParse(value);
  }
}
