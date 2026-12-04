// Brief task 8: read the full Provider Agreement, tick "I have read and agree",
// type your full name. The backend saves a signed PDF with the name, ID number,
// date, time and agreement version.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_lottie.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/celebrate.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/compliance_widgets.dart';

class ProviderAgreementScreen extends StatefulWidget {
  const ProviderAgreementScreen({super.key});

  @override
  State<ProviderAgreementScreen> createState() => _ProviderAgreementScreenState();
}

class _ProviderAgreementScreenState extends State<ProviderAgreementScreen> {
  final _api = ApiService();
  final _name = TextEditingController();
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _agree = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _name.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await _api.getProviderAgreement();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _canSign => _agree && _name.text.trim().split(RegExp(r'\s+')).length >= 2 && !_busy;

  Future<void> _sign() async {
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _api.signProviderAgreement(_name.text.trim());
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      await Celebrate.show(context, title: l10n.pcAgreementDoneTitle, message: l10n.pcAgreementDoneBody, anim: AppAnim.handshake);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPdf() async {
    try {
      await openSecureLink(await _api.getAgreementPdfUrl());
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final agreement = (_data?['agreement'] as Map?) ?? const {};
    final blocks = (agreement['blocks'] as List?) ?? const [];
    final signed = _data?['signed'] as Map?;
    final needsSigning = _data?['needs_signing'] != false;

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        title: Text(l10n.pcAgreementTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                if (signed != null && !needsSigning) ...[
                  StatusNote(
                    l10n.pcAgreementSignedOn('${signed['version']}', formatDay(context, '${signed['signed_at']}')),
                    color: kOk,
                    icon: Icons.verified_rounded,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _openPdf,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(l10n.pcAgreementViewPdf, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else if (signed != null) ...[
                  StatusNote(l10n.checksAgreementNew, color: kWait, icon: Icons.update_rounded),
                  const SizedBox(height: 16),
                ],
                SectionCard(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('${agreement['title'] ?? ''}',
                        style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    Text('${agreement['subtitle'] ?? ''}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
                    const SizedBox(height: 4),
                    Text(l10n.pcAgreementEnglish, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.black38)),
                    const SizedBox(height: 10),
                    for (final b in blocks) _block(b as Map),
                  ]),
                ).animate().fadeIn(),
                if (needsSigning) ...[
                  const SizedBox(height: 18),
                  SectionCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      CheckboxListTile(
                        value: _agree,
                        onChanged: _busy ? null : (v) => setState(() => _agree = v == true),
                        activeColor: AppColors.primary,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(l10n.pcAgreementAgree, style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w500)),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _name,
                        enabled: !_busy,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: l10n.pcAgreementNameLabel,
                          helperText: l10n.pcAgreementNameHint,
                          prefixIcon: const Icon(Icons.draw_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      PrimaryAction(label: l10n.pcAgreementSign, onPressed: _canSign ? _sign : null, busy: _busy),
                    ]),
                  ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.05, end: 0),
                ],
              ],
            ),
    );
  }

  Widget _block(Map b) {
    final text = '${b['text'] ?? ''}';
    switch (b['type']) {
      case 'h':
        return Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6),
          child: Text(text, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black87)),
        );
      case 'li':
        return Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('•  ', style: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.primary, height: 1.5)),
            Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black87, height: 1.5))),
          ]),
        );
      case 'note':
        // Translation notice: the English text is the one signed.
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.18)),
          ),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(Icons.translate_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black87, height: 1.5))),
          ]),
        );
      default:
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(text, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black87, height: 1.55)),
        );
    }
  }
}
