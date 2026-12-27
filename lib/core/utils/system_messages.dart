import '../../l10n/app_localizations.dart';

/// Status notes in a booking chat are stored once, in English, for both
/// people. Shows them in the reader's language; anything else is unchanged.
String localisedSystemMessage(String raw, AppLocalizations l10n) {
  final text = raw.trim();
  final exact = <String, String>{
    'Booking requested': l10n.sysRequested,
    'Booking confirmed': l10n.sysConfirmed,
    'Service time reached — please confirm it happened': l10n.sysTimeReached,
    'Service marked as completed': l10n.sysCompleted,
    'Booking cancelled': l10n.sysCancelled,
    'Booking cancelled inside the free-cancellation window': l10n.sysLateCancelled,
    'Booking moved to dispute review': l10n.sysDisputed,
    'Booking refunded': l10n.sysRefunded,
    '⌛ This request expired: the provider did not answer before the booking time.': l10n.sysExpired,
    '📷 Photo': '📷 ${l10n.feedsPhoto}',
  }[text];
  if (exact != null) return exact;
  if (text.startsWith('🤝 Skill Swap agreed!')) return l10n.sysSwapAgreed;
  const swapCancelled = '❌ This skill swap was cancelled';
  if (text.startsWith(swapCancelled)) {
    final reason = text.substring(swapCancelled.length).replaceFirst(RegExp(r'^[:.]\s*'), '');
    return reason.isEmpty ? l10n.sysSwapCancelled : '${l10n.sysSwapCancelled} $reason';
  }
  return raw;
}
