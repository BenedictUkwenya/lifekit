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
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../core/utils/category_icons.dart' show LineGlyph;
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
    // The sheet's field had focus: close the keyboard however it was closed.
    FocusManager.instance.primaryFocus?.unfocus();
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

    final everyone = <_Step>[
      _Step(Icons.mark_email_read_outlined, l10n.checksEmail, l10n.checksEmailSub, _done('email'), null),
      // Only while an admin requires phone codes (needs the SMS provider live).
      if (req['phone'] != false || _done('phone'))
        _Step(Icons.sms_outlined, l10n.checksPhone,
            _done('phone') ? '${_c?['verified_phone'] ?? ''}' : l10n.checksPhoneSub, _done('phone'), _phone),
      _Step(Icons.cake_outlined, l10n.checksAdultTitle, l10n.checksAdultSub, _done('adult'), _confirmAge),
    ];
    final provider = <_Step>[
      if (widget.showProviderSteps) ...[
        _Step(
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
          warn: idStatus == 'rejected',
        ),
        if (req['skill_proof'] == true)
          _Step(Icons.workspace_premium_outlined, l10n.checksSkills, l10n.pcSkillsSub, _done('skills'),
              () => _openAndReload(const ProviderDocumentsScreen()), alwaysTap: true),
        if (req['criminal_record'] == true)
          _Step(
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
        _Step(
          Icons.draw_outlined,
          l10n.pcAgreementTitle,
          !_done('agreement') && _c?['agreement_version'] != null ? l10n.checksAgreementNew : l10n.checksAgreementSub,
          _done('agreement'),
          () => _openAndReload(const ProviderAgreementScreen()),
          alwaysTap: true,
        ),
        _Step(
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
        _Step(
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
      ],
    ];
    final all = [...everyone, ...provider];
    final doneCount = all.where((s) => s.done).length;
    // The first open step that can be acted on is "next".
    final next = all.where((s) => !s.done && s.onTap != null).firstOrNull;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context, customerReady);
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: LkBackground(
          child: SafeArea(
            bottom: false,
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () {
                      AppCache.instance.clear(); // a pull means fresh data
                      return _load();
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                      children: [
                        Row(children: [
                          LkRoundButton(
                            glyph: 'M15 5l-7 7 7 7',
                            onTap: () => Navigator.pop(context, customerReady),
                          ),
                          const SizedBox(width: 14),
                          Expanded(child: Text(l10n.checksTitle, style: Lk.title(24))),
                        ]),
                        const SizedBox(height: 18),
                        _progressCard(l10n, doneCount, all.length, next).animate().fadeIn().slideY(begin: 0.06, end: 0),
                        const SizedBox(height: 22),
                        _section(l10n.checksForEveryone),
                        _group(everyone, next, 0),
                        if (provider.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          _section(l10n.checksForProviders),
                          _group(provider, next, everyone.length),
                        ],
                        if (_c?['provider_can_submit'] == true) ...[
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _busy ? null : _submit,
                              style: chunky(ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                              )),
                              child: Text(l10n.checksSubmit,
                                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15.5, color: Colors.white)),
                            ),
                          ).animate().fadeIn().scale(begin: const Offset(0.96, 0.96)),
                        ],
                        const SizedBox(height: 18),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Text(l10n.checksIntro,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(fontSize: 12, color: Lk.muted, height: 1.5)),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  /// Dark card with a progress ring and what to do next.
  Widget _progressCard(AppLocalizations l10n, int done, int total, _Step? next) {
    final all = done >= total;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF2B0B14), Color(0xFF6B1F33)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: const Color(0xFF2B0B14).withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 12)),
        ],
      ),
      child: Row(children: [
        SizedBox(
          width: 76,
          height: 76,
          child: Stack(alignment: Alignment.center, children: [
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: total == 0 ? 0 : done / total),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => SizedBox.expand(
                child: CircularProgressIndicator(
                  value: v,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  backgroundColor: Colors.white.withValues(alpha: 0.14),
                  color: all ? const Color(0xFF8FE0A6) : const Color(0xFFF6B3C1),
                ),
              ),
            ),
            Text('$done/$total',
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              all ? l10n.checksAllDone : l10n.checksProgress(done, total),
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 16.5, fontWeight: FontWeight.w700, height: 1.25),
            ),
            if (!all && next != null) ...[
              const SizedBox(height: 6),
              Text(l10n.checksNextStep(next.title),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.75), fontSize: 12.5, height: 1.35)),
              const SizedBox(height: 12),
              Pressable(
                onTap: _busy ? null : next.onTap,
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(l10n.checksContinue,
                        style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 6),
                    const LineGlyph(Lk.gArrow, size: 15, color: AppColors.primary, stroke: 2.2),
                  ]),
                ),
              ),
            ],
          ]),
        ),
      ]),
    );
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 10, left: 4),
        child: Text(t, style: Lk.title(17)),
      );

  /// One white card holding a group of steps, separated by thin lines.
  Widget _group(List<_Step> steps, _Step? next, int offset) => Container(
        decoration: Lk.card(radius: 26),
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(children: [
          for (final (i, s) in steps.indexed) ...[
            if (i > 0) const Divider(height: 1, thickness: 1, indent: 72, endIndent: 18, color: Color(0xFFF2ECEE)),
            _step(offset + i, s, identical(s, next)),
          ],
        ]),
      );

  Widget _step(int i, _Step s, bool isNext) {
    final l10n = AppLocalizations.of(context);
    const green = Color(0xFF22A060);
    final tone = s.done ? green : (s.warn ? const Color(0xFFE0524F) : AppColors.primary);
    final tappable = !_busy && s.onTap != null && (!s.done || s.alwaysTap);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: tappable ? s.onTap : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
        child: Row(children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: s.done ? green : tone.withValues(alpha: isNext ? 0.14 : 0.08),
              border: isNext ? Border.all(color: tone.withValues(alpha: 0.45), width: 1.5) : null,
            ),
            child: Icon(s.done ? Icons.check_rounded : s.icon, color: s.done ? Colors.white : tone, size: 21),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                  child: Text(s.title,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: s.done ? Lk.muted : Lk.ink,
                      )),
                ),
                if (isNext) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: Lk.blush, borderRadius: BorderRadius.circular(10)),
                    child: Text(l10n.checksNextBadge,
                        style: GoogleFonts.poppins(fontSize: 10, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ),
                ],
              ]),
              if (s.sub.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(s.sub,
                    style: GoogleFonts.poppins(
                        fontSize: 12, height: 1.35, color: s.warn ? const Color(0xFFE0524F) : const Color(0xFF8A8A8A))),
              ],
            ]),
          ),
          if (tappable) ...[
            const SizedBox(width: 8),
            LineGlyph(Lk.gChevron, size: 18, color: s.done ? const Color(0xFFB5B5B5) : tone, stroke: 2.2),
          ],
        ]),
      ),
    ).animate().fadeIn(delay: (50 * i).ms).slideX(begin: 0.03, end: 0);
  }
}

class _Step {
  final IconData icon;
  final String title;
  final String sub;
  final bool done;
  final VoidCallback? onTap;
  final bool warn;
  final bool alwaysTap;
  const _Step(this.icon, this.title, this.sub, this.done, this.onTap, {this.warn = false, this.alwaysTap = false});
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
    FocusManager.instance.primaryFocus?.unfocus();
    SystemChannels.textInput.invokeMethod<void>('TextInput.hide');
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
