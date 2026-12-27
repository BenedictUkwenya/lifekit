/// Whether [startMinutes] (minutes after midnight, Tbilisi) on [day]
/// (`yyyy-MM-dd`) can't be booked for [hours] because of the provider's
/// [booked] slots from `GET /bookings/provider-schedule`.
bool overlapsBooked(
  Iterable<Map<String, dynamic>> booked, {
  required String day,
  required int startMinutes,
  int hours = 1,
}) {
  int minutes(dynamic v, int fallback) {
    final p = '$v'.split(':');
    final h = int.tryParse(p.first);
    if (h == null) return fallback;
    return h * 60 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  final end = startMinutes + hours * 60;
  return booked.any((b) {
    if (b['day'] != day) return false;
    if (b['blocked'] == true) return true;
    return startMinutes < minutes(b['end_time'], -1) && minutes(b['start_time'], 1 << 20) < end;
  });
}

/// Whether a visit of [hours] from [startMinutes] would run past the provider's
/// closing time ([endTime], `HH:mm`). A day ending 23:59 counts as midnight.
bool runsPastClosing({required int startMinutes, required int hours, required String endTime}) {
  final p = endTime.split(':');
  final h = int.tryParse(p.first);
  if (h == null) return false;
  final end = h * 60 + (p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  return startMinutes + hours * 60 > end + 1;
}
