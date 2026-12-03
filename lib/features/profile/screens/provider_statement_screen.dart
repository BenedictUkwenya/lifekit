// Brief task 11: the provider's monthly statement — completed bookings,
// amounts paid out and any commission deducted (required by the agreement).
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/store_rules.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../widgets/compliance_widgets.dart';
import 'package:lifekit_frontend/core/services/app_cache.dart';

class ProviderStatementScreen extends StatefulWidget {
  const ProviderStatementScreen({super.key});

  @override
  State<ProviderStatementScreen> createState() => _ProviderStatementScreenState();
}

class _ProviderStatementScreenState extends State<ProviderStatementScreen> {
  final _api = ApiService();
  // Tbilisi is UTC+4 all year.
  late DateTime _month = DateTime.now().toUtc().add(const Duration(hours: 4));
  Map<String, dynamic>? _data;
  bool _loading = true;

  String get _key => '${_month.year.toString().padLeft(4, '0')}-${_month.month.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final d = await _api.getProviderStatement(_key);
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _shift(int months) {
    final next = DateTime(_month.year, _month.month + months);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return;
    setState(() => _month = next);
    _load();
  }

  String _gel(dynamic v) => '${(num.tryParse('$v') ?? 0).toStringAsFixed(2)} ₾';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loc = MaterialLocalizations.of(context);
    final totals = (_data?['totals'] as Map?) ?? const {};
    final bookings = ((_data?['bookings'] as List?) ?? const []).cast<Map>();
    final payouts = ((_data?['payouts'] as List?) ?? const []).cast<Map>();
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;

    return Scaffold(
      backgroundColor: kPageBg,
      appBar: AppBar(
        title: Text(l10n.pcStatementTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: () {
        AppCache.instance.clear(); // a pull means fresh data
        return _load();
      },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            Row(children: [
              IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: Text(loc.formatMonthYear(_month),
                    textAlign: TextAlign.center, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w600)),
              ),
              IconButton(onPressed: isCurrent ? null : () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
            ]),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else ...[
              SectionCard(
                child: Column(children: [
                  _row(l10n.pcStatementBookings, '${totals['completed_bookings'] ?? 0}', bold: true),
                  _row(l10n.pcStatementEarned, _gel(totals['earned']), bold: true),
                  const Divider(height: 22),
                  _row(l10n.pcStatementPaidDirect, _gel(totals['paid_directly'])),
                  // In-app rows only matter once LifeKit holds money (or for
                  // old months that had some); otherwise they're always 0.
                  if (StoreRules.inAppPayments || _hasInApp(totals)) ...[
                    _row(l10n.pcStatementInApp, _gel(totals['paid_in_app'])),
                    _row(l10n.pcStatementCommission, '− ${_gel(totals['commission'])}'),
                    _row(l10n.pcStatementPaidOut, _gel(totals['paid_out']), color: kOk),
                  ],
                  if ((num.tryParse('${totals['waiting']}') ?? 0) > 0)
                    _row(l10n.pcStatementWaiting, _gel(totals['waiting']), color: kWait),
                ]),
              ).animate().fadeIn(),
              const SizedBox(height: 18),
              if (payouts.isNotEmpty) ...[
                _title(l10n.pcStatementPayouts),
                SectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(children: [
                    for (final p in payouts)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          p['status'] == 'sent' ? Icons.check_circle_rounded : Icons.schedule_rounded,
                          color: p['status'] == 'sent' ? kOk : kWait,
                        ),
                        title: Text(_gel(p['amount']), style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${formatDay(context, '${p['sent_at'] ?? p['created_at']}')} · ${switch (p['status']) {
                            'sent' => l10n.pcPayoutSent,
                            'held' => l10n.pcPayoutHeld,
                            _ => l10n.pcPayoutReady,
                          }}',
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 18),
              ],
              _title(l10n.pcStatementBookings),
              if (bookings.isEmpty)
                StatusNote(l10n.pcStatementEmpty, color: Colors.black45, icon: Icons.event_busy_outlined)
              else
                SectionCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  child: Column(children: [
                    for (final b in bookings)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('${b['title'] ?? ''}',
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: GoogleFonts.poppins(fontSize: 13.5)),
                        subtitle: Text(
                          '${formatDay(context, '${b['date']}')} · ${b['paid_in_app'] == true ? l10n.pcStatementInApp : l10n.pcStatementPaidDirect}',
                          style: GoogleFonts.poppins(fontSize: 12, color: Colors.black45),
                        ),
                        trailing: Text(_gel(b['service_price']), style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                      ),
                  ]),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 8, left: 2),
        child: Text(t.toUpperCase(),
            style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.6, color: Colors.black45)),
      );

  bool _hasInApp(Map totals) => ['paid_in_app', 'commission', 'paid_out']
      .any((k) => (num.tryParse('${totals[k]}') ?? 0) != 0);

  Widget _row(String label, String value, {bool bold = false, Color? color}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Expanded(child: Text(label, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black54))),
          Text(value,
              style: GoogleFonts.poppins(
                fontSize: bold ? 15.5 : 13.5,
                fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                color: color ?? (bold ? AppColors.primary : Colors.black87),
              )),
        ]),
      );
}
