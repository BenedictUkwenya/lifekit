import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'api_service.dart';
import 'app_cache.dart';

/// One place for the signed-in user's notification state.
///
/// * Listens to new rows in `notifications` over Supabase Realtime and calls
///   [onIncoming] for each, so a popup can show on whatever screen is open.
/// * Keeps the unread counts (notifications, chats, active bookings) that
///   badges read, instead of every screen fetching its own.
/// * Polls every [_pollEvery] as a fallback in case the socket drops or the
///   token expired while the app was idle.
class NotificationCenter extends ChangeNotifier with WidgetsBindingObserver {
  NotificationCenter._();
  static final NotificationCenter instance = NotificationCenter._();

  static const _pollEvery = Duration(seconds: 45);

  final ApiService _api = ApiService();

  /// Shows the popup; set once in main.dart.
  void Function(Map<String, dynamic> notification)? onIncoming;

  int unreadNotifications = 0;
  int unreadChats = 0;
  int activeBookings = 0;

  /// Newest notification seen live, for screens that want to prepend it.
  Map<String, dynamic>? latest;

  /// Booking whose chat is open: its messages don't pop up.
  String? openChatBookingId;

  /// True while the notifications list is on screen (no popup needed there).
  bool inboxOpen = false;

  String? _userId;
  RealtimeChannel? _channel;
  Timer? _poll;
  Timer? _countsSoon;
  final Set<String> _seen = {};
  bool _started = false;

  bool get isRunning => _started;

  /// Call once the user is signed in (home shell). Safe to call again.
  Future<void> start() async {
    ApiService.onAccessTokenChanged = _onToken;
    final token = await _api.currentAccessToken();
    if (token == null) return;
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addObserver(this);
      AppCache.instance.onInvalidate = _onCacheInvalidated;
    }
    _onToken(token);
    // Ids already in the inbox must not pop up again.
    try {
      for (final n in await _api.getNotifications()) {
        if (n is Map && n['id'] != null) _seen.add('${n['id']}');
      }
    } catch (_) {}
    await refreshCounts();
    _poll?.cancel();
    _poll = Timer.periodic(_pollEvery, (_) => _pollOnce());
  }

  /// Sign-out: drop the socket, timers and counts.
  void stop() {
    _poll?.cancel();
    _poll = null;
    _countsSoon?.cancel();
    _countsSoon = null;
    AppCache.instance.onInvalidate = null;
    _unsubscribe();
    _userId = null;
    _seen.clear();
    unreadNotifications = 0;
    unreadChats = 0;
    activeBookings = 0;
    latest = null;
    if (_started) WidgetsBinding.instance.removeObserver(this);
    _started = false;
    notifyListeners();
  }

  void _onToken(String? token) {
    if (token == null) {
      stop();
      return;
    }
    final realtime = Supabase.instance.client.realtime;
    realtime.setAuth(token);
    final uid = ApiService.userIdFromToken(token);
    if (uid != null && (uid != _userId || _channel == null)) {
      _userId = uid;
      _subscribe(uid);
    }
  }

  void _subscribe(String uid) {
    _unsubscribe();
    _channel = Supabase.instance.client
        .channel('notif-$uid')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: uid,
          ),
          callback: (payload) => _handleNew(payload.newRecord),
        )
        .subscribe();
  }

  void _unsubscribe() {
    final c = _channel;
    _channel = null;
    if (c != null) Supabase.instance.client.removeChannel(c);
  }

  void _handleNew(Map<String, dynamic> n) {
    final id = '${n['id'] ?? ''}';
    if (id.isEmpty || !_seen.add(id)) return;
    AppCache.instance.invalidate('notifications');
    AppCache.instance.invalidate('unread_counts');
    latest = n;

    final type = '${n['type'] ?? ''}';
    _invalidateFor(type);
    final inOpenChat = type == 'chat_message' &&
        openChatBookingId != null &&
        '${n['reference_id']}' == openChatBookingId;
    if (inOpenChat) {
      // The message is already on screen; mark it read quietly.
      _api.markNotificationRead(id).catchError((_) {});
    } else {
      unreadNotifications++;
      if (type == 'chat_message' || type == 'enquiry_message') unreadChats++;
      if (!inboxOpen) onIncoming?.call(n);
    }
    notifyListeners();
    // Reconcile with the server shortly after (bookings count etc.).
    Future.delayed(const Duration(seconds: 2), refreshCounts);
  }

  /// Drops cached lists the notification makes stale, so the next screen
  /// that opens shows the change instead of a cached copy.
  void _invalidateFor(String type) {
    final c = AppCache.instance;
    if (type == 'chat_message') c.invalidate('conversations');
    if (type.startsWith('booking') || type.contains('dispute') || type == 'event_ticket') {
      c.invalidate('client_bookings');
      c.invalidate('provider_requests');
      c.invalidate('provider_stats');
      c.invalidate('conversations');
    }
    if (type.startsWith('swap')) {
      c.invalidate('incoming_swaps');
      c.invalidate('outgoing_swaps');
    }
    if (type == 'service_review') c.invalidate('my_services');
    if (type == 'earning' || type == 'payment' || type == 'refund' || type.contains('payout')) {
      c.invalidate('wallet');
      c.invalidate('provider_stats');
    }
    if (type.endsWith('_comment')) c.invalidate('feeds');
  }

  /// The user booked, cancelled or completed something here: no notification
  /// comes back for one's own action, so update the bookings badge ourselves.
  void _onCacheInvalidated(String key) {
    if (key != 'client_bookings') return;
    _countsSoon?.cancel();
    _countsSoon = Timer(const Duration(milliseconds: 800), refreshCounts);
  }

  Future<void> refreshCounts() async {
    try {
      AppCache.instance.invalidate('unread_counts');
      final data = await _api.getUnreadCounts();
      unreadNotifications = (data['notifications'] as num?)?.toInt() ?? 0;
      unreadChats = (data['chats'] as num?)?.toInt() ?? 0;
      activeBookings = (data['active_bookings'] as num?)?.toInt() ?? 0;
      notifyListeners();
    } catch (_) {}
  }

  /// Fallback for missed realtime events: compares against the inbox.
  Future<void> _pollOnce() async {
    if (_userId == null) return;
    try {
      AppCache.instance.invalidate('notifications');
      final list = await _api.getNotifications();
      // Oldest first so several missed ones show in order (last wins).
      for (final n in list.reversed) {
        if (n is Map<String, dynamic> && n['is_read'] != true) {
          final id = '${n['id'] ?? ''}';
          if (id.isNotEmpty && !_seen.contains(id)) _handleNew(n);
        }
      }
      for (final n in list) {
        if (n is Map && n['id'] != null) _seen.add('${n['id']}');
      }
    } catch (_) {}
    // A token refreshed by that request reaches us via onAccessTokenChanged.
  }

  /// Called after the user reads notifications elsewhere.
  void markAllRead() {
    unreadNotifications = 0;
    notifyListeners();
  }

  void markOneRead() {
    if (unreadNotifications > 0) unreadNotifications--;
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Back from background: re-auth the socket and catch up.
      _api.currentAccessToken().then((t) {
        if (t != null) _onToken(t);
      });
      _pollOnce();
      refreshCounts();
    }
  }
}
