import 'package:intl/intl.dart';
import 'dart:developer';

extension DateTimeStringFormat on String? {
  String? toFormattedDate({String format = 'dd/MM/yyyy'}) {
    final raw = this;
    if (raw == null || raw.trim().isEmpty) return null;

    final normalized = raw.trim();

    try {
      final dateAsMilli = int.tryParse(normalized);
      if (dateAsMilli != null) {
        return DateFormat(format)
            .format(DateTime.fromMillisecondsSinceEpoch(dateAsMilli));
      }

      final date = DateTime.tryParse(normalized);
      if (date == null) return null;
      return DateFormat(format).format(date.toLocal());
    } catch (e, s) {
      log('DateTimeStringFormat.toFormattedDate: $e $s');
      return null;
    }
  }
}
