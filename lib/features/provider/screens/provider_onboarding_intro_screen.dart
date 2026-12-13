import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';
import '../models/plan_catalog.dart';
import 'my_services_list_screen.dart';
import '../../profile/screens/payout_account_screen.dart';
import 'subscription_plans_screen.dart';

/// "Switch to a professional account": what you get, how it works, then one
/// tap turns the account into a Helper account. Same account, both sides —
/// bookings, chats and groups stay exactly as they are.
class ProviderOnboardingIntroScreen extends StatefulWidget {
  const ProviderOnboardingIntroScreen({super.key});

  @override
  State<ProviderOnboardingIntroScreen> createState() => _ProviderOnboardingIntroScreenState();
}

class _ProviderOnboardingIntroScreenState extends State<ProviderOnboardingIntroScreen> {
  final ApiService _apiService = ApiService();
  bool isLoading = false;
  PlanCatalog _catalog = PlanCatalog.fallback();

  @override
  void initState() {
    super.initState();
    // Live commission numbers (settings); the fallback says the same today.
    _apiService.getPlanCatalog().then((c) {
      if (mounted) setState(() => _catalog = c);
    });
  }

  Future<void> _switch() async {
    final l10n = AppLocalizations.of(context);
    setState(() => isLoading = true);
    try {
      await _apiService.onboardAsProvider();
      if (!mounted) return;
      await Celebrate.show(
        context,
        title: l10n.proSwitchDoneTitle,
        message: l10n.proSwitchDoneBody,
        anim: AppAnim.handshake,
        buttonLabel: l10n.proSwitchDoneCta,
      );
      if (!mounted) return;
      // Payments brief step 5: the bank account is part of signing up.
      final addBank = await _askBankAccount(l10n);
      if (!mounted) return;
      if (addBank == true) {
        await Navigator.push(context, MaterialPageRoute(builder: (_) => const PayoutAccountScreen()));
        if (!mounted) return;
      }
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MyServicesListScreen()),
      );
    } catch (e) {
      if (!mounted) return;
      AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  /// "Last step: add your bank account so we can pay you." Later is allowed,
  /// but listings can't be booked until the account is approved.
  Future<bool?> _askBankAccount(AppLocalizations l10n) => showModalBottomSheet<bool>(
        context: context,
        backgroundColor: Colors.transparent,
        isDismissible: false,
        builder: (ctx) => Container(
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(28)),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(color: Color(0xFFE6F2EA), shape: BoxShape.circle),
                child: const Icon(Icons.account_balance_rounded, color: Color(0xFF2E7D4F), size: 30),
              ),
              const SizedBox(height: 14),
              Text(l10n.proBankTitle,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              const SizedBox(height: 8),
              Text(l10n.proBankBody,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(fontSize: 13, height: 1.5, color: Colors.grey.shade700)),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  key: const Key('pro_add_bank'),
                  onPressed: () => Navigator.pop(ctx, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(27)),
                  ),
                  child: Text(l10n.proBankCta,
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 15)),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.proBankLater, style: GoogleFonts.poppins(color: Colors.grey.shade700)),
              ),
            ]),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    var i = 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: const Color(0xFFF8F9FA),
        surfaceTintColor: Colors.transparent,
        leading: const BackButton(color: AppColors.textDark),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 0, 22, 16),
                children: [
                  _hero(l10n).fadeSlideIn(index: i++),
                  const SizedBox(height: 22),
                  _benefit(Icons.near_me_rounded, l10n.proSwitchBenefit1Title, l10n.proSwitchBenefit1Body)
                      .fadeSlideIn(index: i++),
                  _benefit(Icons.payments_rounded, l10n.proSwitchBenefit2Title, l10n.proSwitchBenefit2Body(
                    percentLabel(_catalog.commissionPercent),
                    _catalog.commissionLaunchDays,
                  ))
                      .fadeSlideIn(index: i++),
                  _benefit(Icons.tune_rounded, l10n.proSwitchBenefit3Title, l10n.proSwitchBenefit3Body)
                      .fadeSlideIn(index: i++),
                  const SizedBox(height: 10),
                  _howItWorks(l10n).fadeSlideIn(index: i++),
                  const SizedBox(height: 14),
                  _reassurance(l10n).fadeSlideIn(index: i++),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
              child: Pressable(
                key: const Key('provider_intro_continue'),
                onTap: isLoading ? null : _switch,
                child: Container(
                  width: double.infinity,
                  height: 56,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.primary, AppColors.primaryBright]),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.3),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                l10n.proSwitchCta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 20),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hero(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryBright],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.28),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 38),
            ).popIn(),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                l10n.proSwitchBadge,
                style: GoogleFonts.poppins(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF047857),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          l10n.proSwitchTitle,
          style: GoogleFonts.poppins(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            height: 1.2,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.proSwitchSubtitle,
          style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600], height: 1.5),
        ),
      ],
    );
  }

  Widget _benefit(IconData icon, String title, String body) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 22, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: Colors.grey[600]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Numbered steps joined by a line.
  Widget _howItWorks(AppLocalizations l10n) {
    // The bank step is part of sign-up: providers can't be booked until it's approved.
    final steps = [l10n.proSwitchStep1, l10n.proSwitchStep2, l10n.proSwitchStepBank, l10n.proSwitchStep3];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.proSwitchHowTitle,
            style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textDark),
          ),
          const SizedBox(height: 12),
          for (var n = 0; n < steps.length; n++)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                        child: Text(
                          '${n + 1}',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (n < steps.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            color: AppColors.primary.withValues(alpha: 0.18),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 14),
                      child: Text(
                        steps[n],
                        style: GoogleFonts.poppins(fontSize: 13.5, height: 1.4, color: AppColors.textDark),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Starts on Helper Free; a link to the plans for the curious.
  Widget _reassurance(AppLocalizations l10n) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.favorite_rounded, color: AppColors.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.proSwitchPlanNote,
                  style: GoogleFonts.poppins(fontSize: 12.5, height: 1.45, color: AppColors.textDark),
                ),
                if (StoreRules.showPlans)
                  GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SubscriptionPlansScreen(initialSide: PlanSide.helper),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${l10n.proSwitchSeePlans} →',
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
