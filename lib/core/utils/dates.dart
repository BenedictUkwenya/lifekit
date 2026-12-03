/// Parses a date from the API without throwing. A missing or malformed value
/// falls back to now, so one bad row can't crash a whole screen.
///
/// Always returns local time: the API sends UTC ("...+00"), and formatting a
/// UTC DateTime showed booking times shifted (e.g. 05:00 PM for a 09:00 slot).
DateTime parseApiDate(Object? value) =>
    (DateTime.tryParse('${value ?? ''}') ?? DateTime.now()).toLocal();
