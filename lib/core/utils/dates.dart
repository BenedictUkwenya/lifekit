import 'package:intl/intl.dart';

/// Parses a date from the API without throwing. A missing or malformed value
/// falls back to now, so one bad row can't crash a whole screen.
///
/// Always returns local time: the API sends UTC ("...+00"), and formatting a
/// UTC DateTime showed booking times shifted (e.g. 05:00 PM for a 09:00 slot).
DateTime parseApiDate(Object? value) =>
    (DateTime.tryParse('${value ?? ''}') ?? DateTime.now()).toLocal();

/// "2026-12-27 · Tbilisi" → "27 Dec · Tbilisi": the home feed sends plain dates
/// inside captions.
String localisedDates(String text, String locale) => text.replaceAllMapped(
      RegExp(r'\b\d{4}-\d{2}-\d{2}\b'),
      (m) {
        final d = DateTime.tryParse(m[0]!);
        return d == null ? m[0]! : DateFormat('d MMM', locale).format(d);
      },
    );
