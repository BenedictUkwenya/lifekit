import '../../l10n/app_localizations.dart';
import 'booking_status.dart';

/// A booking status in the reader's language.
String bookingStatusLabel(String status, AppLocalizations l10n) =>
    switch (BookingStatus.normalize(status)) {
      BookingStatus.requested => l10n.bookingStatusRequested,
      BookingStatus.booked => l10n.bookingStatusBooked,
      BookingStatus.awaitingConfirmation => l10n.bookingStatusAwaitingConfirmation,
      BookingStatus.completed => l10n.bookingStatusCompleted,
      BookingStatus.cancelled => l10n.bookingStatusCancelled,
      BookingStatus.lateCancelled => l10n.bookingStatusLateCancelled,
      BookingStatus.disputed => l10n.bookingStatusDisputed,
      BookingStatus.refunded => l10n.bookingStatusRefunded,
      BookingStatus.paidOut => l10n.bookingStatusPaidOut,
      _ => status,
    };
