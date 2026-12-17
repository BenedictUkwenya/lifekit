import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../services/screens/service_booking_detail_screen.dart';

/// "Ask a question" before booking: a light chat between a customer and a
/// provider. The server hides phone numbers, emails and links, so the deal
/// (and its protection) stays on LifeKit until a booking is confirmed.
class EnquiryChatScreen extends StatefulWidget {
  /// A thread as returned by ApiService.startEnquiry / getEnquiries.
  final Map<String, dynamic> enquiry;
  const EnquiryChatScreen({super.key, required this.enquiry});

  /// Opens the thread for [serviceId] and pushes the chat.
  static Future<void> open(BuildContext context, String serviceId) async {
    try {
      final enquiry = await ApiService().startEnquiry(serviceId);
      if (!context.mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => EnquiryChatScreen(enquiry: enquiry)),
      );
    } catch (e) {
      if (context.mounted) AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  State<EnquiryChatScreen> createState() => _EnquiryChatScreenState();
}

class _EnquiryChatScreenState extends State<EnquiryChatScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<dynamic> _messages = [];
  bool _loading = true;
  bool _sending = false;
  Timer? _poll;
  String? _myId;

  String get _id => widget.enquiry['id'].toString();
  Map get _other => (widget.enquiry['other_user'] as Map?) ?? const {};
  Map? get _service => widget.enquiry['service'] as Map?;
  bool get _iAmClient => widget.enquiry['role'] == 'client';

  @override
  void initState() {
    super.initState();
    _api.currentAccessToken().then((t) {
      final id = ApiService.userIdFromToken(t);
      if (mounted && id != null) setState(() => _myId = id);
    });
    _load();
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _poll?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    try {
      final list = await _api.getEnquiryMessages(_id);
      if (!mounted) return;
      final grew = list.length != _messages.length;
      setState(() {
        _messages = list;
        _loading = false;
      });
      if (grew) _toBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      if (!quiet) AppToast.error(context, appErrorMessage(context, e));
    }
  }

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final r = await _api.sendEnquiryMessage(_id, text);
      if (!mounted) return;
      _input.clear();
      final message = r['message'];
      setState(() {
        if (message != null) _messages = [..._messages, message];
        _sending = false;
      });
      _toBottom();
      if (r['masked'] == true) {
        AppToast.info(context, AppLocalizations.of(context).enqContactHidden);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  void _openListing() {
    final service = _service;
    if (service == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ServiceBookingDetailScreen(
          providerId: (widget.enquiry['provider_id'] ?? _other['id']).toString(),
          serviceId: service['id'].toString(),
          serviceTitle: (service['title'] ?? '').toString(),
          providerName: (_other['full_name'] ?? '').toString(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = (_other['full_name'] ?? '').toString();
    final pic = (_other['profile_picture_url'] ?? '').toString();
    final serviceTitle = (_service?['title'] ?? '').toString();

    return Scaffold(
      backgroundColor: const Color(0xFFF7F5F6),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.textDark,
        titleSpacing: 0,
        title: Row(children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withValues(alpha: 0.1),
            backgroundImage: pic.isNotEmpty ? CachedNetworkImageProvider(pic) : null,
            child: pic.isEmpty
                ? Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700, color: AppColors.primary))
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600)),
              Text(serviceTitle.isNotEmpty ? l10n.enqAbout(serviceTitle) : l10n.enqLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(fontSize: 11.5, color: AppColors.textGrey)),
            ]),
          ),
        ]),
        actions: [
          if (_iAmClient && _service != null)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton(
                onPressed: _openListing,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  visualDensity: VisualDensity.compact,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(l10n.enqBook, style: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 13)),
              ),
            ),
        ],
      ),
      body: Column(children: [
        _banner(l10n),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
              : _messages.isEmpty
                  ? _empty(l10n)
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) => _bubble(_messages[i]),
                    ),
        ),
        _composer(l10n),
      ]),
    );
  }

  Widget _banner(AppLocalizations l10n) => Container(
        margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.12)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.shield_outlined, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(l10n.enqBanner,
                style: GoogleFonts.poppins(fontSize: 12, height: 1.4, color: AppColors.textDark)),
          ),
        ]),
      );

  Widget _empty(AppLocalizations l10n) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary, size: 28),
            ),
            const SizedBox(height: 14),
            Text(l10n.enqEmpty,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 13.5, color: AppColors.textGrey, height: 1.4)),
          ]),
        ),
      );

  Widget _bubble(dynamic m) {
    final mine = _myId != null && m['sender_id'] == _myId;
    final time = DateFormat('HH:mm').format(parseApiDate(m['created_at']).toLocal());
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
          boxShadow: [
            if (!mine)
              BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text((m['content'] ?? '').toString(),
                style: GoogleFonts.poppins(
                    fontSize: 14, height: 1.35, color: mine ? Colors.white : AppColors.textDark)),
            const SizedBox(height: 3),
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (m['masked'] == true) ...[
                Icon(Icons.lock_outline_rounded,
                    size: 11, color: mine ? Colors.white70 : AppColors.textGrey),
                const SizedBox(width: 3),
              ],
              Text(time,
                  style: GoogleFonts.poppins(fontSize: 10, color: mine ? Colors.white70 : AppColors.textGrey)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _composer(AppLocalizations l10n) => SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -2))],
          ),
          child: Row(children: [
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 4,
                maxLength: 2000,
                textCapitalization: TextCapitalization.sentences,
                style: GoogleFonts.poppins(fontSize: 14),
                decoration: InputDecoration(
                  hintText: l10n.enqTypeHint,
                  counterText: '',
                  filled: true,
                  fillColor: const Color(0xFFF3F1F2),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
                ),
                onSubmitted: (_) => _send(),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              onPressed: _sending ? null : _send,
              style: IconButton.styleFrom(backgroundColor: AppColors.primary),
              icon: _sending
                  ? const SizedBox(
                      width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
            ),
          ]),
        ),
      );
}
