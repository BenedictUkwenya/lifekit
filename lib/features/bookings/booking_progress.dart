/// Pure, testable mapping from a booking record to what the tracking UI shows.
library;

import '../../core/utils/booking_status.dart';

enum BookingPhase {
  /// Client sent the request; provider hasn't accepted yet.
  requested,

  /// Accepted and the service date is still ahead.
  upcoming,

  /// Service time reached/passed — both sides need to confirm.
  awaitingConfirmation,

  /// Confirmed and past the scheduled time by a long margin — nudge to act.
  overdue,

  completed,
  disputed,
  cancelled,
}

/// The five steps of the timeline, in order.
enum BookingStep { requested, confirmed, serviceDay, bothConfirm, paidOut }

class BookingProgress {
  final BookingPhase phase;

  /// Index into [BookingStep.values] of the step currently in progress.
  /// Steps before it are done. Equals `BookingStep.values.length` when all done.
  final int currentStep;
  final bool iConfirmed;
  final bool otherConfirmed;
  final bool isSwap;
  final DateTime? scheduledAt;

  /// The client's money is held in LifeKit (bookings from before direct
  /// payments). New bookings are paid to the provider directly.
  final bool paidInApp;

  const BookingProgress({
    required this.phase,
    required this.currentStep,
    required this.iConfirmed,
    required this.otherConfirmed,
    required this.isSwap,
    required this.scheduledAt,
    this.paidInApp = false,
  });

  /// True when the viewer must do something (confirm) right now.
  bool get myActionNeeded =>
      !iConfirmed &&
      (phase == BookingPhase.awaitingConfirmation || phase == BookingPhase.overdue);

  bool isDone(BookingStep s) => s.index < currentStep;
  bool isCurrent(BookingStep s) => s.index == currentStep;
}

/// How long after the start a booking may still simply be under way.
const overdueGrace = Duration(hours: 3);

BookingProgress computeBookingProgress(
  Map booking, {
  required bool isClient,
  DateTime? now,
}) {
  now ??= DateTime.now();
  final status = '${booking['status'] ?? ''}'.toLowerCase();
  final scheduledAt = DateTime.tryParse('${booking['scheduled_time'] ?? ''}')?.toLocal();
  final clientOk = booking['client_confirmed'] == true;
  final providerOk = booking['provider_confirmed'] == true;
  final iConfirmed = isClient ? clientOk : providerOk;
  final otherConfirmed = isClient ? providerOk : clientOk;
  final isSwap = (num.tryParse('${booking['total_price']}') ?? 0) == 0;
  final paidInApp = !isSwap && booking['payment_method'] == 'wallet';

  BookingProgress make(BookingPhase phase, BookingStep step, {bool allDone = false}) =>
      BookingProgress(
        phase: phase,
        currentStep: allDone ? BookingStep.values.length : step.index,
        iConfirmed: iConfirmed,
        otherConfirmed: otherConfirmed,
        isSwap: isSwap,
        scheduledAt: scheduledAt,
        paidInApp: paidInApp,
      );

  switch (BookingStatus.normalize(status)) {
    case BookingStatus.completed:
    case BookingStatus.refunded:
    case BookingStatus.paidOut:
      return make(BookingPhase.completed, BookingStep.paidOut, allDone: true);
    case BookingStatus.disputed:
      return make(BookingPhase.disputed, BookingStep.bothConfirm);
    case BookingStatus.cancelled:
    case BookingStatus.lateCancelled:
      return make(BookingPhase.cancelled, BookingStep.confirmed);
    case BookingStatus.requested:
      return make(BookingPhase.requested, BookingStep.confirmed);
    case BookingStatus.awaitingConfirmation:
      return make(BookingPhase.awaitingConfirmation, BookingStep.bothConfirm);
  }

  // confirmed / accepted / anything active
  final timeReached = scheduledAt == null || !scheduledAt.isAfter(now);
  if (!timeReached && !iConfirmed && !otherConfirmed) {
    return make(BookingPhase.upcoming, BookingStep.serviceDay);
  }
  // The service needs time to happen: nothing is "overdue" in its first hours,
  // and someone who already confirmed is only waiting for the other side.
  final late = scheduledAt == null ? Duration.zero : now.difference(scheduledAt);
  final overdue = !iConfirmed &&
      (late > const Duration(hours: 24) ||
          (booking['is_overdue'] == true && late >= overdueGrace));
  return make(
    overdue
        ? BookingPhase.overdue
        : BookingPhase.awaitingConfirmation,
    BookingStep.bothConfirm,
  );
}
