import 'package:intl/intl.dart';

abstract final class AppFormatters {
  static String dateKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  static String shortDayLabel(DateTime date) {
    return DateFormat('EEE').format(date);
  }

  static String monthDayLabel(DateTime date) {
    return DateFormat('MMM d').format(date);
  }

  static String formatDurationSeconds(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  static String compactNumber(num value) {
    return NumberFormat.decimalPattern().format(value.round());
  }
}
