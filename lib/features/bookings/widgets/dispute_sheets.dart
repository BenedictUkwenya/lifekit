// Brief task 4: the customer's "Report a problem" sheet, the provider's reply
// sheet, and a card that shows an open or decided dispute on the booking.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/chunky.dart';
import '../../../l10n/app_localizations.dart';

const _maxPhotos = 6;

/// Either side reports a problem. The customer picks what went wrong; the
/// provider ([asProvider]) reports that the customer didn't come.
/// Returns true when the report was opened.
Future<bool> showReportProblemSheet(BuildContext context, String bookingId, {bool asProvider = false}) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _DisputeForm(bookingId: bookingId, isReply: false, asProvider: asProvider),
  );
  return ok == true;
}

/// Provider adds their side. Returns true when the reply was saved.
Future<bool> showDisputeReplySheet(BuildContext context, String bookingId) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _DisputeForm(bookingId: bookingId, isReply: true),
  );
  return ok == true;
}

class _DisputeForm extends StatefulWidget {
  final String bookingId;
  final bool isReply;
  final bool asProvider;
  const _DisputeForm({required this.bookingId, required this.isReply, this.asProvider = false});

  @override
  State<_DisputeForm> createState() => _DisputeFormState();
}

class _DisputeFormState extends State<_DisputeForm> {
  final _api = ApiService();
  final _text = TextEditingController();
  final List<File> _photos = [];
  late String? _reason = widget.asProvider ? 'client_no_show' : null;
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= _maxPhotos) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80, maxWidth: 1600);
    if (x != null && mounted) setState(() => _photos.add(File(x.path)));
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!widget.isReply && _reason == null) {
      AppToast.error(context, l10n.disputeChooseReason);
      return;
    }
    final text = _text.text.trim();
    if (text.length < 10) {
      AppToast.error(context, l10n.disputeTooShort);
      return;
    }
    setState(() => _sending = true);
    try {
      final urls = <String>[];
      for (final f in _photos) {
        urls.add(await _api.uploadDisputePhoto(f));
      }
      if (widget.isReply) {
        await _api.respondToDispute(widget.bookingId, text, photos: urls);
      } else {
        await _api.openBookingDispute(widget.bookingId, reasonCode: _reason!, description: text, photos: urls);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reasons = widget.asProvider
        ? {'client_no_show': (l10n.disputeReasonNoShow, Icons.person_off_rounded)}
        : {
            'not_provided': (l10n.disputeReasonNotProvided, Icons.event_busy_rounded),
            'not_as_described': (l10n.disputeReasonNotAsDescribed, Icons.rule_rounded),
            'other': (l10n.disputeReasonOther, Icons.more_horiz_rounded),
          };
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 14),
            Text(widget.isReply ? l10n.disputeAddYourSide : (widget.asProvider ? l10n.trackReportNoShow : l10n.trackReportIssue),
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 19)),
            if (widget.asProvider && !widget.isReply) ...[
              const SizedBox(height: 6),
              Text(l10n.disputeNoShowIntro,
                  style: GoogleFonts.poppins(fontSize: 13, color: Colors.black54, height: 1.4)),
            ],
            if (!widget.isReply) ...[
              const SizedBox(height: 14),
              Text(l10n.disputeWhatWrong,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 14, color: Colors.black87)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final e in reasons.entries)
                    ChoiceChip(
                      avatar: Icon(e.value.$2, size: 18, color: _reason == e.key ? Colors.white : AppColors.primary),
                      label: Text(e.value.$1),
                      selected: _reason == e.key,
                      onSelected: _sending ? null : (_) => setState(() => _reason = e.key),
                      selectedColor: AppColors.primary,
                      labelStyle: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _reason == e.key ? Colors.white : Colors.black87,
                      ),
                      showCheckmark: false,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            TextField(
              controller: _text,
              maxLines: 4,
              maxLength: 2000,
              enabled: !_sending,
              decoration: InputDecoration(
                hintText: widget.isReply
                    ? l10n.disputeReplyHint
                    : (widget.asProvider ? l10n.disputeNoShowHint : l10n.disputeDescribeHint),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            SizedBox(
              height: 76,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (var i = 0; i < _photos.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_photos[i], width: 72, height: 72, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: GestureDetector(
                            onTap: _sending ? null : () => setState(() => _photos.removeAt(i)),
                            child: const CircleAvatar(
                              radius: 11,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.close, size: 14, color: Colors.white),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  if (_photos.length < _maxPhotos)
                    InkWell(
                      onTap: _sending ? null : _pickPhoto,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                          color: AppColors.primary.withValues(alpha: 0.05),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(Icons.add_a_photo_outlined, color: AppColors.primary, size: 22),
                          const SizedBox(height: 2),
                          Text(l10n.disputeAddPhotos,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(fontSize: 9.5, color: AppColors.primary)),
                        ]),
                      ),
                    ),
                ],
              ),
            ),
            if (!widget.isReply) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF7E6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.shield_outlined, size: 18, color: Color(0xFFB7791F)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(l10n.disputeHoldNote,
                        style: GoogleFonts.poppins(fontSize: 12, color: const Color(0xFF7A5414))),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _sending ? null : _submit,
                style: chunky(ElevatedButton.styleFrom(
                  backgroundColor: widget.isReply ? AppColors.primary : Colors.red.shade600,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                )),
                child: _sending
                    ? const SizedBox(
                        width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : Text(widget.isReply ? l10n.disputeSendReply : l10n.txSubmitDispute,
                        style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows the dispute on a booking: both sides' words and photos, and for the
/// provider an "Add your side" button while they haven't replied.
class DisputeStatusCard extends StatefulWidget {
  final String bookingId;
  final bool isClient;
  const DisputeStatusCard({super.key, required this.bookingId, required this.isClient});

  @override
  State<DisputeStatusCard> createState() => _DisputeStatusCardState();
}

class _DisputeStatusCardState extends State<DisputeStatusCard> {
  final _api = ApiService();
  Map<String, dynamic>? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await _api.getBookingDispute(widget.bookingId);
      if (mounted) setState(() => _data = d);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dispute = _data?['dispute'];
    if (dispute is! Map) return const SizedBox.shrink();
    final open = dispute['status'] != 'resolved';
    final lang = Localizations.localeOf(context).languageCode;
    final reported = DateFormat('d MMM', lang).format(parseApiDate(dispute['created_at']).toLocal());
    final reasonLabel = {
      'not_provided': l10n.disputeReasonNotProvided,
      'not_as_described': l10n.disputeReasonNotAsDescribed,
      'other': l10n.disputeReasonOther,
      'client_no_show': l10n.disputeReasonNoShow,
    }[dispute['reason_code']];
    // Who opened it decides whose account comes first and who replies.
    final openedBy = dispute['opened_by'] ?? 'client';
    final openedByMe = (openedBy == 'client') == widget.isClient;
    final reportTitle = openedByMe
        ? l10n.disputeYourReport
        : (openedBy == 'provider' ? l10n.disputeProviderReport : l10n.disputeCustomerReport);
    final replyTitle = openedByMe
        ? (widget.isClient ? l10n.disputeProviderSide : l10n.disputeCustomerSide)
        : l10n.disputeYourSide;
    final color = open ? const Color(0xFFE08A00) : const Color(0xFF16A34A);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.35)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(open ? Icons.gavel_rounded : Icons.verified_rounded, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(open ? l10n.disputeUnderReview : l10n.disputeDecided,
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
          ),
          const SizedBox(width: 8),
          Text(l10n.disputeReportedOn(reported), style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.black45)),
        ]),
        if (open) ...[
          const SizedBox(height: 6),
          Text(l10n.disputeHoldNote, style: GoogleFonts.poppins(fontSize: 12, color: Colors.black54)),
        ],
        const SizedBox(height: 12),
        _side(
          reportTitle,
          [if (reasonLabel != null) reasonLabel, '${dispute['description'] ?? dispute['reason'] ?? ''}'].join(' · '),
          dispute['photos'],
        ),
        const SizedBox(height: 10),
        if (dispute['provider_response'] != null)
          _side(replyTitle, '${dispute['provider_response']}',
              dispute['provider_photos'])
        else if (_data?['can_respond'] == true)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () async {
                final ok = await showDisputeReplySheet(context, widget.bookingId);
                if (ok && context.mounted) {
                  AppToast.success(context, l10n.disputeReplySent);
                  _load();
                }
              },
              style: chunky(ElevatedButton.styleFrom(backgroundColor: AppColors.primary)),
              icon: const Icon(Icons.reply_rounded, color: Colors.white, size: 18),
              label: Text(l10n.disputeAddYourSide,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w600, color: Colors.white)),
            ),
          )
        else if (open)
          Text(l10n.disputeNoReplyYet, style: GoogleFonts.poppins(fontSize: 12.5, color: Colors.black45)),
      ]),
    );
  }

  Widget _side(String title, String body, dynamic photos) {
    final urls = photos is List ? photos.whereType<String>().toList() : const <String>[];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: const Color(0xFFF7F5F6), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.black54)),
        const SizedBox(height: 4),
        Text(body, style: GoogleFonts.poppins(fontSize: 13.5, color: Colors.black87)),
        if (urls.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 60,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: urls.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (ctx, i) => GestureDetector(
                onTap: () => showDialog(
                  context: ctx,
                  builder: (_) => Dialog(
                    backgroundColor: Colors.transparent,
                    child: InteractiveViewer(child: Image.network(urls[i])),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(urls[i], width: 60, height: 60, fit: BoxFit.cover),
                ),
              ),
            ),
          ),
        ],
      ]),
    );
  }
}
