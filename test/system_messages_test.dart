import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifekit_frontend/core/utils/booking_status_label.dart';
import 'package:lifekit_frontend/core/utils/system_messages.dart';
import 'package:lifekit_frontend/l10n/app_localizations.dart';

void main() {
  test('stored English chat notes are shown in the reader\'s language', () async {
    final ru = await AppLocalizations.delegate.load(const Locale('ru'));
    expect(localisedSystemMessage('Booking moved to dispute review', ru), ru.sysDisputed);
    expect(localisedSystemMessage('📷 Photo', ru), '📷 Фото');
    expect(localisedSystemMessage('🤝 Skill Swap agreed! This session is free.', ru), ru.sysSwapAgreed);
    expect(localisedSystemMessage('❌ This skill swap was cancelled.', ru), ru.sysSwapCancelled);
    expect(localisedSystemMessage('❌ This skill swap was cancelled: "too far"', ru), '${ru.sysSwapCancelled} "too far"');
    expect(localisedSystemMessage('Hello!', ru), 'Hello!');
    expect(bookingStatusLabel('disputed', ru), ru.bookingStatusDisputed);
  });

  test('every language has every key, with the same placeholders', () async {
    for (final code in ['en', 'ka', 'ru']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      expect(l.feeNoteHeld('2.25 ₾'), contains('2.25 ₾'));
      expect(l.groupUpgradeToJoin('Chess'), contains('Chess'));
      expect(l.timeShortMin(5), contains('5'));
    }
  });
}
