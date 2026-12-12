// Mobile versions of the web dashboard's review queues (brief v3, task 10):
// listings to approve (new + edits side by side), providers to verify,
// reports and flags, payment / certificate alerts, payouts and settings.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/services/api_service.dart';
import '../admin_strings.dart';
import '../widgets/admin_ui.dart';

String _s(dynamic v) => v == null ? '' : '$v';

List<String> _images(dynamic urls) {
  if (urls is! List) return const [];
  return urls.expand((u) => u is List ? u : [u]).whereType<String>().where((u) => u.startsWith('http')).toList();
}

/// Reject needs a reason the person will read (backend: at least 5 characters).
Future<String?> _askReason(BuildContext context, String title) async {
  final t = AdminStrings.of(context);
  final ctrl = TextEditingController();
  final ok = await showAdminSheet<bool>(
    context,
    title: title,
    builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AdminTextInput(controller: ctrl, label: t('rejectReasonLabel'), maxLines: 3),
      const SizedBox(height: 8),
      AdminButton(
        label: t('reject'),
        destructive: true,
        onPressed: () {
          if (ctrl.text.trim().length < 5) {
            adminToast(ctx, t('rejectReasonRequired'), error: true);
            return;
          }
          Navigator.pop(ctx, true);
        },
      ),
    ]),
  );
  final reason = ctrl.text.trim();
  ctrl.dispose();
  return ok == true ? reason : null;
}

Future<void> _openUrl(BuildContext context, String? url) async {
  if (url == null || url.isEmpty) return;
  final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);
  if (!ok && context.mounted) adminToast(context, AdminStrings.of(context)('openFailed'), error: true);
}

Widget _waiting(AdminStrings t, dynamic days) {
  final d = (days as num?)?.toInt();
  if (d == null) return const SizedBox.shrink();
  final late = d >= 5;
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: late ? AdminPalette.tintRose : AdminPalette.neutralBg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(t('workingDaysWaiting', {'n': '$d'}),
        style: adminText(10.5, weight: FontWeight.w600, color: late ? AdminPalette.danger : AdminPalette.textMuted)),
  );
}

// ═════════════════════════════════════════════════════════════════════════
// LISTINGS TO APPROVE
// ═════════════════════════════════════════════════════════════════════════

class AdminListingsScreen extends StatefulWidget {
  const AdminListingsScreen({super.key});

  @override
  State<AdminListingsScreen> createState() => _AdminListingsScreenState();
}

class _AdminListingsScreenState extends State<AdminListingsScreen> {
  final _api = ApiService();
  String _status = 'pending';

  /// Fields shown in the comparison, in this order.
  static const _fields = [
    'title', 'description', 'price', 'pricing_type', 'service_options',
    'service_type', 'category_name', 'location_text', 'image_urls',
  ];

  String _fieldLabel(AdminStrings t, String k) => switch (k) {
        'title' => t('serviceTitle'),
        'description' => t('description'),
        'price' => t('price'),
        'pricing_type' => t('pricingType'),
        'service_options' => t('serviceOptions'),
        'service_type' => t('serviceType'),
        'category_name' => t('category'),
        'location_text' => t('location'),
        'image_urls' => t('photos'),
        _ => k,
      };

  dynamic _current(Map s, String k) => k == 'category_name' ? (s['service_categories']?['name']) : s[k];

  String _text(String k, dynamic v) {
    if (v == null) return '—';
    if (k == 'price') return adminMoney(v);
    if (k == 'service_options' && v is List) {
      return v.whereType<Map>().map((o) => '${o['name'] ?? ''}: ${adminMoney(o['price'])}').join('\n');
    }
    final s = '$v'.trim();
    return s.isEmpty ? '—' : s;
  }

  Widget _photos(List<String> urls) => urls.isEmpty
      ? Text('—', style: adminText(13, color: AdminPalette.textFaint))
      : Wrap(spacing: 6, runSpacing: 6, children: [
          for (final u in urls.take(5))
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: CachedNetworkImage(imageUrl: u, width: 64, height: 64, fit: BoxFit.cover),
            ),
        ]);

  Future<void> _open(Map s, Future<void> Function() reload) async {
    final t = AdminStrings.of(context);
    final isEdit = s['kind'] == 'edit';
    final proposed = (s['proposed'] as Map?) ?? const {};
    final changed = isEdit ? _fields.where(proposed.containsKey).toList() : <String>[];

    final decision = await showAdminSheet<String>(
      context,
      title: isEdit ? t('reviewEdit') : t('reviewNewListing'),
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          AdminAvatar(url: s['profiles']?['profile_picture_url'], name: s['profiles']?['full_name'], radius: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text('${s['profiles']?['full_name'] ?? t('unknown')}\n${s['profiles']?['email'] ?? ''}',
                style: adminText(12.5, color: AdminPalette.textMuted)),
          ),
          _waiting(t, s['working_days_waiting']),
        ]),
        const SizedBox(height: 14),
        if (!isEdit) ...[
          _photos(_images(s['image_urls'])),
          const SizedBox(height: 10),
          for (final k in _fields.where((k) => k != 'image_urls'))
            if (_current(s, k) != null && _text(k, _current(s, k)) != '—') AdminField(_fieldLabel(t, k), _text(k, _current(s, k))),
        ] else ...[
          // Edits: what customers see now next to what the provider wants.
          Text(t('editCompareHint'), style: adminText(12, color: AdminPalette.textMuted)),
          const SizedBox(height: 10),
          for (final k in changed) ...[
            Text(_fieldLabel(t, k), style: adminText(13, weight: FontWeight.w700)),
            const SizedBox(height: 6),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: _compareBox(t('now'), k, _current(s, k), AdminPalette.neutralBg)),
              const SizedBox(width: 8),
              Expanded(child: _compareBox(t('proposed'), k, proposed[k], AdminPalette.tintMint)),
            ]),
            const SizedBox(height: 14),
          ],
        ],
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: AdminButton(label: t('reject'), outlined: true, destructive: true, onPressed: () => Navigator.pop(ctx, 'reject'))),
          const SizedBox(width: 12),
          Expanded(child: AdminButton(label: t('approve'), onPressed: () => Navigator.pop(ctx, 'approve'))),
        ]),
      ]),
    );
    if (decision == null || !mounted) return;
    String? reason;
    if (decision == 'reject') {
      reason = await _askReason(context, t('rejectListing'));
      if (reason == null || !mounted) return;
    }
    final ok = await adminRun(
      context,
      () => _api.adminListingDecision('${s['id']}', decision, reason: reason),
      success: decision == 'approve' ? t('serviceApproved') : t('serviceRejected'),
    );
    if (ok) await reload();
  }

  Widget _compareBox(String label, String k, dynamic v, Color bg) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: adminText(10.5, weight: FontWeight.w700, color: AdminPalette.textMuted)),
          const SizedBox(height: 4),
          k == 'image_urls' ? _photos(_images(v)) : Text(_text(k, v), style: adminText(13)),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    return AdminScaffold(
      title: t('listingsToApprove'),
      body: AdminLoader<List<dynamic>>(
        key: ValueKey(_status),
        load: () => _api.adminListings(status: _status),
        builder: (context, all, reload) {
          final items = all.whereType<Map>().toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                AdminFilterBar(
                  selected: _status,
                  onSelected: (v) => setState(() => _status = v),
                  options: {'pending': t.status('pending'), 'rejected': t.status('rejected'), 'hidden': t('hidden')},
                ),
                const SizedBox(height: 12),
                if (items.isEmpty) AdminEmptyState(icon: Icons.fact_check_outlined, message: t('noPendingServices')),
                for (final s in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      onTap: _status == 'pending' ? () => _open(s, reload) : null,
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: _images(s['image_urls']).isEmpty
                                ? Container(color: AdminPalette.tintRose, child: const Icon(Icons.design_services_outlined, color: AdminPalette.primary))
                                : CachedNetworkImage(imageUrl: _images(s['image_urls']).first, fit: BoxFit.cover),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Row(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: s['kind'] == 'edit' ? AdminPalette.tintAmber : AdminPalette.tintIndigo,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(s['kind'] == 'edit' ? t('kindEdit') : t('kindNew'),
                                    style: adminText(10, weight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(_s(s['title']),
                                    maxLines: 1, overflow: TextOverflow.ellipsis, style: adminText(14, weight: FontWeight.w600)),
                              ),
                            ]),
                            const SizedBox(height: 3),
                            Text('${s['profiles']?['full_name'] ?? t('unknown')} · ${s['service_categories']?['name'] ?? t('general')}',
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: adminText(12, color: AdminPalette.textMuted)),
                            if (_status != 'pending' && _s(s['review_reason']).isNotEmpty)
                              Text(_s(s['review_reason']), maxLines: 2, style: adminText(11.5, color: AdminPalette.danger)),
                            const SizedBox(height: 5),
                            _waiting(t, s['working_days_waiting']),
                          ]),
                        ),
                        if (_status == 'pending') const Icon(Icons.chevron_right_rounded, color: AdminPalette.textFaint),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// PROVIDERS TO VERIFY
// ═════════════════════════════════════════════════════════════════════════

class AdminVerificationsScreen extends StatefulWidget {
  const AdminVerificationsScreen({super.key});

  @override
  State<AdminVerificationsScreen> createState() => _AdminVerificationsScreenState();
}

class _AdminVerificationsScreenState extends State<AdminVerificationsScreen> {
  final _api = ApiService();
  String _status = 'pending';

  static const _stepKeys = ['email', 'phone', 'adult', 'identity', 'skills', 'certificate', 'agreement', 'payout'];

  Widget _check(String label, bool? ok) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: ok == true ? AdminPalette.tintMint : AdminPalette.neutralBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(ok == true ? Icons.check_rounded : Icons.remove_rounded,
              size: 12, color: ok == true ? AdminPalette.success : AdminPalette.textFaint),
          const SizedBox(width: 3),
          Text(label, style: adminText(10.5, weight: FontWeight.w600)),
        ]),
      );

  Future<void> _act(Future<void> Function() fn, String success, Future<void> Function() reload) async {
    final ok = await adminRun(context, fn, success: success);
    if (ok) await reload();
  }

  Future<void> _open(Map p, Future<void> Function() reload) async {
    final t = AdminStrings.of(context);
    final steps = (p['checks']?['steps'] as Map?) ?? const {};
    final idv = p['identity'] as Map?;
    final docs = ((p['documents'] as List?) ?? const []).whereType<Map>().toList();
    final acct = p['payout_account'] as Map?;
    final agreement = p['agreement'] as Map?;
    final canDecide = p['provider_review_status'] == 'pending';

    await showAdminSheet<void>(
      context,
      title: _s(p['full_name']).isEmpty ? t('provider') : _s(p['full_name']),
      builder: (ctx) {
        Future<void> run(Future<void> Function() fn, String msg) async {
          Navigator.pop(ctx);
          await _act(fn, msg, reload);
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(_s(p['email']), style: adminText(12.5, color: AdminPalette.textMuted)),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final k in _stepKeys)
              if (steps.containsKey(k)) _check(t('step_$k'), steps[k] == true),
          ]),
          const Divider(height: 28),

          // Identity
          AdminSectionTitle(t('identity')),
          if (idv == null)
            Text(t('notStarted'), style: adminText(13, color: AdminPalette.textFaint))
          else ...[
            Row(children: [AdminStatusPill(_s(idv['status'])), const Spacer()]),
            AdminField(t('nameOnId'), _s(idv['full_name'])),
            if (p['name_matches_id'] == false)
              Text(t('nameMismatch'), style: adminText(12, weight: FontWeight.w600, color: AdminPalette.danger)),
            AdminField(t('document'), [idv['document_type'], idv['nationality'], idv['document_expires_on']].whereType<Object>().join(' · ')),
            if (idv['face_match_score'] != null || idv['liveness_score'] != null)
              AdminField(t('scores'), '${t('faceMatch')} ${_s(idv['face_match_score'])} · ${t('liveness')} ${_s(idv['liveness_score'])}'),
            if (idv['status'] == 'review')
              Row(children: [
                Expanded(child: AdminButton(label: t('reject'), outlined: true, destructive: true,
                    onPressed: () => run(() => _api.adminIdentityDecision('${idv['id']}', 'reject'), t('saved')))),
                const SizedBox(width: 10),
                Expanded(child: AdminButton(label: t('approveId'),
                    onPressed: () => run(() => _api.adminIdentityDecision('${idv['id']}', 'approve'), t('saved')))),
              ]),
          ],
          const Divider(height: 28),

          // Documents
          AdminSectionTitle(t('documents')),
          if (docs.isEmpty) Text(t('none'), style: adminText(13, color: AdminPalette.textFaint)),
          for (final d in docs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AdminCard(
                padding: const EdgeInsets.all(10),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Expanded(child: Text(t('doc_${d['kind']}'), style: adminText(13, weight: FontWeight.w600))),
                    AdminStatusPill(_s(d['status'])),
                  ]),
                  if (_s(d['issued_on']).isNotEmpty) AdminField(t('issuedOn'), _s(d['issued_on'])),
                  Row(children: [
                    TextButton.icon(
                      onPressed: () => _openUrl(ctx, d['url']?.toString()),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: Text(t('open')),
                    ),
                    const Spacer(),
                    if (d['status'] == 'pending') ...[
                      TextButton(
                        onPressed: () async {
                          final r = await _askReason(ctx, t('rejectDocument'));
                          if (r != null) await run(() => _api.adminDocumentDecision('${d['id']}', 'reject', reason: r), t('saved'));
                        },
                        child: Text(t('reject'), style: adminText(13, color: AdminPalette.danger)),
                      ),
                      TextButton(
                        onPressed: () => run(() => _api.adminDocumentDecision('${d['id']}', 'approve'), t('saved')),
                        child: Text(t('approve'), style: adminText(13, weight: FontWeight.w700, color: AdminPalette.primary)),
                      ),
                    ],
                  ]),
                ]),
              ),
            ),
          const Divider(height: 20),

          // Payout account
          AdminSectionTitle(t('payoutAccount')),
          if (acct == null)
            Text(t('notStarted'), style: adminText(13, color: AdminPalette.textFaint))
          else ...[
            Row(children: [AdminStatusPill(_s(acct['status'])), const Spacer()]),
            AdminField(t('holderName'), _s(acct['holder_name'])),
            AdminField('IBAN', _s(acct['iban'])),
            if (acct['name_matches_id'] == false)
              Text(t('payoutNameMismatch'), style: adminText(12, weight: FontWeight.w600, color: AdminPalette.danger)),
            if (acct['status'] == 'pending')
              Row(children: [
                Expanded(child: AdminButton(label: t('reject'), outlined: true, destructive: true, onPressed: () async {
                  final r = await _askReason(ctx, t('rejectPayout'));
                  if (r != null) await run(() => _api.adminPayoutAccountDecision('${p['id']}', 'reject', reason: r), t('saved'));
                })),
                const SizedBox(width: 10),
                Expanded(child: AdminButton(label: t('approve'),
                    onPressed: () => run(() => _api.adminPayoutAccountDecision('${p['id']}', 'approve'), t('saved')))),
              ]),
          ],
          const Divider(height: 28),

          // Agreement
          AdminSectionTitle(t('agreement')),
          Text(
            agreement == null
                ? t('notSigned')
                : t('signedVersion', {'v': _s(agreement['version']), 'date': adminDate(ctx, agreement['signed_at'])}),
            style: adminText(13, color: agreement == null ? AdminPalette.textFaint : AdminPalette.textDark),
          ),
          const SizedBox(height: 20),

          if (canDecide)
            Row(children: [
              Expanded(child: AdminButton(label: t('reject'), outlined: true, destructive: true, onPressed: () async {
                final r = await _askReason(ctx, t('rejectProvider'));
                if (r != null) await run(() => _api.adminVerificationDecision('${p['id']}', 'reject', reason: r), t('saved'));
              })),
              const SizedBox(width: 10),
              Expanded(child: AdminButton(label: t('approveProvider'),
                  onPressed: () => run(() => _api.adminVerificationDecision('${p['id']}', 'approve'), t('providerApproved')))),
            ]),
        ]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    return AdminScaffold(
      title: t('providersToVerify'),
      body: AdminLoader<List<dynamic>>(
        key: ValueKey(_status),
        load: () => _api.adminVerifications(status: _status),
        builder: (context, all, reload) {
          final rows = all.whereType<Map>().toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                AdminFilterBar(
                  selected: _status,
                  onSelected: (v) => setState(() => _status = v),
                  options: {
                    'pending': t('readyForReview'),
                    'identity': t('identity'),
                    'documents': t('documents'),
                    'payout': t('payoutAccount'),
                    'approved': t.status('approved'),
                    'rejected': t.status('rejected'),
                  },
                ),
                const SizedBox(height: 12),
                if (rows.isEmpty) AdminEmptyState(icon: Icons.verified_user_outlined, message: t('nothingToVerify')),
                for (final p in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      onTap: () => _open(p, reload),
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        AdminAvatar(url: p['profile_picture_url'], name: p['full_name'], radius: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_s(p['full_name']).isEmpty ? _s(p['email']) : _s(p['full_name']),
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: adminText(14, weight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Row(children: [
                              AdminStatusPill(_s(p['provider_review_status'])),
                              const SizedBox(width: 6),
                              _waiting(t, p['working_days_waiting']),
                            ]),
                          ]),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: AdminPalette.textFaint),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// REPORTS AND FLAGS
// ═════════════════════════════════════════════════════════════════════════

class AdminModerationScreen extends StatefulWidget {
  const AdminModerationScreen({super.key});

  @override
  State<AdminModerationScreen> createState() => _AdminModerationScreenState();
}

class _AdminModerationScreenState extends State<AdminModerationScreen> {
  final _api = ApiService();

  Future<void> _action(String action, Future<void> Function() reload,
      {String? reportId, String? userId, String? serviceId}) async {
    final t = AdminStrings.of(context);
    String? note;
    if (action == 'warn' || action == 'suspend') {
      note = await _askReason(context, action == 'warn' ? t('warnProvider') : t('suspendProvider'));
      if (note == null) return;
    } else if (action == 'remove') {
      final sure = await adminConfirm(context,
          title: t('removeListing'), message: t('removeListingConfirm'), confirmLabel: t('remove'), destructive: true);
      if (!sure) return;
    }
    if (!mounted) return;
    final ok = await adminRun(context,
        () => _api.adminModerationAction(action, reportId: reportId, userId: userId, serviceId: serviceId, note: note),
        success: t('saved'));
    if (ok) await reload();
  }

  Widget _actions(List<(String, String)> items, void Function(String) onTap) => Wrap(spacing: 6, runSpacing: 6, children: [
        for (final (a, label) in items)
          OutlinedButton(
            onPressed: () => onTap(a),
            style: OutlinedButton.styleFrom(
              foregroundColor: a == 'suspend' || a == 'remove' ? AdminPalette.danger : AdminPalette.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(label, style: adminText(12, weight: FontWeight.w600)),
          ),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    return AdminScaffold(
      title: t('reportsAndFlags'),
      body: AdminLoader<Map<String, dynamic>>(
        load: _api.adminModeration,
        builder: (context, data, reload) {
          final reports = ((data['reports'] as List?) ?? const []).whereType<Map>().toList();
          final flags = ((data['flags'] as List?) ?? const []).whereType<Map>().toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                AdminSectionTitle('${t('reports')} (${reports.length})'),
                if (reports.isEmpty) AdminEmptyState(icon: Icons.flag_outlined, message: t('noReports')),
                for (final r in reports)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(_s(r['reason']), style: adminText(14, weight: FontWeight.w600)),
                        if (_s(r['details']).isNotEmpty) Text(_s(r['details']), style: adminText(12.5, color: AdminPalette.textMuted)),
                        const SizedBox(height: 6),
                        AdminField(t('reported'),
                            [r['reported']?['full_name'], r['service']?['title']].whereType<Object>().join(' · ')),
                        AdminField(t('reportedBy'), _s(r['reporter']?['full_name'])),
                        const SizedBox(height: 6),
                        _actions([
                          ('dismiss', t('dismiss')),
                          ('warn', t('warn')),
                          ('suspend', t('suspend')),
                          if (r['service_id'] != null) ('remove', t('removeListing')),
                        ], (a) => _action(a, reload,
                            reportId: '${r['id']}',
                            userId: r['reported_user_id']?.toString(),
                            serviceId: r['service_id']?.toString())),
                      ]),
                    ),
                  ),
                const SizedBox(height: 16),
                AdminSectionTitle('${t('flaggedProviders')} (${flags.length})'),
                if (flags.isEmpty) AdminEmptyState(icon: Icons.outlined_flag_rounded, message: t('noFlags')),
                for (final f in flags)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          AdminAvatar(url: f['profile_picture_url'], name: f['full_name'], radius: 18),
                          const SizedBox(width: 10),
                          Expanded(child: Text(_s(f['full_name']), style: adminText(14, weight: FontWeight.w600))),
                          if (f['provider_suspended_at'] != null) AdminStatusPill('suspended'),
                        ]),
                        const SizedBox(height: 6),
                        Text(
                          [
                            if (f['rating'] != null) '★ ${(f['rating'] as num).toStringAsFixed(1)} (${f['reviews']})',
                            t('reportsCount', {'n': _s(f['reports'])}),
                          ].join(' · '),
                          style: adminText(12.5, color: AdminPalette.textMuted),
                        ),
                        const SizedBox(height: 6),
                        _actions([
                          ('warn', t('warn')),
                          if (f['provider_suspended_at'] == null) ('suspend', t('suspend')) else ('unsuspend', t('unsuspend')),
                        ], (a) => _action(a, reload, userId: '${f['id']}')),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// ALERTS: card holds near day 30, certificates
// ═════════════════════════════════════════════════════════════════════════

class AdminAlertsScreen extends StatelessWidget {
  const AdminAlertsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    final api = ApiService();
    return AdminScaffold(
      title: t('alerts'),
      body: AdminLoader<(Map<String, dynamic>, List<dynamic>)>(
        load: () async => (await api.adminPaymentAlerts(), await api.adminCertificates()),
        builder: (context, data, reload) {
          final holds = ((data.$1['bookings'] as List?) ?? const []).whereType<Map>().toList();
          final certs = data.$2.whereType<Map>().where((c) => c['state'] != 'valid').toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                AdminSectionTitle('${t('cardHolds')} (${holds.length})'),
                Text(t('cardHoldsHint', {'day': _s(data.$1['alert_day'])}), style: adminText(12, color: AdminPalette.textMuted)),
                const SizedBox(height: 8),
                if (holds.isEmpty) AdminEmptyState(icon: Icons.credit_card_outlined, message: t('noHoldAlerts')),
                for (final b in holds)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_s(b['services']?['title']), style: adminText(14, weight: FontWeight.w600)),
                            Text('${_s(b['client']?['full_name'])} → ${_s(b['provider']?['full_name'])}',
                                style: adminText(12, color: AdminPalette.textMuted)),
                            const SizedBox(height: 4),
                            Row(children: [AdminStatusPill(_s(b['status'])), const SizedBox(width: 6), Text(adminMoney(b['total_amount']), style: adminText(12.5, weight: FontWeight.w600))]),
                          ]),
                        ),
                        Column(children: [
                          Text(t('holdDay', {'n': _s(b['hold_day'])}), style: adminText(12, weight: FontWeight.w700, color: AdminPalette.danger)),
                          Text(t('daysLeft', {'n': _s(b['days_left'])}), style: adminText(11, color: AdminPalette.textMuted)),
                        ]),
                      ]),
                    ),
                  ),
                const SizedBox(height: 16),
                AdminSectionTitle('${t('certificates')} (${certs.length})'),
                if (certs.isEmpty) AdminEmptyState(icon: Icons.verified_outlined, message: t('noCertificateAlerts')),
                for (final c in certs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      onTap: () => _openUrl(context, c['url']?.toString()),
                      padding: const EdgeInsets.all(12),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_s(c['profiles']?['full_name']), style: adminText(14, weight: FontWeight.w600)),
                            Text('${t('expires')} ${_s(c['expires_on'])}', style: adminText(12, color: AdminPalette.textMuted)),
                          ]),
                        ),
                        AdminStatusPill(_s(c['state'])),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// PAYOUTS
// ═════════════════════════════════════════════════════════════════════════

class AdminPayoutsScreen extends StatelessWidget {
  const AdminPayoutsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    final api = ApiService();
    return AdminScaffold(
      title: t('payouts'),
      body: AdminLoader<dynamic>(
        load: api.adminPayouts,
        builder: (context, data, reload) {
          final batches = ((data is Map ? data['batches'] : null) as List? ?? const []).whereType<Map>().toList();
          final held = ((data is Map ? data['held'] : null) as List? ?? const []).whereType<Map>().toList();
          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                AdminButton(
                  label: t('buildTodaysBatch'),
                  icon: Icons.playlist_add_check_rounded,
                  onPressed: () async {
                    final ok = await adminRun(context, () async => api.adminBuildPayouts(), success: t('saved'));
                    if (ok) await reload();
                  },
                ),
                const SizedBox(height: 16),
                if (held.isNotEmpty) ...[
                  AdminSectionTitle('${t('heldPayouts')} (${held.length})'),
                  for (final h in held)
                    AdminField('${_s(h['provider']?['full_name'])} · ${adminMoney(h['amount'])}', _s(h['hold_reason'])),
                  const SizedBox(height: 12),
                ],
                AdminSectionTitle(t('batches')),
                if (batches.isEmpty) AdminEmptyState(icon: Icons.account_balance_outlined, message: t('noBatches')),
                for (final b in batches)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: AdminCard(
                      padding: const EdgeInsets.all(12),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Row(children: [
                          Expanded(child: Text(_s(b['payout_date']), style: adminText(14, weight: FontWeight.w700))),
                          AdminStatusPill(_s(b['status'])),
                        ]),
                        const SizedBox(height: 4),
                        Text(t('batchSummary', {
                          'n': '${((b['payouts'] as List?) ?? const []).length}',
                          'total': adminMoney(b['total_amount'] ?? ((b['payouts'] as List?) ?? const []).fold<num>(0, (s, p) => s + ((p as Map)['amount'] as num? ?? 0))),
                        }), style: adminText(12.5, color: AdminPalette.textMuted)),
                        for (final p in ((b['payouts'] as List?) ?? const []).whereType<Map>().take(20))
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(children: [
                              Expanded(child: Text('${_s(p['provider']?['full_name'])}\n${_s(p['iban'])}', style: adminText(12))),
                              Text(adminMoney(p['amount']), style: adminText(12.5, weight: FontWeight.w600)),
                              if (p['status'] == 'failed') ...[const SizedBox(width: 6), AdminStatusPill('failed')],
                            ]),
                          ),
                        if (b['status'] != 'sent' && b['status'] != 'paid') ...[
                          const SizedBox(height: 10),
                          AdminButton(
                            label: t('markSent'),
                            outlined: true,
                            onPressed: () async {
                              final ok = await adminRun(context, () => api.adminMarkPayoutSent('${b['id']}'), success: t('saved'));
                              if (ok) await reload();
                            },
                          ),
                        ],
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ═════════════════════════════════════════════════════════════════════════
// BUSINESS SETTINGS
// ═════════════════════════════════════════════════════════════════════════

class AdminSettingsScreen extends StatelessWidget {
  const AdminSettingsScreen({super.key});

  Future<void> _edit(BuildContext context, Map s, Future<void> Function() reload) async {
    final t = AdminStrings.of(context);
    final api = ApiService();
    final ctrl = TextEditingController(text: _s(s['value']));
    final save = await showAdminSheet<bool>(
      context,
      title: _s(s['label']),
      builder: (ctx) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AdminTextInput(controller: ctrl, label: t('value')),
        if (s['min'] != null || s['max'] != null)
          Text('${t('allowed')}: ${_s(s['min'])} – ${_s(s['max'])}', style: adminText(12, color: AdminPalette.textMuted)),
        const SizedBox(height: 10),
        AdminButton(label: t('save'), onPressed: () => Navigator.pop(ctx, true)),
      ]),
    );
    final raw = ctrl.text.trim();
    ctrl.dispose();
    if (save != true || !context.mounted) return;
    final value = s['type'] == 'number' ? num.tryParse(raw) : raw;
    if (value == null) {
      adminToast(context, t('invalidNumber'), error: true);
      return;
    }
    final ok = await adminRun(context, () => api.adminSetSetting('${s['key']}', value), success: t('saved'));
    if (ok) await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    final api = ApiService();
    return AdminScaffold(
      title: t('businessSettings'),
      body: AdminLoader<List<dynamic>>(
        load: api.adminSettings,
        builder: (context, all, reload) {
          final rows = all.whereType<Map>().toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Text(t('settingsHint'), style: adminText(12.5, color: AdminPalette.textMuted)),
              const SizedBox(height: 12),
              AdminCard(
                padding: EdgeInsets.zero,
                child: Column(children: [
                  for (final (i, s) in rows.indexed) ...[
                    if (i > 0) const Divider(height: 1, color: AdminPalette.border),
                    if (s['type'] == 'boolean')
                      SwitchListTile(
                        value: s['value'] == true,
                        activeThumbColor: AdminPalette.primary,
                        title: Text(_s(s['label']), style: adminText(13.5)),
                        onChanged: (v) async {
                          final ok = await adminRun(context, () => api.adminSetSetting('${s['key']}', v), success: t('saved'));
                          if (ok) await reload();
                        },
                      )
                    else
                      ListTile(
                        title: Text(_s(s['label']), style: adminText(13.5)),
                        trailing: Text(_s(s['value']), style: adminText(13.5, weight: FontWeight.w700, color: AdminPalette.primary)),
                        onTap: () => _edit(context, s, reload),
                      ),
                  ],
                ]),
              ),
            ],
          );
        },
      ),
    );
  }
}
