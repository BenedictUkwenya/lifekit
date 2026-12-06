import 'package:intl/intl.dart';
import '../../profile/screens/verification_center_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/providers/cart_provider.dart';
import '../../../core/services/api_service.dart';
import '../../home/screens/home_screen.dart';
import '../../../core/widgets/success_screen.dart';
import 'bookings_screen.dart';
import 'card_checkout_screen.dart';
import '../../wallet/screens/add_money_screen.dart';
import '../../../core/widgets/lifekit_loader.dart';
import '../../../core/utils/store_rules.dart';
import '../../../l10n/app_localizations.dart';

class PaymentScreen extends StatefulWidget {
  final List<CartItem> itemsToBook;

  const PaymentScreen({super.key, required this.itemsToBook});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final ApiService _apiService = ApiService();
  double walletBalance = 0.0;
  // Only the legacy wallet build waits for data; otherwise the screen shows
  // at once and switches to card checkout when settings say so.
  bool isLoading = StoreRules.inAppPayments;
  double _serviceFeePercent = 0;
  /// The bank's card commission, paid by the customer. Only charged when
  /// paying by card in the app (StoreRules.inAppPayments), never on direct
  /// payments to the Helper.
  double _bankFeePercent = 0;

  /// Card payments through Flitt, switched on by the server (settings
  /// `card_payments`). The card is held at booking and charged on completion.
  bool _cardPayments = false;

  /// LifeKit takes the payment (card, or the legacy wallet build flag).
  bool get _inApp => _cardPayments || StoreRules.inAppPayments;

  /// Legacy wallet checkout; never used when card payments are on.
  bool get _useWallet => StoreRules.inAppPayments && !_cardPayments;

  @override
  void initState() {
    super.initState();
    // The server says whether checkout takes the card. Until then (and while
    // LifeKit doesn't take payments) clients pay the provider directly.
    _loadPricing();
  }

  /// The fee comes from platform settings, so an admin change reaches checkout
  /// without an app release. The booking endpoint recomputes it server-side.
  Future<void> _loadPricing() async {
    try {
      final settings = await _apiService.getPlatformSettings();
      final percent = double.tryParse('${settings['service_fee_percent']}');
      final bank = double.tryParse('${settings['bank_fee_percent']}');
      if (mounted) {
        setState(() {
          _cardPayments = settings['card_payments'] == true;
          if (percent != null) _serviceFeePercent = percent;
          if (bank != null) _bankFeePercent = bank;
        });
      }
    } catch (_) {
      // The server still prices the booking; only the preview stays simple.
    }
    if (_useWallet) {
      await _fetchWallet();
    } else if (mounted) {
      setState(() => isLoading = false);
    }
  }

  Future<void> _fetchWallet() async {
    try {
      final data = await _apiService.getWallet();
      if (mounted) {
        setState(() {
          walletBalance = double.parse(data['balance'].toString());
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  static double _roundTetri(double value) => (value * 100).round() / 100;

  /// What the provider charges, before the platform fee.
  double get _serviceTotal => _roundTetri(
        widget.itemsToBook.fold<double>(
          0,
          (sum, item) => sum + item.price * item.quantity,
        ),
      );

  /// The platform fee: 5% per booking by default, rounded to the nearest tetri
  /// exactly as the backend does in src/services/pricing.js.
  double get _serviceFee => _roundTetri(
        widget.itemsToBook.fold<double>(
          0,
          (sum, item) =>
              sum +
              _roundTetri(
                item.price * item.quantity * _serviceFeePercent / 100,
              ),
        ),
      );

  /// Bank fee per booking on (price + service fee), as the backend computes it.
  double get _bankFee {
    if (!_inApp || _bankFeePercent <= 0) return 0;
    return _roundTetri(
      widget.itemsToBook.fold<double>(0, (sum, item) {
        final price = item.price * item.quantity;
        final fee = _roundTetri(price * _serviceFeePercent / 100);
        return sum + _roundTetri((price + fee) * _bankFeePercent / 100);
      }),
    );
  }

  /// What the customer is charged: service price + fee (+ bank fee in-app).
  double get _total => _roundTetri(_serviceTotal + _serviceFee + _bankFee);

  String get _bankPercentLabel => _bankFeePercent % 1 == 0
      ? _bankFeePercent.toStringAsFixed(0)
      : _bankFeePercent.toStringAsFixed(1);

  String get _feePercentLabel => _serviceFeePercent % 1 == 0
      ? _serviceFeePercent.toStringAsFixed(0)
      : _serviceFeePercent.toStringAsFixed(1);

  // --- UPDATED PROCESS PAYMENT LOGIC ---
  Future<void> _processPayment() async {
    final total = _total;

    if (_useWallet && walletBalance < total) {
      _showInsufficientFundsDialog(total);
      return;
    }

    setState(() => isLoading = true);

    // widget.itemsToBook is the cart's own list: loop over a copy and only
    // take paid items out of the cart if a later payment stops the flow.
    final items = List<CartItem>.of(widget.itemsToBook);
    final booked = <String>[];
    void dropBooked() {
      final cart = Provider.of<CartProvider>(context, listen: false);
      for (final id in booked) {
        cart.removeFromCart(id);
      }
    }

    try {
      for (var item in items) {
        // Now passing real data from the CartItem to the API
        // The chosen day plus the chosen time slot, sent as UTC. Sending only
        // item.date saved "now" (for Today) or midnight instead of the slot.
        final scheduled = DateTime(
          item.date.year,
          item.date.month,
          item.date.day,
          item.time.hour,
          item.time.minute,
        );
        final result = await _apiService.createBooking(
          serviceId: item.serviceId,
          scheduledTime: scheduled.toUtc().toIso8601String(),
          locationDetails: (item.location?.trim().isNotEmpty ?? false)
              ? item.location!.trim()
              : "Address via Chat",
          totalPrice: item.price * item.quantity,
          serviceType: item.serviceType, // REAL DATA
          comments: item.comments, // REAL DATA
        );

        // Card: pay on Flitt's page; the booking exists once the hold is
        // confirmed. Items already paid for leave the cart either way.
        final checkout = result['checkout'];
        if (result['payment_required'] == true && checkout is Map) {
          if (!mounted) return;
          final outcome = await CardCheckoutScreen.open(context, checkout);
          if (!mounted) return;
          if (outcome != 'paid') {
            dropBooked();
            final l10n = AppLocalizations.of(context);
            if (outcome == 'declined') AppToast.error(context, l10n.cardPayDeclined);
            if (outcome == 'expired' || outcome == 'failed') AppToast.info(context, l10n.cardPayExpired);
            return;
          }
        }
        booked.add(item.id);
      }

      if (mounted) {
        Provider.of<CartProvider>(context, listen: false).clearCart();
        _showSuccessDialog();
      }
    } catch (e) {
      if (!mounted) return;
      dropBooked();
      if (e is ApiException && e.code == 'account_checks_required') {
        setState(() => isLoading = false);
        AppToast.info(context, e.message);
        await VerificationCenterScreen.open(context);
        return;
      }
      AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // --- MODERN INSUFFICIENT FUNDS POPUP ---
  void _showInsufficientFundsDialog(double requiredTotal) {
    final l10n = AppLocalizations.of(context)!;
    double missingAmount = requiredTotal - walletBalance;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        elevation: 10,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 70,
                width: 70,
                decoration: const BoxDecoration(
                  color: Color(0xFFFDE8E8),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 32,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                AppLocalizations.of(context).txInsufficientBalance,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(text: "You are missing "),
                    TextSpan(
                      text: "${missingAmount.toStringAsFixed(2)} ₾",
                      style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const TextSpan(text: " to complete this booking."),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final bool? result = await Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AddMoneyScreen()),
                    );
                    if (result == true) {
                      setState(() => isLoading = true);
                      _fetchWallet();
                    }
                  },
                  style: chunky(ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  )),
                    child: Text(
                    l10n.walletTopUp,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Text(
                  l10n.cancel,
                  style: GoogleFonts.poppins(
                    color: Colors.grey[500],
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- SUCCESS ---
  void _showSuccessDialog() {
    final l10n = AppLocalizations.of(context)!;
    // Capture the NavigatorState: the success screen's own context is
    // disposed once it's removed, so it can't be used to push afterwards.
    void goHome(BuildContext ctx) => Navigator.of(ctx).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
          (route) => false,
        );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (ctx) => SuccessScreen(
          title: _inApp ? l10n.paymentSuccess : l10n.bookingRequestSent,
          subtitle: l10n.bookingSuccessSub,
          primaryLabel: l10n.viewMyBookings,
          onPrimary: () {
            final nav = Navigator.of(ctx);
            goHome(ctx);
            nav.push(MaterialPageRoute(builder: (_) => const BookingsScreen()));
          },
          secondaryLabel: l10n.backToHome,
          onSecondary: () => goHome(ctx),
        ),
      ),
      (route) => false,
    );
  }

  /// How card payment works, in one card: held now, taken when done.
  Widget _cardPayBox(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.credit_card_rounded, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.cardPayTitle,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.cardPayBody,
                  style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[700], height: 1.45),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.lock_rounded, size: 13, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      l10n.cardPaySecure,
                      style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(String label, double amount, {bool bold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: Colors.grey[700],
            fontWeight: bold ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
        Text(
          "${amount.toStringAsFixed(2)} ₾",
          style: GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final totalAmount = _inApp ? _total : _serviceTotal;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        centerTitle: true,
        title: Text(
          _inApp ? l10n.paymentTitle : l10n.checkoutTitle,
          style: GoogleFonts.poppins(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: isLoading
          ? const Center(child: LifeKitLoader())
          : Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 20,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF89273B), Color(0xFFA03348)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _inApp ? l10n.cartTotal : l10n.checkoutPriceLabel,
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "${totalAmount.toStringAsFixed(2)} ₾",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        ...widget.itemsToBook.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.quantity > 1 ? "${item.title} (x${item.quantity})" : item.title,
                                        maxLines: 1,
                                        style: GoogleFonts.poppins(
                                          color: Colors.grey[800],
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      // Last look at when it's for before sending.
                                      Row(
                                        children: [
                                          const Icon(Icons.event_rounded, size: 13, color: AppColors.primary),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                            "${DateFormat('EEE, d MMM', Localizations.localeOf(context).toLanguageTag()).format(item.date)} · ${item.time.format(context)}",
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              color: AppColors.primary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "${(item.price * item.quantity).toStringAsFixed(2)} ₾",
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Three lines at checkout: price, fee, total. Only shown when
                  // LifeKit takes the payment; on a direct booking the fee is
                  // not collected, so adding it to the customer's total would
                  // charge them for something nobody receives.
                  if (_inApp) ...[
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.05),
                            blurRadius: 10,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _priceRow(
                            l10n.checkoutServicePrice,
                            _serviceTotal,
                          ),
                          const SizedBox(height: 8),
                          _priceRow(
                            l10n.checkoutServiceFee(_feePercentLabel),
                            _serviceFee,
                          ),
                          if (_bankFee > 0) ...[
                            const SizedBox(height: 8),
                            _priceRow(
                              l10n.checkoutBankFee(_bankPercentLabel),
                              _bankFee,
                            ),
                          ],
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Divider(height: 1),
                          ),
                          _priceRow(l10n.cartTotal, _total, bold: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (_cardPayments)
                    _cardPayBox(l10n)
                  else if (_useWallet)
                    Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context).txLifekitWallet,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                "Balance: ${walletBalance.toStringAsFixed(2)} ₾",
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: walletBalance < totalAmount
                                      ? Colors.red
                                      : Colors.green,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Radio(
                          value: true,
                          groupValue: true,
                          onChanged: (v) {},
                          activeColor: AppColors.primary,
                        ),
                      ],
                    ),
                  )
                  else
                    Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withOpacity(0.15)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.handshake_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.directPayTitle,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.directPayBody,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _processPayment,
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 5,
                        shadowColor: AppColors.primary.withOpacity(0.4),
                      )),
                    child: Text(
                      _cardPayments
                          ? l10n.cardPayButton
                          : _inApp
                              ? l10n.paymentConfirm
                              : l10n.checkoutSendRequest,
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
