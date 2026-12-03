// Brief task 6: provider identity check (ID scan + live selfie) through Didit.
// The backend creates the Didit session; the hosted flow opens in an in-app
// browser; when the user comes back we ask the backend for the result.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

class IdentityVerificationScreen extends StatefulWidget {
  const IdentityVerificationScreen({super.key});

  @override
  State<IdentityVerificationScreen> createState() => _IdentityVerificationScreenState();
}

class _IdentityVerificationScreenState extends State<IdentityVerificationScreen> with WidgetsBindingObserver {
  final _api = ApiService();
  Map<String, dynamic>? _status;
  bool _loading = true;
  bool _starting = false;
  bool _awaitingReturn = false;
  Timer? _poll;

  String get _state => '${_status?['status'] ?? 'none'}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from Didit's page: check the result, then keep checking briefly
    // because Didit can take a few seconds to decide.
    if (state == AppLifecycleState.resumed && _awaitingReturn) {
      _awaitingReturn = false;
      _refresh();
      var tries = 0;
      _poll?.cancel();
      _poll = Timer.periodic(const Duration(seconds: 4), (t) {
        if (++tries > 8 || !['pending', 'none'].contains(_state)) {
          t.cancel();
          return;
        }
        _refresh(quiet: true);
      });
    }
  }

  Future<void> _refresh({bool quiet = false}) async {
    if (!quiet) setState(() => _loading = true);
    try {
      final before = _state;
      final s = await _api.getIdentityStatus();
      if (!mounted) return;
      setState(() => _status = s);
      if (before != 'approved' && _state == 'approved' && _status != null && quiet) {
        final l10n = AppLocalizations.of(context);
        Celebrate.show(context, title: l10n.kycApprovedTitle, message: l10n.kycApprovedBody, anim: AppAnim.handshake);
      }
    } catch (e) {
      if (mounted && !quiet) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted && !quiet) setState(() => _loading = false);
    }
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      final lang = Localizations.localeOf(context).languageCode;
      final url = await _api.startIdentityVerification(language: lang);
      _awaitingReturn = true;
      final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
      if (!ok) await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (e) {
      _awaitingReturn = false;
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F8),
      appBar: AppBar(
        title: Text(l10n.kycTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _refresh();
      },
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [_hero(l10n), const SizedBox(height: 20), ..._body(l10n)],
              ),
            ),
    );
  }

  Widget _hero(AppLocalizations l10n) {
    final (IconData icon, Color color, String title, String sub) = switch (_state) {
      'approved' => (Icons.verified_rounded, const Color(0xFF16A34A), l10n.kycApprovedTitle, l10n.kycApprovedBody),
      'review' => (Icons.hourglass_top_rounded, const Color(0xFFE08A00), l10n.kycReviewTitle, l10n.kycReviewBody),
      'rejected' => (
          Icons.error_outline_rounded,
          Colors.red.shade600,
          l10n.kycRejectedTitle,
          _status?['document_rejected'] == true ? l10n.kycWrongDocument : l10n.kycRejectedBody
        ),
      'pending' => (Icons.badge_outlined, AppColors.primary, l10n.kycPendingTitle, l10n.kycPendingBody),
      _ => (Icons.badge_outlined, AppColors.primary, l10n.kycIntroTitle, l10n.kycIntroBody),
    };
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        boxShadow: [BoxShadow(color: color.withValues(alpha: 0.10), blurRadius: 24, offset: const Offset(0, 8))],
      ),
      child: Column(children: [
        Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
          child: Icon(icon, size: 40, color: color),
        ).animate().scale(begin: const Offset(0.6, 0.6), duration: 450.ms, curve: Curves.easeOutBack),
        const SizedBox(height: 14),
        Text(title,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black54, height: 1.45)),
      ]),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.06, end: 0);
  }

  List<Widget> _body(AppLocalizations l10n) {
    final canStart = ['none', 'pending', 'rejected', 'expired'].contains(_state);
    return [
      if (canStart) ...[
        for (final (i, (icon, text)) in [
          (Icons.credit_card_rounded, l10n.kycStepDocument),
          (Icons.face_retouching_natural_rounded, l10n.kycStepSelfie),
          (Icons.lock_outline_rounded, l10n.kycStepPrivacy),
        ].indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                child: Icon(icon, size: 19, color: AppColors.primary),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black87))),
            ]),
          ).animate().fadeIn(delay: (120 + i * 80).ms).slideX(begin: 0.05, end: 0),
        const SizedBox(height: 18),
        SizedBox(
          height: 54,
          child: ElevatedButton(
            onPressed: _starting ? null : _start,
            style: chunky(ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            )),
            child: _starting
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                : Text(
                    _state == 'pending' ? l10n.kycContinue : (_state == 'none' ? l10n.kycStart : l10n.kycTryAgain),
                    style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15.5, color: Colors.white),
                  ),
          ),
        ),
      ],
      if (_state == 'pending' || _state == 'review') ...[
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () => _refresh(),
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.kycCheckResult),
        ),
      ],
    ];
  }
}
