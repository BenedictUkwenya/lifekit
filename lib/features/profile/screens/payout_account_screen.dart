// Brief task 7: one Georgian bank account in the provider's own name, with
// proof. The backend compares the holder name with the verified ID; a
// mismatch goes to the LifeKit team and payouts wait until it is approved.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/compliance_widgets.dart';

/// GE + 2 check digits + 2-letter bank code + 16 digits, with the mod-97 check.
bool isValidGeorgianIban(String raw) {
  final iban = raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();
  if (!RegExp(r'^GE\d{2}[A-Z]{2}\d{16}$').hasMatch(iban)) return false;
  final rearranged = iban.substring(4) + iban.substring(0, 4);
  var rem = 0;
  for (final ch in rearranged.split('')) {
    final code = ch.codeUnitAt(0);
    final digits = code >= 65 ? '${code - 55}' : ch;
    for (final d in digits.split('')) {
      rem = (rem * 10 + int.parse(d)) % 97;
    }
  }
  return rem == 1;
}

/// Groups the IBAN in fours while typing.
class _IbanFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(' ', '').toUpperCase();
    final clipped = raw.length > 22 ? raw.substring(0, 22) : raw;
    final out = StringBuffer();
    for (var i = 0; i < clipped.length; i++) {
      if (i > 0 && i % 4 == 0) out.write(' ');
      out.write(clipped[i]);
    }
    final text = out.toString();
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

class PayoutAccountScreen extends StatefulWidget {
  const PayoutAccountScreen({super.key});

  @override
  State<PayoutAccountScreen> createState() => _PayoutAccountScreenState();
}

class _PayoutAccountScreenState extends State<PayoutAccountScreen> {
  final _api = ApiService();
  final _form = GlobalKey<FormState>();
  final _holder = TextEditingController();
  final _iban = TextEditingController();
  Map<String, dynamic>? _account;
  String? _proofId;
  File? _proofFile;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _holder.dispose();
    _iban.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final c = await _api.getProviderCompliance();
      final a = c['payout_account'] as Map?;
      if (!mounted) return;
      setState(() {
        _account = a == null ? null : Map<String, dynamic>.from(a);
        if (a != null) {
          _holder.text = '${a['holder_name'] ?? ''}';
          _iban.text = '${a['iban'] ?? ''}';
          _proofId = a['proof_document_id'] as String?;
        }
      });
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickProof() async {
    final f = await pickDocumentPhoto(context);
    if (f == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final doc = await _api.uploadProviderDocument(f, kind: 'payout_proof');
      if (mounted) setState(() { _proofId = doc['id'] as String?; _proofFile = f; });
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    if (_proofId == null) {
      AppToast.error(context, l10n.pcPayoutProofSub);
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await _api.savePayoutAccount(holderName: _holder.text.trim(), iban: _iban.text, proofDocumentId: _proofId!);
      if (!mounted) return;
      setState(() => _account = Map<String, dynamic>.from((r['payout_account'] as Map?) ?? const {}));
      if (r['name_mismatch'] == true) {
        AppToast.info(context, l10n.pcPayoutMismatch);
      } else {
        AppToast.success(context, l10n.pcSaved);
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = '${_account?['status'] ?? 'none'}';
    final mismatch = _account?['name_matches_id'] == false && status == 'pending';

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        title: Text(l10n.pcPayoutTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  Text(l10n.pcPayoutIntro, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black54, height: 1.45)),
                  const SizedBox(height: 14),
                  if (_account != null) ...[
                    if (mismatch)
                      StatusNote(l10n.pcPayoutMismatch, color: kWait, icon: Icons.warning_amber_rounded)
                    else if (status == 'approved')
                      StatusNote(l10n.pcPayoutApproved, color: kOk, icon: Icons.verified_rounded)
                    else if (status == 'rejected')
                      StatusNote('${l10n.pcPayoutRejected} ${_account?['reason'] ?? ''}', color: Colors.red.shade600, icon: Icons.error_outline_rounded)
                    else
                      StatusNote(l10n.pcPayoutPending, color: kWait, icon: Icons.schedule_rounded),
                    const SizedBox(height: 14),
                  ],
                  SectionCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      TextFormField(
                        controller: _holder,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: l10n.pcPayoutHolder,
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        validator: (v) => (v ?? '').trim().length < 3 ? l10n.pcPayoutHolderRequired : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _iban,
                        textCapitalization: TextCapitalization.characters,
                        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 ]')), _IbanFormatter()],
                        style: GoogleFonts.robotoMono(fontSize: 15),
                        decoration: InputDecoration(
                          labelText: l10n.pcPayoutIban,
                          hintText: 'GE00 XX00 0000 0000 0000 00',
                          prefixIcon: const Icon(Icons.account_balance_outlined),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        validator: (v) => isValidGeorgianIban(v ?? '') ? null : l10n.pcPayoutIbanInvalid,
                      ),
                    ]),
                  ).animate().fadeIn(),
                  const SizedBox(height: 14),
                  SectionCard(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l10n.pcPayoutProof, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(l10n.pcPayoutProofSub, style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
                      const SizedBox(height: 12),
                      if (_proofFile != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_proofFile!, height: 140, width: double.infinity, fit: BoxFit.cover),
                        ),
                      if (_proofId != null && _proofFile == null)
                        StatusNote(l10n.pcPayoutProofAdded, color: kOk, icon: Icons.check_circle_outline_rounded),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _pickProof,
                        icon: const Icon(Icons.upload_file_rounded),
                        label: Text(_proofId == null ? l10n.pcPayoutProofAdd : l10n.pcReplace,
                            style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size.fromHeight(46),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ]),
                  ).animate().fadeIn(delay: 80.ms),
                  const SizedBox(height: 10),
                  Text(l10n.pcPayoutChangeNote, style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.black38)),
                  const SizedBox(height: 16),
                  PrimaryAction(label: l10n.pcPayoutSave, onPressed: _save, busy: _busy),
                ],
              ),
            ),
    );
  }
}
