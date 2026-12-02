/// The canonical booking statuses shared by the app, the backend and both web
/// apps. Mirrors `my-mobile-app-backend/src/config/bookingStatus.js` — change
/// both together, then migrate existing rows.
///
///   requested              provider has not answered yet
///   booked                 accepted; the service is still ahead
///   awaiting_confirmation  service time passed; waiting for the customer
///   completed / cancelled / late_cancelled / disputed / refunded / paid_out
class BookingStatus {
  BookingStatus._();

  static const String requested = 'requested';
  static const String booked = 'booked';
  static const String awaitingConfirmation = 'awaiting_confirmation';
  static const String completed = 'completed';
  static const String cancelled = 'cancelled';
  static const String lateCancelled = 'late_cancelled';
  static const String disputed = 'disputed';
  static const String refunded = 'refunded';
  static const String paidOut = 'paid_out';

  /// Every value that may come back from the API.
  static const List<String> all = [
    requested,
    booked,
    awaitingConfirmation,
    completed,
    cancelled,
    lateCancelled,
    disputed,
    refunded,
    paidOut,
  ];

  /// Values written by earlier releases, still present in old rows and
  /// responses until the migration has run everywhere.
  static const Map<String, String> _legacy = {
    'pending': requested,
    'confirmed': booked,
    'accepted': booked,
    'rejected': cancelled,
    'declined': cancelled,
  };

  /// The canonical value for anything the API may still send.
  static String normalize(Object? value) {
    final status = '${value ?? ''}'.toLowerCase().trim();
    return _legacy[status] ?? status;
  }

  /// Still live: the booking has not finished, been cancelled or paid out.
  static bool isOpen(Object? value) {
    final status = normalize(value);
    return status == requested ||
        status == booked ||
        status == awaitingConfirmation ||
        status == disputed;
  }

  /// Finished one way or another.
  static bool isClosed(Object? value) => !isOpen(value);

  /// Accepted and still ahead of its service time.
  static bool isUpcoming(Object? value) => normalize(value) == booked;

  /// The service time has passed and the customer has not answered yet.
  static bool needsCustomerConfirmation(Object? value) =>
      normalize(value) == awaitingConfirmation;
}
