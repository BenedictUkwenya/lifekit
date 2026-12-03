// Brief tasks 5 and 6: one place for every account check.
//   Everyone:  email, phone (SMS code), "I am 18 or over"
//   Providers: identity (Didit), skills proof / certificate where the
//              category needs one, Provider Agreement, payout bank account,
//              then "Send for review" to the LifeKit team
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/compliance_widgets.dart' show formatDay;
import 'identity_verification_screen.dart';
import 'payout_account_screen.dart';
import 'provider_agreement_screen.dart';
import 'provider_documents_screen.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

class VerificationCenterScreen extends StatefulWidget {
  /// Customers only need the first three steps; providers see all.
  final bool showProviderSteps;
  const VerificationCenterScreen({super.key, this.showProviderSteps = true});

  /// Opens the screen; returns true if the customer steps are complete after.
  static Future<bool> open(BuildContext context, {bool provider = false}) async {
    final r = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => VerificationCenterScreen(showProviderSteps: provider)),
    );
    return r == true;
  }

  @override
  State<VerificationCenterScreen> createState() => _VerificationCenterScreenState();
}

class _VerificationCenterScreenState extends State<VerificationCenterScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _c;
  bool _loading = true;
  bool _busy = false;

  Map get _steps => (_c?['steps'] as Map?) ?? const {};
  bool _done(String k) => _steps[k] == true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final c = await _api.getAccountChecks();
      if (mounted) setState(() => _c = c);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _confirmAge() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.checksAdultTitle),
        content: Text(l10n.checksAdultConfirm),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.checksAdultYes)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final c = await _api.confirmAge();
      if (mounted) setState(() => _c = c);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _phone() async {
    final c = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => const _PhoneSheet(),
    );
    if (c != null && mounted) {
      setState(() => _c = c);
      AppToast.success(context, AppLocalizations.of(context).checksPhoneDone);
    }
  }

  Future<void> _identity() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const IdentityVerificationScreen()));
    _load();
  }

  Future<void> _openAndReload(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    try {
      final c = await _api.submitProviderReview();
      if (!mounted) return;
      setState(() => _c = c);
      final l10n = AppLocalizations.of(context);
      Celebrate.show(context, title: l10n.checksSubmittedTitle, message: l10n.checksSubmittedBody, anim: AppAnim.handshake);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final review = '${_c?['review_status'] ?? 'none'}';
    final idStatus = '${_c?['identity_status'] ?? 'none'}';
    final customerReady = _c?['customer_ready'] == true;
    final req = (_c?['requirements'] as Map?) ?? const {};
    final payout = '${_c?['payout_status'] ?? 'none'}';
    final certState = _c?['certificate_state'];

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, customerReady);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF7F8),
        appBar: AppBar(
          title: Text(l10n.checksTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _load();
      },
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                  children: [
                    Text(l10n.checksIntro, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black54, height: 1.45)),
                    const SizedBox(height: 16),
                    _section(l10n.checksForEveryone),
                    _step(0, Icons.mark_email_read_outlined, l10n.checksEmail, l10n.checksEmailSub, _done('email'), null),
                    _step(1, Icons.sms_outlined, l10n.checksPhone,
                        _done('phone') ? '${_c?['verified_phone'] ?? ''}' : l10n.checksPhoneSub, _done('phone'), _phone),
                    _step(2, Icons.cake_outlined, l10n.checksAdultTitle, l10n.checksAdultSub, _done('adult'), _confirmAge),
                    if (widget.showProviderSteps) ...[
                      const SizedBox(height: 18),
                      _section(l10n.checksForProviders),
                      _step(
                        3,
                        Icons.badge_outlined,
                        l10n.kycTitle,
                        switch (idStatus) {
                          'review' => l10n.kycReviewTitle,
                          'rejected' => l10n.kycRejectedTitle,
                          'pending' => l10n.kycPendingTitle,
                          _ => l10n.checksIdentitySub,
                        },
                        _done('identity'),
                        _identity,
                      ),
                      if (req['skill_proof'] == true)
                        _step(4, Icons.workspace_premium_outlined, l10n.checksSkills, l10n.pcSkillsSub, _done('skills'),
                            () => _openAndReload(const ProviderDocumentsScreen()), alwaysTap: true),
                      if (req['criminal_record'] == true)
                        _step(
                          5,
                          Icons.shield_outlined,
                          l10n.pcCertTitle,
                          switch (certState) {
                            'expired' => l10n.pcCertExpired,
                            'expiring' => l10n.pcCertExpiring(formatDay(context, '${_c?['certificate_expires_on'] ?? ''}')),
                            _ => l10n.pcCertSub,
                          },
                          _done('certificate'),
                          () => _openAndReload(const ProviderDocumentsScreen()),
                          warn: certState == 'expired',
                          alwaysTap: true,
                        ),
                      _step(
                        6,
                        Icons.draw_outlined,
                        l10n.pcAgreementTitle,
                        !_done('agreement') && _c?['agreement_version'] != null ? l10n.checksAgreementNew : l10n.checksAgreementSub,
                        _done('agreement'),
                        () => _openAndReload(const ProviderAgreementScreen()),
                        alwaysTap: true,
                      ),
                      _step(
                        7,
                        Icons.account_balance_outlined,
                        l10n.pcPayoutTitle,
                        switch (payout) {
                          'mismatch' => l10n.checksPayoutMismatch,
                          'pending' => l10n.pcPayoutPending,
                          'approved' => l10n.pcPayoutApproved,
                          'rejected' => l10n.pcPayoutRejected,
                          _ => l10n.checksPayoutSub,
                        },
                        _done('payout'),
                        () => _openAndReload(const PayoutAccountScreen()),
                        warn: payout == 'rejected',
                        alwaysTap: true,
                      ),
                      _step(
                        8,
                        Icons.verified_outlined,
                        l10n.checksReview,
                        switch (review) {
                          'pending' => l10n.checksReviewPending,
                          'approved' => l10n.checksReviewApproved,
                          'rejected' => '${l10n.checksReviewRejected} ${_c?['review_reason'] ?? ''}',
                          _ => l10n.checksReviewSub,
                        },
                        _done('review'),
                        null,
                        warn: review == 'rejected',
                      ),
                      if (_c?['provider_can_submit'] == true) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _busy ? null : _submit,
                            style: chunky(ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            )),
                            child: Text(l10n.checksSubmit,
                                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15.5, color: Colors.white)),
                          ),
                        ).animate().fadeIn().scale(begin: const Offset(0.96, 0.96)),
                      ],
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(t.toUpperCase(),
            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Colors.black45)),
      );

  Widget _step(int i, IconData icon, String title, String sub, bool done, VoidCallback? onTap,
      {bool warn = false, bool alwaysTap = false}) {
    final color = done ? const Color(0xFF16A34A) : (warn ? Colors.red.shade600 : AppColors.primary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: (done && !alwaysTap) || _busy ? null : onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withValues(alpha: done ? 0.35 : 0.15)),
            ),
            child: Row(children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
                child: Icon(done ? Icons.check_rounded : icon, color: color, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w600, color: Colors.black87)),
                  if (sub.trim().isNotEmpty)
                    Text(sub, style: GoogleFonts.poppins(fontSize: 12, color: warn ? Colors.red.shade600 : Colors.black45)),
                ]),
              ),
              if ((!done || alwaysTap) && onTap != null) Icon(Icons.chevron_right_rounded, color: color),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(delay: (60 * i).ms).slideX(begin: 0.04, end: 0);
  }
}

/// Enter number -> get SMS code -> enter code. Pops with the new checks.
class _PhoneSheet extends StatefulWidget {
  const _PhoneSheet();

  @override
  State<_PhoneSheet> createState() => _PhoneSheetState();
}

class _PhoneSheetState extends State<_PhoneSheet> {
  final _api = ApiService();
  final _phone = TextEditingController(text: '+995 ');
  final _code = TextEditingController();
  String? _sentTo;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _busy = true);
    try {
      final to = await _api.sendPhoneCode(_phone.text, language: Localizations.localeOf(context).languageCode);
      if (mounted) setState(() => _sentTo = to);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() async {
    setState(() => _busy = true);
    try {
      final c = await _api.checkPhoneCode(_sentTo!, _code.text.trim());
      if (mounted) Navigator.pop(context, c);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        AppToast.error(context, appErrorMessage(context, e));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final codeStep = _sentTo != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(codeStep ? l10n.checksEnterCode : l10n.checksPhone,
            style: GoogleFonts.poppins(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        Text(codeStep ? l10n.checksCodeSentTo(_sentTo!) : l10n.checksPhoneHint,
            style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54)),
        const SizedBox(height: 16),
        if (!codeStep)
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofocus: true,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]'))],
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.phone_iphone_rounded),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          )
        else
          TextField(
            controller: _code,
            keyboardType: TextInputType.number,
            autofocus: true,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 26, letterSpacing: 10, fontWeight: FontWeight.w600),
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) {
              if (v.length == 6 && !_busy) _check();
            },
            decoration: InputDecoration(
              counterText: '',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        const SizedBox(height: 14),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _busy ? null : (codeStep ? _check : _send),
            style: chunky(ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            )),
            child: _busy
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text(codeStep ? l10n.checksConfirm : l10n.checksSendCode,
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
        if (codeStep)
          TextButton(
            onPressed: _busy ? null : () => setState(() { _sentTo = null; _code.clear(); }),
            child: Text(l10n.checksChangeNumber),
          ),
      ]),
    );
  }
}
