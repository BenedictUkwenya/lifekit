import 'dart:async';
import 'package:lifekit_frontend/core/widgets/app_lottie.dart';
import 'package:lifekit_frontend/core/widgets/celebrate.dart';
import 'package:lifekit_frontend/core/widgets/chunky.dart';

import 'package:flutter/material.dart';
import '../widgets/booking_fee_note.dart';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/utils/booking_status.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/utils/error_handler.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/api_service.dart';
import '../../../core/services/notification_center.dart';
import '../../reviews/screens/leave_review_screen.dart';
import '../../../core/widgets/motion.dart';
import '../booking_progress.dart';
import '../widgets/booking_payment_card.dart';
import '../widgets/dispute_sheets.dart';
import '../../../core/utils/dates.dart';
import '../../services/screens/swap_detail_screen.dart';

class BookingTrackingScreen extends StatefulWidget {
  final dynamic booking;
  final bool isClient; // True if I am the customer, False if I am the provider

  const BookingTrackingScreen({
    super.key,
    required this.booking,
    required this.isClient,
  });

  @override
  State<BookingTrackingScreen> createState() => _BookingTrackingScreenState();
}

class _BookingTrackingScreenState extends State<BookingTrackingScreen> with WidgetsBindingObserver {
  final ApiService _apiService = ApiService();
  late dynamic _currentBooking;
  bool _isLoading = false;
  bool _hasRated = false;

  // Bumped when this booking changes live, so the payment card reloads.
  int _liveRev = 0;

  @override
  void initState() {
    super.initState();
    _currentBooking = widget.booking;
    _checkReportWindow();
    // The list may be minutes old: the provider could have answered since.
    _reload();
    NotificationCenter.instance.addListener(_onLiveNotification);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NotificationCenter.instance.removeListener(_onLiveNotification);
    super.dispose();
  }

  /// A notification about this booking (accepted, paid, completed…) arrived:
  /// reload it so the screen never shows a stale status.
  Future<void> _onLiveNotification() async {
    final n = NotificationCenter.instance.latest;
    if (n == null || '${n['reference_id']}' != '${(_currentBooking as Map)['id']}') return;
    await _reload();
  }

  Future<void> _reload() async {
    final id = '${(_currentBooking as Map)['id']}';
    try {
      final fresh = await _apiService.getBookingById(id);
      if (!mounted || fresh.isEmpty) return;
      // Merge only the booking's own fields: the detail endpoint joins the
      // provider's profile, which would replace the client's on the
      // provider side and show the wrong name.
      final merged = Map<String, dynamic>.from(_currentBooking as Map);
      fresh.forEach((k, v) {
        if (v is! Map && v is! List) merged[k] = v;
      });
      setState(() {
        _currentBooking = merged;
        // Hide "Rate" once this user has reviewed the booking.
        if (fresh['i_reviewed'] == true) _hasRated = true;
        _liveRev++;
      });
      _checkReportWindow();
    } catch (_) {}
  }

  /// Whether "Report a problem" is open right now. The server decides from
  /// the admin's dispute window setting, so the app never assumes a length.
  bool _reportOpen = false;

  Future<void> _checkReportWindow() async {
    final status = BookingStatus.normalize(_currentBooking['status']);
    final at = _currentBooking['scheduled_time'] != null ? parseApiDate(_currentBooking['scheduled_time']) : null;
    final started = at != null && !DateTime.now().isBefore(at);
    if (!started || (status != BookingStatus.booked && status != BookingStatus.awaitingConfirmation)) {
      if (_reportOpen && mounted) setState(() => _reportOpen = false);
      return;
    }
    try {
      final d = await _apiService.getBookingDispute('${_currentBooking['id']}');
      if (mounted) setState(() => _reportOpen = d['can_open'] == true);
    } catch (_) {}
  }

  /// Money held in LifeKit (old wallet bookings) vs paid to the provider directly.
  bool get _paidInApp =>
      computeBookingProgress(_currentBooking as Map, isClient: widget.isClient).paidInApp;

  /// The Helper cancels a booking they already accepted (any time before it
  /// starts). The client is told and any held money goes back in full.
  Future<void> _cancelAsProvider() async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(l10n.trackProviderCancelTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text(l10n.trackProviderCancelBody, style: GoogleFonts.poppins(height: 1.45)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.trackKeepBooking)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.trackCancelBooking, style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _isLoading = true);
    try {
      await _apiService.updateBookingStatus('${_currentBooking['id']}', BookingStatus.cancelled);
      if (!mounted) return;
      setState(() {
        _currentBooking = {..._currentBooking, 'status': BookingStatus.cancelled};
        _isLoading = false;
        _liveRev++;
      });
      _reload(); // the fee card shows the released money
      AppToast.info(context, l10n.trackProviderCancelled);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  Future<void> _cancelAsClient() async {
    final l10n = AppLocalizations.of(context);
    final id = _currentBooking['id'].toString();
    setState(() => _isLoading = true);
    Map<String, dynamic> preview;
    try {
      preview = await _apiService.getCancellationPreview(id);
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        AppToast.error(context, appErrorMessage(context, e));
      }
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (preview['allowed'] != true) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.cancelNotAllowedTitle),
          content: Text('${preview['reason'] ?? ''}'),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(MaterialLocalizations.of(ctx).okButtonLabel))],
        ),
      );
      return;
    }

    final late = preview['late'] == true;
    final hours = '${preview['free_cancellation_hours'] ?? 24}';
    final amount = '${(num.tryParse('${preview['charged_amount'] ?? 0}') ?? 0).toStringAsFixed(2)} ₾';
    final isRequest = BookingStatus.normalize(_currentBooking['status']) == BookingStatus.requested;
    final body = late
        ? (_currentBooking['payment_method'] == 'direct'
            ? l10n.cancelLateBodyDirect(hours)
            : l10n.cancelLateBody(hours, amount))
        : isRequest
            ? (_paidInApp ? l10n.trackCancelConfirmBody : l10n.trackCancelConfirmBodyDirect)
            : l10n.cancelFreeBody(hours);

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(late ? l10n.cancelLateTitle : (isRequest ? l10n.trackCancelConfirmTitle : l10n.cancelFreeTitle)),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.trackKeepBooking)),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
            child: Text(late ? l10n.cancelLateConfirm : l10n.trackCancelBooking),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _isLoading = true);
    try {
      final r = await _apiService.cancelBookingAsClient(id, acceptLate: late);
      if (!mounted) return;
      setState(() => _currentBooking = {
            ..._currentBooking,
            'status': r['status'] ?? (late ? BookingStatus.lateCancelled : BookingStatus.cancelled),
          });
      _reload();
      AppToast.success(
          context, late && _currentBooking['payment_method'] != 'direct' ? l10n.trackCancelledLate : (_paidInApp ? l10n.trackCancelledRefunded : l10n.trackCancelledDirect));
    } catch (e) {
      if (mounted) AppToast.error(context, appErrorMessage(context, e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openEditSheet() {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    DateTime when = toTbilisi(parseApiDate(_currentBooking['scheduled_time']));
    final addressCtrl = TextEditingController(
      text: _currentBooking['location_details'] == 'Address via Chat'
          ? ''
          : (_currentBooking['location_details'] ?? '').toString(),
    );
    final notesCtrl = TextEditingController(text: (_currentBooking['comments'] ?? '').toString());
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.trackEditBooking,
                  style: GoogleFonts.poppins(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                icon: const Icon(Icons.event_outlined),
                label: Text('${l10n.trackChangeTime}: ${DateFormat('d MMM, HH:mm', lang).format(when)}'),
                onPressed: () async {
                  final day = await showDatePicker(
                    context: sheetContext,
                    initialDate: when.isBefore(tbilisiNow()) ? tbilisiNow() : when,
                    firstDate: tbilisiNow(),
                    lastDate: tbilisiNow().add(const Duration(days: 180)),
                  );
                  if (day == null || !sheetContext.mounted) return;
                  final time = await showTimePicker(
                    context: sheetContext,
                    initialTime: TimeOfDay.fromDateTime(when),
                  );
                  if (time == null) return;
                  setSheet(() => when = DateTime(day.year, day.month, day.day, time.hour, time.minute));
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: addressCtrl,
                decoration: InputDecoration(
                  labelText: l10n.trackLocation,
                  hintText: l10n.bookAddressHint,
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: notesCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.trackNotes,
                  prefixIcon: const Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          setSheet(() => saving = true);
                          try {
                            final updated = await _apiService.editBookingDetails(
                              _currentBooking['id'].toString(),
                              scheduledTime: fromTbilisi(when),
                              locationDetails: addressCtrl.text,
                              comments: notesCtrl.text,
                            );
                            if (!mounted) return;
                            setState(() => _currentBooking = {..._currentBooking, ...updated});
                            if (sheetContext.mounted) Navigator.pop(sheetContext);
                            AppToast.success(context, l10n.trackBookingUpdated);
                          } catch (e) {
                            setSheet(() => saving = false);
                            if (mounted) AppToast.error(context, appErrorMessage(context, e));
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(l10n.trackSaveChanges),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDisputeSheet() async {
    final ok = await showReportProblemSheet(context, _currentBooking['id'].toString(), asProvider: !widget.isClient);
    if (!ok || !mounted) return;
    setState(() => _currentBooking = {..._currentBooking, 'status': BookingStatus.disputed});
    AppToast.success(context, AppLocalizations.of(context).disputeSubmitted);
  }

  /// Provider accepts or declines a request right here (it used to send
  /// them off to the Requests tab).
  Future<void> _respondAsProvider(bool accept) async {
    final l10n = AppLocalizations.of(context);
    if (!accept) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(l10n.trackDeclineTitle, style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          content: Text(l10n.trackDeclineBody, style: GoogleFonts.poppins(height: 1.45)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.bookingsReject, style: TextStyle(color: Colors.red[700], fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() => _isLoading = true);
    final newStatus = accept ? BookingStatus.booked : BookingStatus.cancelled;
    try {
      await _apiService.updateBookingStatus('${_currentBooking['id']}', newStatus);
      if (!mounted) return;
      setState(() {
        _currentBooking = {..._currentBooking, 'status': newStatus};
        _isLoading = false;
        _liveRev++;
      });
      _reload();
      if (accept) {
        Celebrate.show(context, title: l10n.bookingsRequestAccepted, anim: AppAnim.handshake);
      } else {
        AppToast.info(context, l10n.bookingsRequestRejected);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  // CALL THE NEW BACKEND ENDPOINT
  Future<void> _markAsComplete() async {
    setState(() => _isLoading = true);
    try {
      await _apiService.completeBooking(_currentBooking['id']);

      // Refresh logic (In a real app, re-fetch booking details here)
      // For now, let's manually update UI based on logic
      setState(() {
        if (widget.isClient) {
          _currentBooking['client_confirmed'] = true;
        } else {
          _currentBooking['provider_confirmed'] = true;
        }

        // If both are true locally, set status to completed
        if (_currentBooking['client_confirmed'] == true &&
            _currentBooking['provider_confirmed'] == true) {
          _currentBooking['status'] = 'completed';
        }
        _isLoading = false;
      });
      _reload();

      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (_currentBooking['status'] == 'completed') {
        Celebrate.show(context,
            title: l10n.trackHdrCompletedTitle,
            message: _paidInApp ? l10n.trackHdrCompletedSub : l10n.trackHdrCompletedSubDirect,
            anim: AppAnim.stars);
      } else {
        AppToast.success(context, l10n.confirmationSent);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = BookingStatus.normalize(_currentBooking['status']);
    final progress = computeBookingProgress(
      _currentBooking as Map,
      isClient: widget.isClient,
    );
    final otherName = (_currentBooking['profiles']?['full_name'] ??
            (widget.isClient ? l10n.trackFallbackProvider : l10n.trackFallbackClient))
        .toString();
    final iHaveConfirmed = progress.iConfirmed;

    // "Report a problem" (customer) or "didn't show up" (provider): open
    // from the booking time for as long as the server's window allows.
    final scheduled = parseApiDate(_currentBooking['scheduled_time']);
    final now = DateTime.now();
    final bool canReportIssue = _reportOpen &&
        (status == BookingStatus.booked || status == BookingStatus.awaitingConfirmation);
    // Customer may cancel an accepted booking until it starts (free or late).
    final bool canCancelBooked = !progress.isSwap && status == BookingStatus.booked && now.isBefore(scheduled);

    // Provider confirmed but the client hasn't acted — 48h auto-release clock.
    final bool showEscrowWarning = widget.isClient &&
        _currentBooking['provider_confirmed'] == true &&
        _currentBooking['client_confirmed'] != true &&
        (status == BookingStatus.booked ||
            status == BookingStatus.awaitingConfirmation);

    // The server refuses confirmation before the start time (409
    // not_started), so don't offer the button until then.
    final bool notStartedYet = !iHaveConfirmed &&
        progress.phase == BookingPhase.upcoming &&
        now.isBefore(scheduled);
    final bool canConfirm = !iHaveConfirmed &&
        !notStartedYet &&
        (progress.phase == BookingPhase.upcoming ||
            progress.phase == BookingPhase.awaitingConfirmation ||
            progress.phase == BookingPhase.overdue);
    final bool waitingOnOther = iHaveConfirmed &&
        progress.phase != BookingPhase.completed &&
        progress.phase != BookingPhase.disputed &&
        progress.phase != BookingPhase.cancelled;

    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(title: Text(l10n.trackTitle)),
      body: RefreshIndicator(
        onRefresh: _reload,
        color: AppColors.primary,
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _StatusHero(
              progress: progress,
              isClient: widget.isClient,
              otherName: otherName,
            ),
            if (showEscrowWarning) ...[
              const SizedBox(height: 14),
              _Banner(
                color: Colors.orange,
                icon: Icons.access_time_filled_rounded,
                title: l10n.trackEscrowTitle,
                body: progress.paidInApp ? l10n.trackEscrowBody : l10n.trackEscrowBodyDirect,
              ).fadeSlideIn(index: 1),
            ],
            const SizedBox(height: 14),
            _FactsCard(
              otherName: otherName,
              scheduledAt: progress.scheduledAt,
              amount: num.tryParse('${_currentBooking['total_price']}') ?? 0,
              isSwap: progress.isSwap,
            ).fadeSlideIn(index: 2),
            const SizedBox(height: 14),
            _DetailsCard(booking: _currentBooking).fadeSlideIn(index: 2),
            // Direct bookings: how to pay the provider + "paid / received".
            if (!progress.isSwap &&
                !progress.paidInApp &&
                progress.phase != BookingPhase.cancelled) ...[
              const SizedBox(height: 14),
              BookingPaymentCard(
                key: ValueKey('pay-$_liveRev'),
                booking: _currentBooking as Map,
                isClient: widget.isClient,
                otherName: otherName,
              ).fadeSlideIn(index: 2),
            ],
            if (widget.isClient && BookingFeeNote.shows(_currentBooking as Map)) ...[
              const SizedBox(height: 14),
              BookingFeeNote(booking: _currentBooking as Map).fadeSlideIn(index: 2),
            ],
            if (status == BookingStatus.disputed || status == BookingStatus.refunded) ...[
              const SizedBox(height: 14),
              DisputeStatusCard(
                bookingId: _currentBooking['id'].toString(),
                isClient: widget.isClient,
              ).fadeSlideIn(index: 2),
            ],
            if (canCancelBooked) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isLoading ? null : (widget.isClient ? _cancelAsClient : _cancelAsProvider),
                  style: chunky(OutlinedButton.styleFrom(foregroundColor: Colors.red[700])),
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(l10n.trackCancelBooking),
                ),
              ),
            ],
            // Swap halves are cancelled together, from the swap itself.
            if (progress.isSwap &&
                _currentBooking['swap_id'] != null &&
                (status == BookingStatus.booked || status == BookingStatus.requested)) ...[
              const SizedBox(height: 14),
              _Banner(
                color: Colors.amber,
                icon: Icons.swap_horiz_rounded,
                title: l10n.swapDetailTitle,
                body: l10n.trackSwapCancelHint,
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SwapDetailScreen(swapId: '${_currentBooking['swap_id']}'),
                    ),
                  ),
                  style: chunky(OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB45309))),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: Text(l10n.swapOpenSwap),
                ),
              ),
            ],
            if (!widget.isClient && status == BookingStatus.requested) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isLoading ? null : () => _respondAsProvider(false),
                      style: chunky(OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[700],
                        side: BorderSide(color: Colors.red.shade200),
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      )),
                      child: Text(l10n.bookingsReject, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : () => _respondAsProvider(true),
                      style: chunky(ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      )),
                      icon: const Icon(Icons.check_rounded, size: 20),
                      label: Text(l10n.bookingsAccept, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ).fadeSlideIn(index: 2),
            ],
            if (widget.isClient && status == BookingStatus.requested) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  // Same height and style; labels stay on one line (Cancel
                  // used to wrap and stand taller than Edit).
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _openEditSheet,
                      style: chunky(OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      )),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(l10n.trackEditBooking, maxLines: 1),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isLoading ? null : _cancelAsClient,
                      style: chunky(OutlinedButton.styleFrom(
                        foregroundColor: Colors.red[700],
                        minimumSize: const Size.fromHeight(50),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      )),
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(l10n.trackCancelBooking, maxLines: 1),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            _Timeline(progress: progress, otherName: otherName, isClient: widget.isClient).fadeSlideIn(index: 3),
            const SizedBox(height: 24),

            // ── Primary action ────────────────────────────────────────────
            AnimatedSwitcher(
              duration: Motion.medium,
              switchInCurve: Motion.curve,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(anim), child: child),
              ),
              child: canConfirm
                  ? SizedBox(
                      key: const ValueKey('confirm'),
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: _isLoading ? null : _markAsComplete,
                        icon: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.task_alt_rounded),
                        label: Text(widget.isClient ? l10n.trackMarkReceived : l10n.trackMarkDone),
                      ),
                    )
                  : notStartedYet
                      ? Container(
                          key: const ValueKey('notStarted'),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.schedule_rounded, color: AppColors.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.trackDoneAfterStart,
                                  style: GoogleFonts.poppins(color: AppColors.primary, fontWeight: FontWeight.w500, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        )
                  : waitingOnOther
                      ? Container(
                          key: const ValueKey('waiting'),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.hourglass_top_rounded, color: Color(0xFF1D4ED8)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  l10n.trackYouConfirmed(otherName),
                                  style: GoogleFonts.poppins(color: const Color(0xFF1E3A8A), fontWeight: FontWeight.w500),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(key: ValueKey('none')),
            ),
            if (canConfirm || waitingOnOther || notStartedYet) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                      progress.paidInApp ? Icons.lock_outline_rounded : Icons.handshake_outlined,
                      size: 14,
                      color: Colors.grey[500]),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      progress.isSwap
                          ? l10n.trackSwapInfo
                          : progress.paidInApp
                              ? l10n.trackEscrowInfo
                              : widget.isClient
                                  ? l10n.trackDirectPayInfo
                                  : l10n.trackDirectPayInfoProvider,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(fontSize: 11.5, color: Colors.grey[600]),
                    ),
                  ),
                ],
              ),
            ],

            // ── Rate (once you've confirmed your side or it's completed) ──
            if (!_hasRated && (iHaveConfirmed || status == 'completed')) ...[
              const SizedBox(height: 16),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final revieweeId = widget.isClient
                        ? _currentBooking['provider_id']?.toString() ?? ''
                        : _currentBooking['client_id']?.toString() ?? '';
                    final reviewerRole = widget.isClient ? 'client' : 'provider';
                    final rated = await Navigator.push<bool>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => LeaveReviewScreen(
                          bookingId: _currentBooking['id'],
                          serviceId: _currentBooking['service_id'] ?? '',
                          revieweeId: revieweeId,
                          reviewerRole: reviewerRole,
                          revieweeName: otherName,
                        ),
                      ),
                    );
                    if (rated == true && mounted) {
                      setState(() => _hasRated = true);
                    }
                  },
                  icon: const Icon(Icons.star_rounded, color: Color(0xFFF59E0B)),
                  label: Text(widget.isClient ? l10n.trackRateProvider : l10n.trackRateClient),
                ),
              ).fadeSlideIn(index: 4),
            ],

            if (canReportIssue) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _openDisputeSheet,
                style: TextButton.styleFrom(foregroundColor: Colors.red[700]),
                icon: Icon(
                  progress.phase == BookingPhase.overdue
                      ? Icons.report_problem_rounded
                      : Icons.flag_outlined,
                  size: 18,
                ),
                label: Text(widget.isClient ? l10n.trackReportIssue : l10n.trackReportNoShow),
              ),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Status hero — the big coloured card that says where things stand.
// ═══════════════════════════════════════════════════════════════════════════
class _HeroStyle {
  final List<Color> colors;
  final IconData icon;
  final String title;
  final String subtitle;

  const _HeroStyle(this.colors, this.icon, this.title, this.subtitle);
}

class _StatusHero extends StatelessWidget {
  final BookingProgress progress;
  final bool isClient;
  final String otherName;

  const _StatusHero({required this.progress, required this.isClient, required this.otherName});

  _HeroStyle _style(AppLocalizations l10n) {
    switch (progress.phase) {
      case BookingPhase.requested:
        return isClient
            ? _HeroStyle(const [Color(0xFFF59E0B), Color(0xFFEA580C)], Icons.hourglass_top_rounded,
                l10n.trackHdrRequestedTitle, (progress.paidInApp ? l10n.trackHdrRequestedSub : l10n.trackHdrRequestedSubDirect))
            : _HeroStyle(const [Color(0xFF89273B), Color(0xFFB4405A)], Icons.mark_email_unread_rounded,
                l10n.trackHdrNewRequestTitle, l10n.trackHdrNewRequestSub);
      case BookingPhase.upcoming:
        return _HeroStyle(const [Color(0xFF4F46E5), Color(0xFF7C3AED)], Icons.event_available_rounded,
            l10n.trackHdrUpcomingTitle, l10n.trackHdrUpcomingSub);
      case BookingPhase.awaitingConfirmation:
        return progress.iConfirmed
            ? _HeroStyle(const [Color(0xFF2563EB), Color(0xFF0EA5E9)], Icons.hourglass_bottom_rounded,
                l10n.trackHdrWaitingTitle(otherName), l10n.trackHdrWaitingSub)
            : _HeroStyle(const [Color(0xFF89273B), Color(0xFFB4405A)], Icons.touch_app_rounded,
                l10n.trackHdrActionTitle,
                isClient ? (progress.paidInApp ? l10n.trackHdrActionClientSub : l10n.trackHdrActionClientSubDirect) : l10n.trackHdrActionProviderSub);
      case BookingPhase.overdue:
        return _HeroStyle(const [Color(0xFFDC2626), Color(0xFFF97316)], Icons.warning_amber_rounded,
            l10n.trackHdrOverdueTitle, (progress.paidInApp ? l10n.trackHdrOverdueSub : l10n.trackHdrOverdueSubDirect));
      case BookingPhase.completed:
        return _HeroStyle(const [Color(0xFF059669), Color(0xFF10B981)], Icons.check_circle_rounded,
            l10n.trackHdrCompletedTitle,
            progress.isSwap ? l10n.trackHdrSwapCompletedSub : (progress.paidInApp ? l10n.trackHdrCompletedSub : l10n.trackHdrCompletedSubDirect));
      case BookingPhase.disputed:
        return _HeroStyle(const [Color(0xFFB91C1C), Color(0xFF7F1D1D)], Icons.gavel_rounded,
            l10n.trackHdrDisputedTitle, (progress.paidInApp ? l10n.trackHdrDisputedSub : l10n.trackHdrDisputedSubDirect));
      case BookingPhase.cancelled:
        return _HeroStyle(const [Color(0xFF6B7280), Color(0xFF374151)], Icons.cancel_rounded,
            l10n.trackHdrCancelledTitle, (progress.paidInApp ? l10n.trackHdrCancelledSub : l10n.trackHdrCancelledSubDirect));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = _style(l10n);
    final showCountdown = progress.phase == BookingPhase.upcoming && progress.scheduledAt != null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: s.colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: s.colors.first.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 12)),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Soft decorative circles for depth
          Positioned(
            right: -30,
            top: -40,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: 0.08)),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pulse(
                active: progress.myActionNeeded,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(s.icon, color: Colors.white, size: 30),
                ),
              ).popIn(),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title,
                        style: GoogleFonts.poppins(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white, height: 1.25)),
                    const SizedBox(height: 6),
                    Text(s.subtitle,
                        style: GoogleFonts.poppins(fontSize: 13, color: Colors.white.withValues(alpha: 0.9), height: 1.4)),
                    if (showCountdown) ...[
                      const SizedBox(height: 12),
                      _Countdown(target: progress.scheduledAt!),
                    ],
                  ],
                ).fadeSlideIn(index: 1),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "in 2d 4h" chip that refreshes every 30 seconds.
class _Countdown extends StatefulWidget {
  final DateTime target;

  const _Countdown({required this.target});

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final left = widget.target.difference(DateTime.now());
    if (left.isNegative) return const SizedBox.shrink();
    final text = left.inDays >= 1
        ? l10n.trackInDays(left.inDays, left.inHours % 24)
        : left.inHours >= 1
            ? l10n.trackInHours(left.inHours, left.inMinutes % 60)
            : l10n.trackInMinutes(left.inMinutes.clamp(1, 59));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.timer_outlined, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          AnimatedSwitcher(
            duration: Motion.medium,
            child: Text(text,
                key: ValueKey(text),
                style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Facts: who, when, how much.
// ═══════════════════════════════════════════════════════════════════════════
class _FactsCard extends StatelessWidget {
  final String otherName;
  final DateTime? scheduledAt;
  final num amount;
  final bool isSwap;

  const _FactsCard({
    required this.otherName,
    required this.scheduledAt,
    required this.amount,
    required this.isSwap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    Widget fact(IconData icon, String label, Widget value) => Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, size: 14, color: Colors.grey[500]),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(label.toUpperCase(),
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 10, letterSpacing: 0.5, fontWeight: FontWeight.w600, color: Colors.grey[500])),
                ),
              ]),
              const SizedBox(height: 4),
              value,
            ],
          ),
          ),
        );
    final valueStyle = GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          fact(Icons.person_outline_rounded, l10n.trackWith,
              Text(otherName, maxLines: 1, overflow: TextOverflow.ellipsis, style: valueStyle)),
          fact(Icons.event_outlined, l10n.trackScheduled,
              Text(scheduledAt == null ? '—' : DateFormat('d MMM, HH:mm', lang).format(toTbilisi(scheduledAt!)), style: valueStyle)),
          fact(isSwap ? Icons.swap_horiz_rounded : Icons.payments_outlined, l10n.trackAmount,
              isSwap
                  ? Text(l10n.trackSkillSwap, style: valueStyle.copyWith(color: AppColors.primary))
                  : AnimatedCount(
                      value: amount.toDouble(),
                      format: (v) => '${v.toStringAsFixed(2)} ₾',
                      style: valueStyle.copyWith(color: AppColors.primary),
                    )),
        ],
      ),
    );
  }
}

/// Where, what kind and any notes — so both sides see the full request.
class _DetailsCard extends StatelessWidget {
  final dynamic booking;
  const _DetailsCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final location = bookingPlace((booking['location_details'] ?? '').toString(), l10n);
    final type = (booking['service_type'] ?? '').toString().trim();
    final notes = (booking['comments'] ?? '').toString().trim();
    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: Colors.grey[500]),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label.toUpperCase(),
                        style: GoogleFonts.poppins(
                            fontSize: 10, letterSpacing: 0.5, fontWeight: FontWeight.w600, color: Colors.grey[500])),
                    const SizedBox(height: 2),
                    Text(value, style: GoogleFonts.poppins(fontSize: 14, color: AppColors.textDark)),
                  ],
                ),
              ),
            ],
          ),
        );
    final rows = <Widget>[
      if (location.isNotEmpty) row(Icons.location_on_outlined, l10n.trackLocation, location),
      if (type.isNotEmpty && type != 'Default') row(Icons.category_outlined, l10n.trackType, type),
      if (notes.isNotEmpty) row(Icons.notes_outlined, l10n.trackNotes, notes),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: _cardDecoration,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: rows),
    );
  }
}

final _cardDecoration = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(22),
  boxShadow: [
    BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 18, offset: const Offset(0, 6)),
  ],
);

// ═══════════════════════════════════════════════════════════════════════════
// Animated vertical timeline.
// ═══════════════════════════════════════════════════════════════════════════
class _Timeline extends StatelessWidget {
  final BookingProgress progress;
  final String otherName;

  final bool isClient;
  const _Timeline({required this.progress, required this.otherName, required this.isClient});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final p = progress;

    (String, String) text(BookingStep s) {
      switch (s) {
        case BookingStep.requested:
          return (l10n.trackStepRequested, l10n.trackStepRequestedSub);
        case BookingStep.confirmed:
          return (l10n.trackStepConfirmed, p.isDone(s) ? l10n.trackStepConfirmedSub : p.phase == BookingPhase.cancelled ? l10n.trackHdrCancelledSubDirect : (isClient ? l10n.trackStepConfirmedPending : l10n.trackWaitingForYou));
        case BookingStep.serviceDay:
          return (
            l10n.trackStepServiceDay,
            p.scheduledAt == null ? '—' : DateFormat('EEE, d MMM · HH:mm', lang).format(toTbilisi(p.scheduledAt!)),
          );
        case BookingStep.bothConfirm:
          return (
            l10n.trackStepBothConfirm,
            p.isDone(s)
                ? l10n.trackStepBothConfirmDone
                : !p.iConfirmed
                    ? l10n.trackStepWaitingYou
                    : l10n.trackStepWaitingOther(otherName),
          );
        case BookingStep.paidOut:
          return p.isSwap
              ? (l10n.trackStepSwapDone, l10n.trackStepSwapDoneSub)
              : p.paidInApp
                  ? (l10n.trackStepPaidOut, l10n.trackStepPaidOutSub)
                  : (l10n.trackStepDone, l10n.trackStepDoneSub);
      }
    }

    final steps = BookingStep.values;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 8),
      decoration: _cardDecoration,
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            _TimelineRow(
              index: i,
              title: text(steps[i]).$1,
              subtitle: text(steps[i]).$2,
              state: p.isDone(steps[i])
                  ? _StepState.done
                  : p.isCurrent(steps[i])
                      ? (p.phase == BookingPhase.disputed || p.phase == BookingPhase.cancelled
                          ? _StepState.blocked
                          : _StepState.current)
                      : _StepState.upcoming,
              blockedIcon: p.phase == BookingPhase.disputed ? Icons.gavel_rounded : Icons.close_rounded,
              isLast: i == steps.length - 1,
              lineFilled: p.isDone(steps[i]),
            ),
        ],
      ),
    );
  }
}

enum _StepState { done, current, upcoming, blocked }

class _TimelineRow extends StatelessWidget {
  final int index;
  final String title;
  final String subtitle;
  final _StepState state;
  final IconData blockedIcon;
  final bool isLast;
  final bool lineFilled;

  const _TimelineRow({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.state,
    required this.blockedIcon,
    required this.isLast,
    required this.lineFilled,
  });

  @override
  Widget build(BuildContext context) {
    const green = Color(0xFF10B981);
    const red = Color(0xFFDC2626);
    final delay = Duration(milliseconds: 150 + index * 140);

    Widget dot;
    switch (state) {
      case _StepState.done:
        dot = Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(color: green, shape: BoxShape.circle),
          child: const Icon(Icons.check_rounded, size: 18, color: Colors.white),
        ).popIn(delay: delay);
      case _StepState.current:
        dot = Pulse(
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.4), blurRadius: 12)],
            ),
            child: Center(
              child: Container(width: 9, height: 9, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle)),
            ),
          ),
        );
      case _StepState.blocked:
        dot = Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(color: red, shape: BoxShape.circle),
          child: Icon(blockedIcon, size: 16, color: Colors.white),
        ).popIn(delay: delay);
      case _StepState.upcoming:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300, width: 2),
          ),
        );
    }

    final titleColor = state == _StepState.upcoming ? Colors.grey[400] : AppColors.textDark;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                dot,
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(2)),
                      alignment: Alignment.topCenter,
                      child: lineFilled
                          ? TweenAnimationBuilder<double>(
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: 420 + index * 140),
                              curve: Motion.curve,
                              builder: (_, v, _) => FractionallySizedBox(
                                heightFactor: v,
                                alignment: Alignment.topCenter,
                                child: Container(
                                  decoration: BoxDecoration(color: green, borderRadius: BorderRadius.circular(2)),
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 12 : 22, top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                        fontSize: 14.5,
                        fontWeight: state == _StepState.current ? FontWeight.w700 : FontWeight.w600,
                        color: titleColor,
                      )),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                        fontSize: 12.5,
                        color: state == _StepState.current
                            ? AppColors.primary
                            : state == _StepState.blocked
                                ? red
                                : Colors.grey[500],
                        fontWeight: state == _StepState.current ? FontWeight.w500 : FontWeight.w400,
                      )),
                ],
              ),
            ),
          ),
        ],
      ),
    ).fadeSlideIn(index: index);
  }
}

class _Banner extends StatelessWidget {
  final MaterialColor color;
  final IconData icon;
  final String title;
  final String body;

  const _Banner({required this.color, required this.icon, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.shade200),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color.shade700, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.poppins(color: color.shade900, fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 4),
                Text(body, style: GoogleFonts.poppins(color: color.shade900, fontSize: 12, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
