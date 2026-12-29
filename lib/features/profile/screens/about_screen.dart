import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/company_info.dart';
import '../../../core/constants/legal_links.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/lk_ui.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';

/// Profile → About LifeKit: who runs the app (Rosclan LLC) and how to reach
/// us. Flitt requires the company details here and on the website.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _open(String url) async {
    final uri = Uri.parse(url);
    final ok = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    if (!ok) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        title: Text(l10n.aboutTitle,
            style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
        backgroundColor: const Color(0xFFFAFAFA),
        elevation: 0,
        leading: const BackButton(color: Colors.black),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // Brand header
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryBright],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.favorite_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('LifeKit',
                      style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(l10n.aboutTagline,
                      style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.9), fontSize: 13, height: 1.4)),
                ]),
              ),
            ]),
          ).fadeSlideIn(),
          const SizedBox(height: 24),
          _label(l10n.aboutCompanyTitle),
          Container(
            decoration: Lk.card(),
            child: Column(children: [
              _row(Icons.apartment_rounded, CompanyInfo.name, l10n.aboutOperator),
              _divider(),
              _row(Icons.badge_outlined, CompanyInfo.idCode, l10n.aboutIdCode),
              _divider(),
              _row(Icons.place_outlined, l10n.aboutAddress, l10n.aboutAddressLabel),
              _divider(),
              _row(Icons.call_outlined, CompanyInfo.phone, l10n.aboutPhone,
                  onTap: () => launchUrl(Uri.parse(CompanyInfo.phoneHref))),
              _divider(),
              _row(Icons.mail_outline_rounded, CompanyInfo.email, l10n.aboutEmail,
                  onTap: () => launchUrl(Uri.parse('mailto:${CompanyInfo.email}'))),
              _divider(),
              _row(Icons.language_rounded, CompanyInfo.website, l10n.aboutWebsite,
                  // The website sells plans by card, so it only opens where the
                  // app sells plans itself (Google Play payments policy).
                  onTap: StoreRules.showPlans ? () => _open(CompanyInfo.websiteUrl) : null),
            ]),
          ).fadeSlideIn(index: 1),
          const SizedBox(height: 24),
          _label(l10n.aboutLegal),
          Container(
            decoration: Lk.card(),
            child: Column(children: [
              _row(Icons.description_outlined, l10n.profileTermsOfService, null,
                  onTap: () => _open(LegalLinks.inAppLanguage(context, LegalLinks.termsOfService))),
              _divider(),
              _row(Icons.privacy_tip_outlined, l10n.profilePrivacyPolicy, null,
                  onTap: () => _open(LegalLinks.inAppLanguage(context, LegalLinks.privacyPolicy))),
            ]),
          ).fadeSlideIn(index: 2),
          const SizedBox(height: 18),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.lock_outline_rounded, size: 16, color: Colors.grey[500]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(l10n.aboutPaymentsNote,
                  style: GoogleFonts.poppins(fontSize: 12, height: 1.5, color: Colors.grey[600])),
            ),
          ]),
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 10),
        child: Text(text, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700)),
      );

  Widget _divider() => Divider(height: 1, indent: 56, color: Colors.grey.shade100);

  Widget _row(IconData icon, String value, String? label, {VoidCallback? onTap}) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: Lk.blush, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, size: 17, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (label != null)
              Text(label, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600])),
            Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: onTap != null && label != null ? AppColors.primary : AppColors.textDark)),
          ]),
        ),
        if (onTap != null) Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
      ]),
    );
    return onTap == null ? content : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(24), child: content);
  }
}
