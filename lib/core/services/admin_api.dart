part of 'api_service.dart';

/// Platform-admin endpoints (mirrors the web admin dashboard).
/// Every `/admin/*` route is guarded server-side by `adminMiddleware`.
extension AdminApi on ApiService {
  List<dynamic> _asList(dynamic data) => data is List ? data : const [];
  Map<String, dynamic> _asMap(dynamic data) =>
      data is Map<String, dynamic> ? data : <String, dynamic>{};

  /// Whether the signed-in user is a platform admin (uses the cached profile).
  Future<bool> isPlatformAdmin() async {
    try {
      final data = await getUserProfile();
      final profile = data['profile'];
      return profile is Map && profile['role'] == 'admin';
    } catch (_) {
      return false;
    }
  }

  // ── Overview & analytics ────────────────────────────────────────────────
  /// Counts for the admin home. Falls back to the older `/admin/stats`
  /// endpoint when talking to a backend that predates `/admin/overview`.
  Future<Map<String, dynamic>> adminOverview() async {
    try {
      return _asMap(await _authenticatedGet('/admin/overview'));
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
      return _asMap(await _authenticatedGet('/admin/stats'));
    }
  }

  Future<Map<String, dynamic>> adminAnalytics() async =>
      _asMap(await _authenticatedGet('/admin/analytics'));

  /// [period] is one of `weekly`, `monthly`, `yearly`.
  Future<List<dynamic>> adminActivityChart(String period) async =>
      _asList(await _authenticatedGet('/admin/activities/chart?period=$period'));

  Future<void> adminWithdraw(double amount, String destination) =>
      _authenticatedPost('/admin/withdraw', {
        'amount': amount,
        'destination': destination,
      });

  // ── Service reviews ─────────────────────────────────────────────────────
  Future<List<dynamic>> adminServicesQueue() async =>
      _asList(await _authenticatedGet('/admin/services-queue'));

  /// [status] is `active` (approve) or `rejected`.
  Future<void> adminReviewService(String id, String status, {String? reason}) =>
      _authenticatedPut('/admin/review-service/$id', {
        'status': status,
        'reason': ?reason,
      });

  // ── Listing approval (new listings and edits to live ones) ──────────────
  /// [status]: pending (new + edits), rejected or hidden.
  Future<List<dynamic>> adminListings({String status = 'pending'}) async =>
      _asList(await _authenticatedGet('/admin/listings?status=$status'));

  /// [decision] is `approve` or `reject` (reject needs a reason).
  Future<void> adminListingDecision(String id, String decision, {String? reason}) =>
      _authenticatedPost('/admin/listings/$id/decision', {'decision': decision, 'reason': ?reason});

  // ── Provider verification ───────────────────────────────────────────────
  /// [status]: pending | payout | documents | identity | approved | rejected | all.
  Future<List<dynamic>> adminVerifications({String status = 'pending'}) async =>
      _asList(await _authenticatedGet('/admin/verifications?status=$status'));

  Future<void> adminVerificationDecision(String userId, String decision, {String? reason}) =>
      _authenticatedPost('/admin/verifications/$userId/decision', {'decision': decision, 'reason': ?reason});

  Future<void> adminIdentityDecision(String id, String decision) =>
      _authenticatedPost('/admin/identity/$id/decision', {'decision': decision});

  Future<void> adminDocumentDecision(String id, String decision, {String? reason}) =>
      _authenticatedPost('/admin/documents/$id/decision', {'decision': decision, 'reason': ?reason});

  Future<void> adminPayoutAccountDecision(String userId, String decision, {String? reason}) =>
      _authenticatedPost('/admin/payout-accounts/$userId/decision', {'decision': decision, 'reason': ?reason});

  // ── Reports and flags ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> adminModeration() async =>
      _asMap(await _authenticatedGet('/admin/moderation'));

  /// [action]: dismiss | warn | suspend | unsuspend | remove (a listing).
  Future<void> adminModerationAction(String action,
          {String? reportId, String? userId, String? serviceId, String? note}) =>
      _authenticatedPost('/admin/moderation/action', {
        'action': action,
        'report_id': ?reportId,
        'user_id': ?userId,
        'service_id': ?serviceId,
        'note': ?note,
      });

  // ── Alerts, certificates, payouts ───────────────────────────────────────
  Future<Map<String, dynamic>> adminPaymentAlerts() async =>
      _asMap(await _authenticatedGet('/admin/payment-alerts'));

  Future<List<dynamic>> adminCertificates() async =>
      _asList(await _authenticatedGet('/admin/certificates'));

  Future<dynamic> adminPayouts() async => await _authenticatedGet('/admin/payouts');

  Future<dynamic> adminBuildPayouts() => _authenticatedPost('/admin/payouts/build', {});

  Future<void> adminMarkPayoutSent(String batchId) =>
      _authenticatedPost('/admin/payouts/$batchId/sent', {});

  // ── Business settings ───────────────────────────────────────────────────
  Future<List<dynamic>> adminSettings() async =>
      _asList(_asMap(await _authenticatedGet('/settings/admin'))['settings']);

  Future<void> adminSetSetting(String key, dynamic value) async {
    await _authenticatedPut('/settings/admin/$key', {'value': value});
    AppCache.instance.invalidatePrefix('platform_settings');
  }

  // ── Bookings ────────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> adminBookings({int limit = 100}) async =>
      _asMap(await _authenticatedGet('/admin/bookings/all?limit=$limit'));

  Future<void> adminNudgeBooking(String id) =>
      _authenticatedPost('/admin/bookings/$id/nudge', {});

  // ── Users ───────────────────────────────────────────────────────────────
  Future<List<dynamic>> adminUsers() async =>
      _asList(await _authenticatedGet('/admin/users/all'));

  /// [status] is one of `active`, `suspended`, `blocked`.
  Future<void> adminSetUserStatus(String id, String status) =>
      _authenticatedPut('/admin/users/$id/status', {'status': status});

  Future<void> adminNotifyUser(String userId, String title, String message) =>
      _authenticatedPost('/admin/notifications/send', {
        'user_id': userId,
        'title': title,
        'message': message,
      });

  // ── Disputes ────────────────────────────────────────────────────────────
  Future<List<dynamic>> adminDisputes() async =>
      _asList(await _authenticatedGet('/admin/disputes'));

  /// [verdict] is `refund_client`, `pay_provider` or `partial_refund`
  /// (then [refundAmount] is what the customer gets back).
  Future<void> adminResolveDispute(String bookingId, String verdict, {num? refundAmount}) =>
      _authenticatedPost('/admin/disputes/$bookingId/resolve', {
        'verdict': verdict,
        if (refundAmount != null) 'refund_amount': refundAmount,
      });

  // ── Support & reports ───────────────────────────────────────────────────
  Future<List<dynamic>> adminSupportTickets() async =>
      _asList(await _authenticatedGet('/admin/support'));

  Future<void> adminReplyTicket(String id, String reply) =>
      _authenticatedPut('/admin/support/$id/reply', {'reply': reply});

  Future<List<dynamic>> adminReports() async =>
      _asList(await _authenticatedGet('/admin/reports'));

  Future<void> adminResolveReport(String id) =>
      _authenticatedPut('/admin/reports/$id/resolve', {});

  // ── Categories & requests ───────────────────────────────────────────────
  Future<List<dynamic>> adminCategories() async =>
      _asList(await _authenticatedGet('/admin/categories'));

  Future<void> adminCreateCategory({
    required String name,
    String? description,
    String? parentId,
  }) => _authenticatedPost('/admin/categories', {
    'name': name,
    'description': ?description,
    'parent_id': ?parentId,
  });

  Future<void> adminDeleteCategory(String id) =>
      _authenticatedDelete('/admin/categories/$id');

  Future<List<dynamic>> adminCategoryRequests() async =>
      _asList(await _authenticatedGet('/admin/category-requests'));

  Future<void> adminApproveCategoryRequest(
    String id, {
    required String name,
    String? parentId,
  }) => _authenticatedPost('/admin/category-requests/$id/approve', {
    'name': name,
    'parent_id': ?parentId,
  });

  Future<void> adminRejectCategoryRequest(String id) =>
      _authenticatedDelete('/admin/category-requests/$id/reject');

  // ── Admin team ──────────────────────────────────────────────────────────
  Future<List<dynamic>> adminTeam() async =>
      _asList(await _authenticatedGet('/admin/users/admins'));

  Future<void> adminInvite({
    required String email,
    required String password,
    required String fullName,
  }) => _authenticatedPost('/admin/users/invite-admin', {
    'email': email,
    'password': password,
    'full_name': fullName,
  });

  Future<void> adminRemove(String id) =>
      _authenticatedDelete('/admin/users/admins/$id');

  // ── Content: events, posts, groups ──────────────────────────────────────
  Future<List<dynamic>> adminEvents() async =>
      _asList(await _authenticatedGet('/events'));

  Future<void> adminCreateEvent(Map<String, dynamic> event) async {
    await _authenticatedPost('/events', event);
    AppCache.instance.invalidate('events');
  }

  Future<void> adminSetEventActive(String id, bool isActive) =>
      _authenticatedPut('/events/$id/status', {'is_active': isActive});

  Future<void> adminSetEventFeatured(String id, bool isFeatured) =>
      _authenticatedPut('/events/$id/featured', {'is_featured': isFeatured});

  Future<void> adminDeleteEvent(String id) async {
    await _authenticatedDelete('/events/$id');
    AppCache.instance.invalidate('events');
  }

  /// Uncached — moderation must always see the live feed.
  Future<List<dynamic>> adminPosts() async =>
      _asList(await _authenticatedGet('/feeds/posts'));

  Future<void> adminDeletePost(String id) async {
    await _authenticatedDelete('/feeds/posts/$id');
    AppCache.instance.invalidate('feeds');
  }

  Future<List<dynamic>> adminGroups() async =>
      _asList(await _authenticatedGet('/feeds/groups'));

  Future<void> adminDeleteGroup(String id) =>
      _authenticatedDelete('/feeds/groups/admin/$id');
}
