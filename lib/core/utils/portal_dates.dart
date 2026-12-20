import 'package:intl/intl.dart';

class PortalDates {
  PortalDates._();

  static final DateFormat _date = DateFormat('d MMM yyyy');
  static final DateFormat _dateTime = DateFormat('d MMM yyyy, h:mm a');

  /// Formats Firestore timestamps and ISO strings for display.
  /// Date-only values stay as a calendar date. Values with a time include it.
  static String format(String? raw, {bool includeTime = false}) {
    if (raw == null) return '';
    final value = raw.trim();
    if (value.isEmpty) return '';

    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;

    final local = parsed.toLocal();
    final hasTime = includeTime || value.contains('T') || value.contains(':');
    return hasTime ? _dateTime.format(local) : _date.format(local);
  }

  static String formatDateTime(DateTime value, {bool includeTime = true}) {
    final local = value.toLocal();
    return includeTime ? _dateTime.format(local) : _date.format(local);
  }
}
