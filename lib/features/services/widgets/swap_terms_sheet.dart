import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/tbilisi_time.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';

const _kGold = Color(0xFFE8A020);
const _kBlue = Color(0xFF3B82F6);

/// One half of a swap seen from the viewer: who gives, when, where, how long.
class SwapHalf {
  DateTime? time;
  int? minutes;
  String? placeType; // provider | client | online | meet (stored value)
  String place;
  SwapHalf({this.time, this.minutes, this.placeType, this.place = ''});

  SwapHalf copy() => SwapHalf(time: time, minutes: minutes, placeType: placeType, place: place);

  static SwapHalf fromSwap(Map swap, String side) => SwapHalf(
        time: swap['${side}_time'] != null ? toTbilisi(parseApiDate(swap['${side}_time'])) : null,
        minutes: (swap['${side}_minutes'] as num?)?.toInt(),
        placeType: swap['${side}_place_type'] as String?,
        place: '${swap['${side}_place'] ?? ''}',
      );
}

/// Side names in the API for "my half" and "their half".
({String mine, String theirs}) swapSides(Map swap) =>
    swap['my_role'] == 'proposer' ? (mine: 'proposer', theirs: 'target') : (mine: 'target', theirs: 'proposer');

/// Opens the counter-offer editor. Returns true when a counter was sent.
/// [askInstead] opens on "what you get", to ask for another of their services.
Future<bool> showSwapTermsSheet(BuildContext context, Map<String, dynamic> swap, {bool askInstead = false}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SwapTermsSheet(swap: swap, askInstead: askInstead),
  );
  return sent == true;
}

class _SwapTermsSheet extends StatefulWidget {
  final Map<String, dynamic> swap;
  final bool askInstead;
  const _SwapTermsSheet({required this.swap, required this.askInstead});

  @override
  State<_SwapTermsSheet> createState() => _SwapTermsSheetState();
}

class _SwapTermsSheetState extends State<_SwapTermsSheet> {
  final _api = ApiService();
  final _note = TextEditingController();
  late final ({String mine, String theirs}) _sides;
  late String? _myService;
  late String? _theirService;
  late SwapHalf _myHalf;
  late SwapHalf _theirHalf;
  late final SwapHalf _myHalf0;
  late final SwapHalf _theirHalf0;
  late final TextEditingController _myPlace;
  late final TextEditingController _theirPlace;
  bool _sending = false;

  Map get _swap => widget.swap;
  Map get _meCard => (_swap['${_sides.mine}_card'] as Map?) ?? {};
  Map get _themCard => (_swap['${_sides.theirs}_card'] as Map?) ?? {};
  String get _theirName => '${_themCard['full_name'] ?? ''}'.split(' ').first;

  @override
  void initState() {
    super.initState();
    _sides = swapSides(_swap);
    _myService = _swap['${_sides.mine}_service_id']?.toString();
    _theirService = _swap['${_sides.theirs}_service_id']?.toString();
    _myHalf0 = SwapHalf.fromSwap(_swap, _sides.mine);
    _theirHalf0 = SwapHalf.fromSwap(_swap, _sides.theirs);
    _myHalf = _myHalf0.copy();
    _theirHalf = _theirHalf0.copy();
    _myPlace = TextEditingController(text: _myHalf.place);
    _theirPlace = TextEditingController(text: _theirHalf.place);
  }

  @override
  void dispose() {
    _note.dispose();
    _myPlace.dispose();
    _theirPlace.dispose();
    super.dispose();
  }

  /// Only what changed: unchanged old times would be refused as "in the past".
  Map<String, dynamic> _terms() {
    final t = <String, dynamic>{};
    void half(String side, SwapHalf now, SwapHalf was, String placeText) {
      if (now.time != null && now.time != was.time) t['${side}_time'] = fromTbilisi(now.time!).toIso8601String();
      if (now.minutes != null && now.minutes != was.minutes) t['${side}_minutes'] = now.minutes;
      if (now.placeType != null && now.placeType != was.placeType) t['${side}_place_type'] = now.placeType;
      if (placeText.trim() != was.place.trim()) t['${side}_place'] = placeText.trim();
    }

    half(_sides.mine, _myHalf, _myHalf0, _myPlace.text);
    half(_sides.theirs, _theirHalf, _theirHalf0, _theirPlace.text);
    if (_myService != null && _myService != _swap['${_sides.mine}_service_id']?.toString()) {
      t['${_sides.mine}_service_id'] = _myService;
    }
    if (_theirService != null && _theirService != _swap['${_sides.theirs}_service_id']?.toString()) {
      t['${_sides.theirs}_service_id'] = _theirService;
    }
    return t;
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final terms = _terms();
    if (terms.isEmpty && _note.text.trim().isEmpty) {
      AppToast.info(context, l10n.swapCounterNothing);
      return;
    }
    setState(() => _sending = true);
    try {
      final asked = widget.askInstead && terms.containsKey('${_sides.theirs}_service_id');
      await _api.counterSwap('${_swap['id']}', terms, note: _note.text.trim(), askedInstead: asked);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  Future<void> _pickTime(SwapHalf h) async {
    final now = tbilisiNow();
    final start = h.time != null && h.time!.isAfter(now) ? h.time! : now.add(const Duration(days: 1));
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime(start.year, start.month, start.day),
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 120)),
    );
    if (d == null || !mounted) return;
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(h.time ?? DateTime(d.year, d.month, d.day, 11)));
    if (tm == null) return;
    setState(() => h.time = DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final mySvcs = ((_meCard['services'] as List?) ?? []).cast<Map>();
    final theirSvcs = ((_themCard['services'] as List?) ?? []).cast<Map>();

    final sections = <Widget>[
      _sectionTitle(Icons.north_east_rounded, l10n.swapYouGive, _kGold),
      _servicePicker(mySvcs, _myService, (id) => setState(() => _myService = id)),
      const SizedBox(height: 12),
      _halfEditor(_myHalf, _myPlace, giverIsMe: true),
      const SizedBox(height: 22),
      _sectionTitle(Icons.south_west_rounded, l10n.swapYouGet(_theirName), _kBlue),
      if (widget.askInstead)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(l10n.swapAskInsteadHint(_theirName), style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
        ),
      _servicePicker(theirSvcs, _theirService, (id) => setState(() => _theirService = id)),
      const SizedBox(height: 12),
      _halfEditor(_theirHalf, _theirPlace, giverIsMe: false),
    ];

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (ctx, scroll) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFF8F9FD),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [_kGold, Color(0xFFD97706)]),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(widget.askInstead ? Icons.lightbulb_outline_rounded : Icons.sync_alt_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(widget.askInstead ? l10n.swapAskInstead : l10n.swapCounterTitle,
                            style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700)),
                        Text(l10n.swapCounterSub(_theirName), style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                      ],
                    ),
                  ),
                  IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                children: [
                  // Asking for something else: show their services first.
                  ...(widget.askInstead ? [...sections.sublist(5), const SizedBox(height: 22), ...sections.sublist(0, 4)] : sections),
                  const SizedBox(height: 22),
                  _sectionTitle(Icons.chat_bubble_outline_rounded, l10n.swapCounterNote, Colors.grey[700]!),
                  TextField(
                    controller: _note,
                    maxLines: 3,
                    maxLength: 500,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _input(l10n.swapCounterNoteHint(_theirName)),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 12 + MediaQuery.of(context).viewInsets.bottom),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, size: 18),
                    label: Text(widget.askInstead ? l10n.swapAskInsteadSend : l10n.swapCounterSend,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _input(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(fontSize: 13, color: Colors.grey[500]),
        filled: true,
        fillColor: Colors.white,
        counterText: '',
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
      );

  Widget _sectionTitle(IconData icon, String text, Color color) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700))),
          ],
        ),
      );

  Widget _servicePicker(List<Map> services, String? selected, ValueChanged<String> onPick) {
    final l10n = AppLocalizations.of(context);
    if (services.isEmpty) {
      return Text(l10n.swapNoServices, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey));
    }
    return SizedBox(
      height: 132,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: services.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final s = services[i];
          final id = '${s['id']}';
          final on = id == selected;
          final imgs = (s['image_urls'] as List?) ?? const [];
          final img = imgs.isNotEmpty ? '${imgs.first}' : null;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              onPick(id);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: 128,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: on ? AppColors.primary : Colors.grey.shade200, width: on ? 2 : 1),
                boxShadow: on ? [BoxShadow(color: AppColors.primary.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4))] : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                    child: Stack(
                      children: [
                        SizedBox(
                          height: 72,
                          width: double.infinity,
                          child: img != null
                              ? CachedNetworkImage(imageUrl: img, fit: BoxFit.cover, errorWidget: (_, _, _) => _ph())
                              : _ph(),
                        ),
                        if (on)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                              child: Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 22),
                            ),
                          ),
                        if (s['is_skill_swap_available'] == true)
                          Positioned(
                            left: 6,
                            top: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(color: _kGold, borderRadius: BorderRadius.circular(8)),
                              child: const Icon(Icons.swap_horiz_rounded, size: 12, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
                    child: Text('${s['title'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w600, height: 1.25)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ph() => Container(
        color: const Color(0xFFFFF4E0),
        child: const Center(child: Icon(Icons.handyman_rounded, color: _kGold)),
      );

  Widget _halfEditor(SwapHalf h, TextEditingController place, {required bool giverIsMe}) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    // 'provider' = at the giver's place, 'client' = at the receiver's place.
    final places = <(String, String, IconData)>[
      (giverIsMe ? 'provider' : 'client', l10n.swapPlaceMine, Icons.home_rounded),
      (giverIsMe ? 'client' : 'provider', l10n.swapPlaceTheirs(_theirName), Icons.house_siding_rounded),
      ('online', l10n.swapPlaceOnline, Icons.videocam_rounded),
      ('meet', l10n.swapPlaceMeet, Icons.place_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => _pickTime(h),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(color: const Color(0xFFF5F6FA), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.event_rounded, size: 18, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      h.time == null ? l10n.swapPickTime : DateFormat('EEE d MMM · HH:mm', locale).format(h.time!),
                      style: GoogleFonts.poppins(fontSize: 13.5, fontWeight: FontWeight.w600, color: h.time == null ? Colors.grey[600] : Colors.black87),
                    ),
                  ),
                  Text(l10n.swapChange, style: GoogleFonts.poppins(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.swapLength, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in const [30, 60, 90, 120, 180])
                ChoiceChip(
                  label: Text(swapMinutesLabel(l10n, m), style: GoogleFonts.poppins(fontSize: 12)),
                  selected: h.minutes == m,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  side: BorderSide(color: h.minutes == m ? AppColors.primary : Colors.grey.shade300),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => h.minutes = m),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(l10n.swapWhere, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final p in places)
                ChoiceChip(
                  avatar: Icon(p.$3, size: 16, color: h.placeType == p.$1 ? AppColors.primary : Colors.grey[600]),
                  label: Text(p.$2, style: GoogleFonts.poppins(fontSize: 12)),
                  selected: h.placeType == p.$1,
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  side: BorderSide(color: h.placeType == p.$1 ? AppColors.primary : Colors.grey.shade300),
                  showCheckmark: false,
                  onSelected: (_) => setState(() => h.placeType = p.$1),
                ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: place,
            maxLength: 200,
            decoration: _input(h.placeType == 'online' ? l10n.swapPlaceOnlineHint : l10n.swapPlaceHint),
          ),
        ],
      ),
    );
  }
}

String swapMinutesLabel(AppLocalizations l10n, int m) {
  if (m < 60) return l10n.swapMinutes(m);
  final h = m ~/ 60;
  final r = m % 60;
  return r == 0 ? l10n.swapHours(h) : l10n.swapHoursMinutes(h, r);
}
