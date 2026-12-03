// Brief task 6: proof of skills for skilled categories, and the certificate of
// no criminal record (babysitters, and tutors who teach under-18s). Which ones
// apply comes from the backend (`checks.requirements`), driven by settings.
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/compliance_widgets.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

class ProviderDocumentsScreen extends StatefulWidget {
  const ProviderDocumentsScreen({super.key});

  @override
  State<ProviderDocumentsScreen> createState() => _ProviderDocumentsScreenState();
}

class _ProviderDocumentsScreenState extends State<ProviderDocumentsScreen> {
  final _api = ApiService();
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _busy = false;

  Map get _checks => (_data?['checks'] as Map?) ?? const {};
  Map get _req => (_checks['requirements'] as Map?) ?? const {};
  List<Map> _docs(String kind) =>
      ((_data?['documents'] as List?) ?? const []).cast<Map>().where((d) => d['kind'] == kind).toList();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _api.getProviderCompliance();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() job) async {
    setState(() => _busy = true);
    try {
      await job();
      await _load();
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _uploadSkill() async {
    final l10n = AppLocalizations.of(context);
    final note = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.pcSkillsTitle),
        content: TextField(
          controller: note,
          autofocus: true,
          decoration: InputDecoration(hintText: l10n.pcSkillsNoteHint),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.pcUpload)),
        ],
      ),
    );
    final text = note.text.trim();
    note.dispose();
    if (ok != true || !mounted) return;
    final f = await pickDocumentPhoto(context);
    if (f == null) return;
    await _run(() => _api.uploadProviderDocument(f, kind: 'skill_proof', note: text));
  }

  Future<void> _uploadCertificate() async {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final issued = await showDatePicker(
      context: context,
      helpText: l10n.pcCertPickDate,
      initialDate: now,
      firstDate: DateTime(now.year, now.month - 3, now.day),
      lastDate: now,
    );
    if (issued == null || !mounted) return;
    final f = await pickDocumentPhoto(context);
    if (f == null) return;
    final day = '${issued.year.toString().padLeft(4, '0')}-${issued.month.toString().padLeft(2, '0')}-${issued.day.toString().padLeft(2, '0')}';
    await _run(() => _api.uploadProviderDocument(f, kind: 'criminal_record', issuedOn: day));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final needsSkills = _req['skill_proof'] == true;
    final needsCert = _req['criminal_record'] == true;
    final isTutor = _req['is_tutor'] == true;
    final certState = _checks['certificate_state'];
    final certExpires = '${_checks['certificate_expires_on'] ?? ''}';

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        title: Text(l10n.pcDocsTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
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
                  if (isTutor) ...[
                    SectionCard(
                      padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                      child: SwitchListTile(
                        value: _checks['teaches_minors'] == true,
                        onChanged: _busy ? null : (v) => _run(() => _api.setTeachesMinors(v)),
                        activeThumbColor: AppColors.primary,
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.pcTeachesMinors, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w600)),
                        subtitle: Text(l10n.pcTeachesMinorsSub, style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (!needsSkills && !needsCert)
                    StatusNote(l10n.pcNoDocsNeeded, color: kOk, icon: Icons.check_circle_outline_rounded),
                  if (needsSkills) ...[
                    _docSection(
                      title: l10n.pcSkillsTitle,
                      sub: l10n.pcSkillsSub,
                      docs: _docs('skill_proof'),
                      onAdd: _uploadSkill,
                      addLabel: l10n.pcUpload,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (needsCert)
                    _docSection(
                      title: l10n.pcCertTitle,
                      sub: l10n.pcCertSub,
                      docs: _docs('criminal_record'),
                      onAdd: _uploadCertificate,
                      addLabel: _docs('criminal_record').isEmpty ? l10n.pcUpload : l10n.pcCertRenew,
                      header: switch (certState) {
                        'expired' => StatusNote(l10n.pcCertExpired, color: Colors.red.shade600, icon: Icons.error_outline_rounded),
                        'expiring' => StatusNote(l10n.pcCertExpiring(formatDay(context, certExpires)), color: kWait, icon: Icons.schedule_rounded),
                        'valid' => StatusNote(l10n.pcCertExpires(formatDay(context, certExpires)), color: kOk, icon: Icons.verified_rounded),
                        _ => null,
                      },
                    ),
                ],
              ),
            ),
    );
  }

  Widget _docSection({
    required String title,
    required String sub,
    required List<Map> docs,
    required VoidCallback onAdd,
    required String addLabel,
    Widget? header,
  }) {
    final l10n = AppLocalizations.of(context);
    return SectionCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 2),
        Text(sub, style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45)),
        if (header != null) ...[const SizedBox(height: 12), header],
        const SizedBox(height: 8),
        for (final d in docs)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.description_outlined, color: AppColors.primary),
            title: Text('${d['note'] ?? d['file_name'] ?? ''}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 13.5)),
            subtitle: d['status'] == 'rejected' && d['reason'] != null
                ? Text('${d['reason']}', style: GoogleFonts.poppins(fontSize: 12, color: Colors.red.shade600))
                : (d['issued_on'] != null
                    ? Text(formatDay(context, '${d['issued_on']}'), style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45))
                    : null),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              DocStatusPill('${d['status']}'),
              if (d['status'] == 'pending')
                IconButton(
                  tooltip: l10n.pcDocRemove,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  onPressed: _busy ? null : () => _run(() => _api.deleteProviderDocument('${d['id']}')),
                ),
            ]),
            onTap: () async {
              try {
                await openSecureLink(await _api.getProviderDocumentUrl('${d['id']}'));
              } catch (e) {
                if (mounted) AppToast.error(context, appErrorMessage(context, e));
              }
            },
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: _busy ? null : onAdd,
          icon: const Icon(Icons.add_rounded),
          label: Text(addLabel, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ]),
    ).animate().fadeIn();
  }
}
