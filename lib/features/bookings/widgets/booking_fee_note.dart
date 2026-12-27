import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../l10n/app_localizations.dart';

/// The address line people read. "Address via Chat" is what the API stores
/// when the customer left the address empty; never show it raw.
String bookingPlace(String raw, AppLocalizations l10n) {
  final v = raw.trim();
  return v.toLowerCase() == 'address via chat' ? l10n.bookingAddressInChat : v;
}

/// What happened to the customer's LifeKit booking fee: held, charged or
/// given back. Without it a hold on the card looks like a lost payment.
class BookingFeeNote extends StatelessWidget {
  final Map booking;
  const BookingFeeNote({super.key, required this.booking});

  static double _num(Object? v) => double.tryParse('${v ?? ''}') ?? 0;

  static bool shows(Map booking) =>
      booking['payment_method'] == 'card' &&
      _num(booking['service_fee']) > 0 &&
      const {'held', 'captured', 'partially_captured', 'released', 'refunded'}
          .contains(booking['payment_status']);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String gel(double v) => '${v.toStringAsFixed(2)} ₾';
    final fee = _num(booking['service_fee']) + _num(booking['bank_fee']);
    final taken = _num(booking['captured_amount']);
    final (icon, text) = switch ('${booking['payment_status']}') {
      'captured' => (Icons.check_circle_outline_rounded, l10n.feeNoteCharged(gel(taken > 0 ? taken : fee))),
      'partially_captured' => (Icons.check_circle_outline_rounded, l10n.feeNotePartly(gel(taken))),
      'released' => (Icons.undo_rounded, l10n.feeNoteReleased(gel(fee))),
      'refunded' => (Icons.undo_rounded, l10n.feeNoteRefunded),
      _ => (Icons.lock_clock_outlined, l10n.feeNoteHeld(gel(fee))),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l10n.checkoutFeeTitle, style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Text(text, style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: Colors.grey[700])),
          ]),
        ),
      ]),
    );
  }
}
