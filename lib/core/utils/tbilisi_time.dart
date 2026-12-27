/// Services happen in Tbilisi, so booking times are always read and picked on
/// the Tbilisi clock, whatever time zone the phone is in. Georgia is UTC+4 all
/// year (no daylight saving), so a fixed offset is exact.
library;

const _tbilisiOffset = Duration(hours: 4);

/// The Tbilisi clock reading of [instant]. For showing and picking only:
/// compare it with [tbilisiNow], never with `DateTime.now()`.
DateTime toTbilisi(DateTime instant) {
  final t = instant.toUtc().add(_tbilisiOffset);
  return DateTime(t.year, t.month, t.day, t.hour, t.minute, t.second);
}

/// The instant (UTC) at which Tbilisi clocks show [wall].
DateTime fromTbilisi(DateTime wall) =>
    DateTime.utc(wall.year, wall.month, wall.day, wall.hour, wall.minute, wall.second)
        .subtract(_tbilisiOffset);

DateTime tbilisiNow() => toTbilisi(DateTime.now());
