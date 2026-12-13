import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';
import '../admin_strings.dart';
import '../../../core/utils/store_rules.dart';
import '../widgets/admin_ui.dart';

/// Booking monitor with overdue nudges (web: Transactions page).
class AdminBookingsScreen extends StatefulWidget {
  /// 'all', 'overdue' or a status; the home "Overdue jobs" row opens 'overdue'.
  final String initialFilter;
  const AdminBookingsScreen({super.key, this.initialFilter = 'all'});

  @override
  State<AdminBookingsScreen> createState() => _AdminBookingsScreenState();
}

class _AdminBookingsScreenState extends State<AdminBookingsScreen> {
  final _api = ApiService();
  late String _filter = widget.initialFilter;
  String _query = '';

  Future<void> _details(Map b) async {
    final t = AdminStrings.of(context);
    final overdue = b['is_overdue'] == true;
    final nudge = await showAdminSheet<bool>(
      context,
      title: t('bookingDetails'),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: AdminField(t('reference'), adminRef(b['id']))),
              AdminStatusPill('${b['status']}'),
            ],
          ),
          AdminField(t('service'), '${b['services']?['title'] ?? '—'}'),
          AdminField(t('client'), '${b['profiles']?['full_name'] ?? t('unknown')}'),
          AdminField(
            t('provider'),
            '${b['services']?['profiles']?['full_name'] ?? t('unknown')}',
          ),
          AdminField(
            t('amount'),
            adminMoney(b['total_price']),
            valueColor: AdminPalette.primary,
          ),
          AdminField(t('scheduledFor'), adminDate(ctx, b['scheduled_time'], withTime: true)),
          AdminField(t('created'), adminDate(ctx, b['created_at'], withTime: true)),
          // Where the money goes (payments brief step 4).
          if (b['money'] is Map) ...() {
            final m = b['money'] as Map;
            final card = m['payment_method'] == 'card';
            return <Widget>[
              const Divider(height: 24),
              AdminSectionTitle(t('moneyBreakdown')),
              AdminField(t('servicePrice'), adminMoney(m['service_price'])),
              AdminField(t('lifekitFee'), adminMoney(m['service_fee'])),
              if (card) ...[
                AdminField(t('captured'), m['captured'] == null ? t('heldOnCard') : adminMoney(m['captured'])),
                AdminField(
                  '${t('flittFee')}${m['flitt_fee_estimated'] == true ? ' (${t('estimated')})' : ''}',
                  adminMoney(m['flitt_fee']),
                ),
                if ((m['refunded'] as num? ?? 0) > 0) AdminField(t('refunded'), adminMoney(m['refunded'])),
              ] else
                AdminField(t('payment'), t('paidDirectly')),
              AdminField(t('providerShare'), adminMoney(m['provider_share'])),
              if (card && m['captured'] != null)
                AdminField(t('lifekitNet'), adminMoney(m['lifekit_net']), valueColor: AdminPalette.primary),
              if (m['flitt_reference'] != null) AdminField(t('flittRef'), '${m['flitt_reference']}'),
            ];
          }(),
          if (overdue) ...[
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AdminPalette.warningBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AdminPalette.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t('overdueExplainer'),
                      style: adminText(12, color: AdminPalette.warning),
                    ),
                  ),
                ],
              ),
            ),
            AdminButton(
              label: t('sendNudge'),
              icon: Icons.notifications_active_outlined,
              onPressed: () => Navigator.pop(ctx, true),
            ),
          ],
        ],
      ),
    );
    if (nudge == true && mounted) {
      await adminRun(
        context,
        () => _api.adminNudgeBooking('${b['id']}'),
        success: t('nudgeSent'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    return AdminScaffold(
      title: t('transactions'),
      body: AdminLoader<Map<String, dynamic>>(
        load: _api.adminBookings,
        builder: (context, data, reload) {
          final all = (data['bookings'] as List?)?.whereType<Map>().toList() ?? [];
          final overdueCount = all.where((b) => b['is_overdue'] == true).length;
          final volume = all.fold<double>(
            0,
            (s, b) => s + ((num.tryParse('${b['total_price']}') ?? 0)).toDouble(),
          );
          final q = _query.toLowerCase();
          final items = all.where((b) {
            if (_filter == 'overdue' && b['is_overdue'] != true) return false;
            if (_filter != 'all' && _filter != 'overdue' && b['status'] != _filter) {
              return false;
            }
            if (q.isEmpty) return true;
            return '${b['services']?['title']} ${b['profiles']?['full_name']} ${b['services']?['profiles']?['full_name']} ${b['id']}'
                .toLowerCase()
                .contains(q);
          }).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              Row(
                children: [
                  Expanded(
                    child: AdminStatTile(
                      icon: Icons.receipt_long_outlined,
                      label: t('recentVolume'),
                      value: adminMoney(volume),
                      tint: AdminPalette.tintIndigo,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: AdminStatTile(
                      icon: Icons.schedule_rounded,
                      label: t('overdueJobs'),
                      value: '$overdueCount',
                      tint: overdueCount > 0 ? AdminPalette.warningBg : AdminPalette.tintMint,
                      onTap: () => setState(() => _filter = 'overdue'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              AdminSearchField(
                hint: t('searchBookings'),
                onChanged: (v) => setState(() => _query = v),
              ),
              const SizedBox(height: 12),
              AdminFilterBar(
                selected: _filter,
                onSelected: (v) => setState(() => _filter = v),
                options: {
                  'all': t('all'),
                  'overdue': t.status('overdue'),
                  for (final s in [
                    'requested',
                    'booked',
                    'awaiting_confirmation',
                    'completed',
                    'disputed',
                    'cancelled',
                    'late_cancelled',
                    'refunded',
                    'paid_out',
                  ])
                    s: t.status(s),
                },
              ),
              const SizedBox(height: 12),
              if (items.isEmpty)
                AdminEmptyState(icon: Icons.receipt_long_outlined, message: t('noResults')),
              for (final b in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AdminCard(
                    onTap: () => _details(b),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${b['services']?['title'] ?? '—'}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: adminText(14, weight: FontWeight.w600),
                              ),
                            ),
                            Text(
                              adminMoney(b['total_price']),
                              style: adminText(14, weight: FontWeight.w700, color: AdminPalette.primary),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${b['profiles']?['full_name'] ?? t('unknown')} → ${b['services']?['profiles']?['full_name'] ?? t('unknown')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: adminText(12, color: AdminPalette.textMuted),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            AdminStatusPill('${b['status']}'),
                            if (b['is_overdue'] == true) ...[
                              const SizedBox(width: 6),
                              const AdminStatusPill('overdue'),
                            ],
                            const Spacer(),
                            Text(
                              adminDate(context, b['scheduled_time'] ?? b['created_at']),
                              style: adminText(11, color: AdminPalette.textFaint),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Disputed bookings awaiting an admin verdict (web: Disputes page).
class AdminDisputesScreen extends StatefulWidget {
  const AdminDisputesScreen({super.key});

  @override
  State<AdminDisputesScreen> createState() => _AdminDisputesScreenState();
}

class _AdminDisputesScreenState extends State<AdminDisputesScreen> {
  final _api = ApiService();
  final Set<String> _busy = {};

  Future<void> _resolve(Map d, String verdict, Future<void> Function() reload) async {
    final t = AdminStrings.of(context);
    final booking = (d['bookings'] as Map?) ?? const {};
    final refund = verdict == 'refund_client';
    final party = (booking[refund ? 'client' : 'provider'] as Map?)?['full_name'];
    // Only old wallet bookings hold money; direct bookings just get closed.
    final held = StoreRules.heldInApp(Map<String, dynamic>.from(booking));
    final ok = await adminConfirm(
      context,
      title: held
          ? (refund ? t('refundClient') : t('payProvider'))
          : (refund ? t('cancelForClient') : t('completeForProvider')),
      message: held
          ? t('resolveConfirm', {
              'amount': adminMoney(booking['total_price']),
              'name': '${party ?? t('unknown')}',
            })
          : t('resolveConfirmDirect', {'name': '${party ?? t('unknown')}'}),
      confirmLabel: t('resolve'),
      destructive: refund,
    );
    if (!ok || !mounted) return;
    final id = '${d['booking_id']}';
    setState(() => _busy.add(id));
    final done = await adminRun(
      context,
      () => _api.adminResolveDispute(id, verdict),
      success: t('disputeResolved'),
    );
    if (mounted) setState(() => _busy.remove(id));
    if (done) await reload();
  }

  /// Admin enters what the customer gets back; the rest goes ahead.
  Future<void> _partial(Map d, Future<void> Function() reload) async {
    final t = AdminStrings.of(context);
    final total = num.tryParse('${d['charged_amount'] ?? (d['bookings'] as Map?)?['total_price'] ?? 0}') ?? 0;
    final ctrl = TextEditingController();
    final amount = await showDialog<num>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('partialRefund')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: t('refundAmount', {'total': adminMoney(total)})),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel)),
          TextButton(
            onPressed: () {
              final v = num.tryParse(ctrl.text.replaceAll(',', '.').trim());
              if (v != null && v > 0 && v < total) Navigator.pop(ctx, v);
            },
            child: Text(t('resolve')),
          ),
        ],
      ),
    );
    if (amount == null || !mounted) return;
    final ok = await adminConfirm(
      context,
      title: t('partialRefund'),
      message: t('partialConfirm', {'refund': adminMoney(amount), 'capture': adminMoney(total - amount)}),
      confirmLabel: t('resolve'),
    );
    if (!ok || !mounted) return;
    final id = '${d['booking_id']}';
    setState(() => _busy.add(id));
    final done = await adminRun(
      context,
      () => _api.adminResolveDispute(id, 'partial_refund', refundAmount: amount),
      success: t('disputeResolved'),
    );
    if (mounted) setState(() => _busy.remove(id));
    if (done) await reload();
  }

  Widget _sideBox(String title, String? body, dynamic photos, {Color? tint}) {
    final urls = photos is List ? photos.whereType<String>().toList() : const <String>[];
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: (tint ?? AdminPalette.primary).withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: adminText(11, weight: FontWeight.w700, color: AdminPalette.textFaint)),
        const SizedBox(height: 3),
        Text(body ?? '—', style: adminText(13, color: AdminPalette.textDark, height: 1.4)),
        if (urls.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final u in urls)
              GestureDetector(
                onTap: () => showDialog(
                  context: context,
                  builder: (_) => Dialog(child: InteractiveViewer(child: Image.network(u))),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(u, width: 56, height: 56, fit: BoxFit.cover),
                ),
              ),
          ]),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AdminStrings.of(context);
    return AdminScaffold(
      title: t('disputes'),
      body: AdminLoader<List<dynamic>>(
        load: _api.adminDisputes,
        builder: (context, all, reload) {
          final items = all.whereType<Map>().toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              if (items.isEmpty)
                AdminEmptyState(icon: Icons.gavel_rounded, message: t('noDisputes')),
              for (final d in items) _disputeCard(context, d, reload),
            ],
          );
        },
      ),
    );
  }

  Widget _disputeCard(BuildContext context, Map d, Future<void> Function() reload) {
    final t = AdminStrings.of(context);
    final b = (d['bookings'] as Map?) ?? const {};
    final busy = _busy.contains('${d['booking_id']}');
    final held = StoreRules.heldInApp(
        Map<String, dynamic>.from((d['bookings'] as Map?) ?? const {}));
    Widget party(String role, Map? p) => Expanded(
      child: Row(
        children: [
          AdminAvatar(url: p?['profile_picture_url'], name: p?['full_name'], radius: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(role, style: adminText(10, color: AdminPalette.textFaint)),
                Text(
                  '${p?['full_name'] ?? t('unknown')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: adminText(12, weight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AdminCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${b['services']?['title'] ?? '—'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: adminText(15, weight: FontWeight.w600),
                  ),
                ),
                Text(
                  adminMoney(d['charged_amount'] ?? b['total_price']),
                  style: adminText(15, weight: FontWeight.w700, color: AdminPalette.primary),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${adminRef(d['booking_id'])} · ${adminDate(context, d['created_at'])}',
              style: adminText(11, color: AdminPalette.textFaint),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                party(t('client'), b['client'] as Map?),
                party(t('provider'), b['provider'] as Map?),
              ],
            ),
            const SizedBox(height: 12),
            Row(children: [
              Icon(Icons.schedule_rounded, size: 15,
                  color: d['overdue'] == true ? AdminPalette.danger : AdminPalette.textFaint),
              const SizedBox(width: 4),
              Text(
                t('daysOpen', {'n': '${d['working_days_open'] ?? 0}', 'target': '${d['decision_target_days'] ?? 5}'}),
                style: adminText(12, weight: FontWeight.w600,
                    color: d['overdue'] == true ? AdminPalette.danger : AdminPalette.textDark),
              ),
              if (d['overdue'] == true) ...[
                const SizedBox(width: 6),
                Text('· ${t('overdueDispute')}', style: adminText(12, color: AdminPalette.danger)),
              ],
            ]),
            _sideBox(
              '${t('customerSide')}${d['reason_code'] != null ? ' · ${t('reason_${d['reason_code']}')}' : ''}',
              (d['description'] ?? d['reason']) == null ? t('noReasonGiven') : '${d['description'] ?? d['reason']}',
              d['photos'],
              tint: AdminPalette.danger,
            ),
            _sideBox(t('providerSide'), d['provider_response'] == null ? t('noProviderReply') : '${d['provider_response']}',
                d['provider_photos']),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: AdminButton(
                    label: held ? t('refundClient') : t('cancelForClient'),
                    outlined: true,
                    destructive: true,
                    busy: busy,
                    onPressed: () => _resolve(d, 'refund_client', reload),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AdminButton(
                    label: held ? t('payProvider') : t('completeForProvider'),
                    busy: busy,
                    onPressed: () => _resolve(d, 'pay_provider', reload),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: AdminButton(
                label: t('partialRefund'),
                outlined: true,
                busy: busy,
                onPressed: () => _partial(d, reload),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
