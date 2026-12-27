import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';

/// Waits while the customer pays on Flitt's hosted page (card, Apple Pay,
/// Google Pay). The booking is created by the server once Flitt confirms the
/// money is held; this screen polls until then.
///
/// Pops with 'paid', 'declined', 'expired', 'failed', 'cancelled' (left, not
/// paid) or 'unknown' (left, and the last check could not reach the server).
class CardCheckoutScreen extends StatefulWidget {
  final String checkoutId;
  final String checkoutUrl;
  final double amount;

  /// Replaces the status request in widget tests.
  final Future<Map<String, dynamic>> Function(String id)? statusForTest;

  const CardCheckoutScreen({
    super.key,
    required this.checkoutId,
    required this.checkoutUrl,
    required this.amount,
    this.statusForTest,
  });

  /// Opens the payment page for a `checkout` returned by POST /bookings.
  static Future<String> open(BuildContext context, Map checkout) async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CardCheckoutScreen(
          checkoutId: '${checkout['id']}',
          checkoutUrl: '${checkout['checkout_url']}',
          amount: double.tryParse('${checkout['amount']}') ?? 0,
        ),
      ),
    );
    return result ?? 'cancelled';
  }

  @override
  State<CardCheckoutScreen> createState() => _CardCheckoutScreenState();
}

class _CardCheckoutScreenState extends State<CardCheckoutScreen>
    with WidgetsBindingObserver {
  final ApiService _api = ApiService();
  Timer? _timer;
  bool _checking = false;
  bool _leaving = false;
  String? _problem; // 'declined' | 'expired' | 'failed'

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPage());
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the payment page: check straight away.
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _openPage() async {
    setState(() => _problem = null);
    final uri = Uri.tryParse(widget.checkoutUrl);
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    if (!opened) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<Map<String, dynamic>> _status() =>
      (widget.statusForTest ?? _api.getCardCheckout)(widget.checkoutId);

  /// Closing the page: look at the payment one last time, so someone who has
  /// just paid isn't sent back to the cart to pay again.
  Future<void> _leave() async {
    if (_leaving) return;
    if (_problem != null) {
      Navigator.of(context).pop(_problem);
      return;
    }
    setState(() => _leaving = true);
    _timer?.cancel();
    var outcome = 'unknown';
    try {
      final res = await _status().timeout(const Duration(seconds: 8));
      final status = '${res['status']}';
      if (const {'paid', 'declined', 'expired', 'failed'}.contains(status)) {
        outcome = status;
      } else if (status == 'pending') {
        outcome = 'cancelled';
      }
    } catch (_) {
      // Offline or too slow: the caller must not promise "not charged".
    }
    if (mounted) Navigator.of(context).pop(outcome);
  }

  Future<void> _check() async {
    if (_checking || _leaving || !mounted || _problem != null) return;
    _checking = true;
    try {
      final res = await _status();
      if (!mounted || _leaving) return;
      final status = '${res['status']}';
      if (status == 'paid') {
        _timer?.cancel();
        Navigator.of(context).pop('paid');
      } else if (status == 'declined' ||
          status == 'expired' ||
          status == 'failed') {
        setState(() => _problem = status);
      }
    } catch (_) {
      // Network blip: the next tick tries again.
    } finally {
      _checking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final problem = _problem;
    return PopScope<String>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAFAFA),
        appBar: AppBar(
          systemOverlayStyle: SystemUiOverlayStyle.dark,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: CloseButton(
            color: Colors.black,
            onPressed: _leaving ? null : _leave,
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: (problem == null ? AppColors.primary : Colors.red)
                        .withValues(alpha: 0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    problem == null
                        ? Icons.credit_card_rounded
                        : Icons.error_outline_rounded,
                    size: 40,
                    color: problem == null ? AppColors.primary : Colors.red,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  problem == null
                      ? (_leaving
                            ? l10n.cardPayChecking
                            : l10n.cardPayWaitingTitle)
                      : l10n.cardPayTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.amount.toStringAsFixed(2)} ₾',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  problem == null
                      ? l10n.cardPayWaitingBody
                      : problem == 'declined'
                      ? l10n.cardPayDeclined
                      : l10n.cardPayExpired,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    height: 1.5,
                    color: Colors.grey[700],
                  ),
                ),
                if (problem == null) ...[
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColors.primary,
                    ),
                  ),
                ],
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_rounded, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 6),
                    Text(
                      l10n.cardPaySecure,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (problem == null)
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _leaving ? null : _openPage,
                      style: chunky(
                        ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      child: Text(
                        l10n.cardPayReopen,
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: _leaving ? null : _leave,
                  child: Text(
                    l10n.cardPayCancel,
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w600,
                      color: Colors.grey[700],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
