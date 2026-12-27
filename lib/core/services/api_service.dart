import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:mime/mime.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/category_icons.dart';
import 'app_cache.dart';
import '../../features/provider/models/plan_catalog.dart';

part 'admin_api.dart';

// ── Custom exceptions ──────────────────────────────────────────────────────
class ApiException implements Exception {
  final int statusCode;
  final String message;
  /// Machine-readable reason from the backend (e.g. account_checks_required).
  final String? code;

  ApiException(this.statusCode, this.message, {this.code});

  @override
  String toString() => message;
}

/// Thrown when the Vercel server cold-start or slow network causes a timeout.
class UserFriendlyTimeoutException implements Exception {
  static const message =
      'The network is taking too long. Please check your signal and try again.';

  @override
  String toString() => message;
}

/// Thrown when the backend returns 403 with requires_upgrade: true.
/// The UI should navigate the user to SubscriptionPlansScreen.
class UpgradeRequiredException implements Exception {
  static const message = 'AI features require a Pro or Business subscription.';

  @override
  String toString() => message;
}

// ── Timeout constants ──────────────────────────────────────────────────────
const _kRequestTimeout = Duration(seconds: 30);

/// package:http with the standard timeout applied to every call.
class _TimedHttp {
  const _TimedHttp();

  Future<http.Response> get(Uri url, {Map<String, String>? headers}) =>
      http.get(url, headers: headers).timeout(_kRequestTimeout);

  Future<http.Response> post(Uri url, {Map<String, String>? headers, Object? body}) =>
      http.post(url, headers: headers, body: body).timeout(_kRequestTimeout);

  Future<http.Response> put(Uri url, {Map<String, String>? headers, Object? body}) =>
      http.put(url, headers: headers, body: body).timeout(_kRequestTimeout);
}

const _net = _TimedHttp();

class ApiService {
  // ── Backend URL ──────────────────────────────────────────────────────────
  // Resolution order:
  //   1. --dart-define=API_BASE_URL=...   (CI / store builds)
  //   2. API_BASE_URL in .env
  //   3. Release builds → production; debug builds → local dev server
  //      (Android emulator reaches the host's localhost via 10.0.2.2).
  static const String _prodBaseUrl = 'https://lifekitbackend.vercel.app';
  static final String _resolvedBaseUrl = _resolveBaseUrl();

  static String _resolveBaseUrl() {
    const fromDefine = String.fromEnvironment('API_BASE_URL');
    if (fromDefine.isNotEmpty) return fromDefine;
    final fromEnv = dotenv.isInitialized ? dotenv.env['API_BASE_URL'] : null;
    if (fromEnv != null && fromEnv.isNotEmpty) return fromEnv;
    if (kReleaseMode) return _prodBaseUrl;
    return Platform.isAndroid ? 'http://10.0.2.2:3000' : 'http://localhost:3000';
  }

  String get baseUrl => _resolvedBaseUrl;

  // ── Language for Accept-Language header ──────────────────────────────────
  static String _lang = 'en';

  /// Call this whenever the user changes language (e.g. from LocaleProvider).
  /// Also clears any cached responses so the next fetch returns localised data.
  static void setLang(String languageCode) {
    _lang = ['en', 'ka', 'ru'].contains(languageCode) ? languageCode : 'en';
    AppCache.instance.clear();
  }

  /// Public getter so callers (cache keys, etc) can read the current language.
  static String get currentLang => _lang;

  /// Header used for public (unauthenticated) GETs to send the language hint.
  Map<String, String> _langHeader() => {'Accept-Language': _lang};

  /// Bearer-only header (GET / DELETE)
  Map<String, String> _authHeaders(String token) => {
    'Authorization': 'Bearer $token',
    'Accept-Language': _lang,
  };

  /// Bearer + JSON header (POST / PUT)
  Map<String, String> _authJsonHeaders(String token) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
    'Accept-Language': _lang,
  };

  // ── Secure storage with encryptedSharedPreferences for hardware compat ───
  final storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  // Token state is static: the app creates many ApiService instances, and
  // Supabase refresh tokens are single-use — per-instance caches let two
  // screens refresh concurrently and the loser would log the user out.
  static String? _cachedAccessToken;
  static String? _cachedRefreshToken;
  static Future<String?>? _refreshingToken;

  /// When this person last signed in with a password / code / social login
  /// (not token refreshes). The app asks for a fresh sign-in after
  /// session_max_days (admin setting), so a lost phone doesn't stay signed in.
  static const _signedInAtKey = 'signed_in_at';

  Future<void> _markSignedIn() =>
      storage.write(key: _signedInAtKey, value: DateTime.now().toUtc().toIso8601String());

  /// True when the session is older than session_max_days. Sessions from
  /// before this check existed start counting today.
  Future<bool> sessionTooOld() async {
    try {
      final raw = await storage.read(key: _signedInAtKey);
      final at = raw == null ? null : DateTime.tryParse(raw);
      if (at == null) {
        await _markSignedIn();
        return false;
      }
      int maxDays = 30;
      try {
        maxDays = ((await getPlatformSettings())['session_max_days'] as num?)?.toInt() ?? 30;
      } catch (_) {}
      if (maxDays <= 0) return false;
      return DateTime.now().toUtc().difference(at).inDays >= maxDays;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveTokens(String access, String refresh) async {
    _cachedAccessToken = access;
    _cachedRefreshToken = refresh;
    await storage.write(key: 'jwt_token', value: access);
    await storage.write(key: 'refresh_token', value: refresh);
    onAccessTokenChanged?.call(access);
  }

  /// Told about every new access token (and null on sign-out), so the
  /// realtime connection can stay authenticated as the user.
  static void Function(String? accessToken)? onAccessTokenChanged;

  /// The stored access token, without refreshing it.
  Future<String?> currentAccessToken() async =>
      _cachedAccessToken ?? await storage.read(key: 'jwt_token');

  /// The signed-in user's id, read from the token (no network call).
  static String? userIdFromToken(String? token) {
    if (token == null) return null;
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      return payload is Map ? payload['sub'] as String? : null;
    } catch (_) {
      return null;
    }
  }

  /// Optional async hook run at the start of [clearSession]; set by PushService.
  static Future<void> Function()? beforeSessionCleared;

  Future<void> registerPushToken(String token, String platform) =>
      _authenticatedPost('/push/register', {'token': token, 'platform': platform});

  Future<void> unregisterPushToken(String token) =>
      _authenticatedPost('/push/unregister', {'token': token});

  /// True when a stored access token exists (doesn't validate it).
  Future<bool> hasSession() async {
    final token = _cachedAccessToken ?? await storage.read(key: 'jwt_token');
    return token != null && token.isNotEmpty;
  }

  /// Wipes the session everywhere (secure storage, in-memory tokens, cache,
  /// and any Supabase OAuth session so social sign-in can't silently resume).
  Future<void> clearSession() async {
    // Runs while we're still authenticated (e.g. push unregister).
    final hook = beforeSessionCleared;
    if (hook != null) {
      try {
        await hook().timeout(const Duration(seconds: 6));
      } catch (_) {}
    }
    _cachedAccessToken = null;
    _cachedRefreshToken = null;
    onAccessTokenChanged?.call(null);
    await storage.deleteAll();
    AppCache.instance.clear();
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
  }

  Future<String?> _performTokenRefresh() async {
    try {
      final refresh =
          _cachedRefreshToken ?? await storage.read(key: 'refresh_token');
      if (refresh == null) {
        await clearSession();
        return null;
      }

      final response = await http
          .post(
            Uri.parse('$baseUrl/auth/refresh-token'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({"refresh_token": refresh}),
          )
          .timeout(_kRequestTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        await _saveTokens(data['access_token'], data['refresh_token']);
        return data['access_token'];
      }

      // Only wipe tokens when the server explicitly rejects the refresh (401/403).
      // A 5xx server error is transient — keep tokens so the next launch can retry.
      if (response.statusCode == 401 || response.statusCode == 403) {
        await clearSession();
      }
      return null;
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on http.ClientException {
      throw Exception('NO_INTERNET');
    } catch (e) {
      return null;
    }
  }

  Future<T> _withNetworkGuard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on TimeoutException {
      throw UserFriendlyTimeoutException();
    } on SocketException {
      throw Exception('NO_INTERNET');
    } on http.ClientException {
      throw Exception('NO_INTERNET');
    }
  }

  Future<String?> _refreshToken() {
    return _refreshingToken ??= _performTokenRefresh().whenComplete(
      () => _refreshingToken = null,
    );
  }

  Future<String> _requireToken() async {
    final token =
        _cachedAccessToken ??
        await storage.read(key: 'jwt_token') ??
        await _refreshToken();
    if (token == null) throw Exception("Session Expired. Please login again.");
    _cachedAccessToken = token;
    return token;
  }

  /// Sends an authenticated request, transparently refreshing the access
  /// token once on a 401.
  Future<dynamic> _authenticatedRequest(
    String method,
    String endpoint, [
    Map<String, dynamic>? body,
  ]) {
    return _withNetworkGuard(() async {
      Future<http.Response> send(String token) {
        final uri = Uri.parse('$baseUrl$endpoint');
        final Future<http.Response> request;
        switch (method) {
          case 'GET':
            request = http.get(uri, headers: _authHeaders(token));
          case 'DELETE':
            request = http.delete(uri, headers: _authHeaders(token));
          case 'PUT':
            request = http.put(
              uri,
              headers: _authJsonHeaders(token),
              body: jsonEncode(body ?? const {}),
            );
          default:
            request = http.post(
              uri,
              headers: _authJsonHeaders(token),
              body: jsonEncode(body ?? const {}),
            );
        }
        return request.timeout(_kRequestTimeout);
      }

      var response = await send(await _requireToken());
      if (_isExpiredLogin(response)) {
        final newToken = await _refreshToken();
        if (newToken == null) throw Exception("Session Expired");
        response = await send(newToken);
      }
      return _processResponse(response);
    });
  }

  /// The backend has answered an expired access token with 403 "Invalid or
  /// expired token." rather than 401, so treat both as a cue to refresh.
  static bool _isExpiredLogin(http.Response response) =>
      response.statusCode == 401 ||
      (response.statusCode == 403 &&
          response.body.toLowerCase().contains("token"));

  Future<dynamic> _authenticatedGet(String endpoint) =>
      _authenticatedRequest('GET', endpoint);

  Future<dynamic> _authenticatedPost(
    String endpoint,
    Map<String, dynamic> body,
  ) => _authenticatedRequest('POST', endpoint, body);

  Future<dynamic> _authenticatedPut(
    String endpoint,
    Map<String, dynamic> body,
  ) => _authenticatedRequest('PUT', endpoint, body);

  Future<dynamic> _authenticatedDelete(String endpoint) =>
      _authenticatedRequest('DELETE', endpoint);

  /// Uploads an image to `/storage/upload/<folder>` and returns its public URL.
  Future<String> _uploadFile(String folder, File file) {
    return _withNetworkGuard(() async {
      Future<http.Response> send(String token) async {
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('$baseUrl/storage/upload/$folder'),
        )..headers.addAll(_authHeaders(token));
        final mimeTypeData =
            lookupMimeType(file.path)?.split('/') ?? ['image', 'jpeg'];
        request.files.add(
          await http.MultipartFile.fromPath(
            'file',
            file.path,
            contentType: MediaType(mimeTypeData[0], mimeTypeData[1]),
          ),
        );
        // Photos on slow mobile data can take a while: give uploads 2 minutes.
        final streamed = await request.send().timeout(
          const Duration(seconds: 120),
        );
        return http.Response.fromStream(streamed);
      }

      var response = await send(await _requireToken());
      if (_isExpiredLogin(response)) {
        final newToken = await _refreshToken();
        if (newToken == null) throw Exception("Session Expired");
        response = await send(newToken);
      }
      final data = await _processResponse(response);
      final url = data is Map ? data['url'] : null;
      if (url is! String) throw Exception('Upload failed');
      return url;
    });
  }

  Future<dynamic> _processResponse(http.Response response) async {
    if (kDebugMode) {
      final body = response.body;
      debugPrint(
        "SERVER RESPONSE [${response.statusCode}]: "
        "${body.length > 500 ? '${body.substring(0, 500)}…' : body}",
      );
    }

    // Proxies / cold starts can return HTML or an empty body — never let a
    // FormatException leak to the UI.
    dynamic decoded;
    try {
      decoded = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      decoded = null;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.body.contains('"name_en"')) CategoryIcons.learn(decoded);
      return decoded ?? <String, dynamic>{};
    }

    String errorMessage = "Server Error: ${response.statusCode}";
    if (decoded is Map && decoded['error'] is String) {
      errorMessage = decoded['error'];
    }

    // AI paywall: 403 with requires_upgrade flag → dedicated exception
    if (response.statusCode == 403 &&
        decoded is Map &&
        decoded['requires_upgrade'] == true) {
      throw UpgradeRequiredException();
    }

    final lowerError = errorMessage.toLowerCase();
    if ((response.statusCode == 401 || response.statusCode == 403) &&
        !lowerError.contains("password") &&
        !lowerError.contains("credentials") &&
        !lowerError.contains("invalid login")) {
      final isAuthRelated =
          response.statusCode == 401 ||
          lowerError.contains("session") ||
          lowerError.contains("token") ||
          lowerError.contains("expired") ||
          lowerError.contains("jwt") ||
          lowerError.contains("not authenticated");
      if (isAuthRelated) {
        await clearSession();
        throw Exception("Session Expired. Please login again.");
      }
    }

    throw ApiException(
      response.statusCode,
      errorMessage,
      code: decoded is Map && decoded['code'] is String ? decoded['code'] as String : null,
    );
  }

  // ===========================================================================
  // AUTHENTICATION
  // ===========================================================================

  Future<Map<String, dynamic>> signup(
    String name,
    String email,
    String password, {
    String? language,
    bool ageConfirmed = false,
  }) async {
    return _withNetworkGuard(() async {
      final response = await _net.post(
        Uri.parse('$baseUrl/auth/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "full_name": name,
          "email": email,
          "password": password,
          if (language != null) "language": language,
          if (ageConfirmed) "age_confirmed": true,
        }),
      );
      return await _processResponse(response);
    });
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    return _withNetworkGuard(() async {
      final response = await _net.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"email": email, "password": password}),
      );
      final data = await _processResponse(response);
      if (data.containsKey('session')) {
        await _saveTokens(
          data['session']['access_token'],
          data['session']['refresh_token'],
        );
        await _markSignedIn();
      }
      return data;
    });
  }

  Future<Map<String, dynamic>> verifyOtp(String email, String token) async {
    return _withNetworkGuard(() async {
      final response = await _net.post(
        Uri.parse('$baseUrl/auth/verify-otp'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"email": email, "token": token}),
      );
      final data = await _processResponse(response);
      if (data.containsKey('session')) {
        await _saveTokens(
          data['session']['access_token'],
          data['session']['refresh_token'],
        );
        await _markSignedIn();
      }
      return data;
    });
  }

  // ===========================================================================
  // PROFILE & USER
  // ===========================================================================

  Future<Map<String, dynamic>> getUserProfile() async {
    const key = 'user_profile';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/users/profile');
    AppCache.instance.set(key, data, ttl: AppCache.ttlLong);
    return data;
  }

  Future<String> getCurrentSubscriptionTier() async {
    final data = await getUserProfile();
    final profile = data['profile'];
    if (profile is! Map<String, dynamic>) return 'free';
    return (profile['subscription_tier'] ?? 'free').toString().toLowerCase();
  }

  Future<void> updateProfile({
    String? fullName,
    String? imageUrl,
    String? username,
    String? phone,
    String? bio,
    String? nationality,
    bool? emailNotifications,
  }) async {
    final Map<String, dynamic> body = {};
    if (fullName != null) body['full_name'] = fullName;
    if (imageUrl != null) body['profile_picture_url'] = imageUrl;
    if (username != null) body['username'] = username;
    if (phone != null) body['phone_number'] = phone;
    if (bio != null) body['bio'] = bio;
    if (nationality != null) body['nationality'] = nationality;
    if (emailNotifications != null) {
      body['email_notifications_enabled'] = emailNotifications;
    }
    if (body.isEmpty) return;
    await _authenticatedPut('/users/profile', body);
    AppCache.instance.invalidate('user_profile');
  }

  Future<void> uploadProfilePic(File imageFile) async {
    final url = await _uploadFile('profiles', imageFile);
    AppCache.instance.invalidate('user_profile');
    await updateProfile(imageUrl: url);
  }

  Future<void> onboardAsProvider() async {
    await _authenticatedPut('/users/onboard-provider', {});
    AppCache.instance.invalidate('user_profile');
  }

  Future<Map<String, dynamic>> getUnreadCounts() async {
    const key = 'unread_counts';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/users/counts');
    AppCache.instance.set(key, data, ttl: AppCache.ttlShort);
    return data;
  }

  Future<void> deleteAccount() async {
    await _authenticatedDelete('/users/profile');
    await clearSession();
  }

  // ===========================================================================
  // SUPPORT
  // ===========================================================================

  Future<Map<String, dynamic>> createTicket(
    String subject,
    String message,
  ) async {
    return await _authenticatedPost('/support', {
      "subject": subject,
      "message": message,
    });
  }

  Future<List<dynamic>> getMyTickets() async {
    final data = await _authenticatedGet('/support/my-tickets');
    return data['tickets'] ?? [];
  }

  /// Reports a user, or a listing when [serviceId] is given (brief task 9).
  Future<Map<String, dynamic>> reportUser({
    required String reportedUserId,
    required String reason,
    String? details,
    String? serviceId,
  }) async {
    return await _authenticatedPost('/support/report', {
      "reported_user_id": reportedUserId,
      "reason": reason,
      "details": details,
      if (serviceId != null) "service_id": serviceId,
    });
  }

  /// Blocks [userId]: their posts disappear from my feed and mine from theirs.
  Future<void> blockUser(String userId) async {
    await _authenticatedPost('/users/blocks/$userId', {});
    AppCache.instance.invalidate('feeds');
  }

  Future<List<Map<String, dynamic>>> getBlockedUsers() async {
    final data = await _authenticatedGet('/users/blocks');
    return data is List ? data.whereType<Map<String, dynamic>>().toList() : [];
  }

  Future<void> unblockUser(String userId) async {
    await _authenticatedDelete('/users/blocks/$userId');
    AppCache.instance.invalidate('feeds');
  }

  // ===========================================================================
  // HOME & SERVICES (PUBLIC & SEARCH)
  // ===========================================================================

  Future<List<dynamic>> getOffers() async {
    final response = await _net.get(
      Uri.parse('$baseUrl/home/offers'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['offers'] ?? [];
  }

  /// [withServicesOnly]: client browse screens hide categories nobody offers
  /// anything in yet; provider pickers must see them all.
  Future<List<dynamic>> getCategories({bool withServicesOnly = false}) async {
    final key = 'categories_${_lang}${withServicesOnly ? '_nonempty' : ''}';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(
      Uri.parse('$baseUrl/home/categories${withServicesOnly ? '?with_services=1' : ''}'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    final result = data['categories'] ?? [];
    // A new service should show its category soon, so browse lists expire faster.
    AppCache.instance.set(key, result,
        ttl: withServicesOnly ? AppCache.ttlLong : AppCache.ttlStatic);
    return result;
  }

  Future<List<dynamic>> getPopularServices() async {
    final response = await _net.get(
      Uri.parse('$baseUrl/home/popular-services'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['services'] ?? [];
  }

  /// Home "pulse": photo slides, stories and recent anonymous activity.
  Future<Map<String, dynamic>> getHomePulse() async {
    final key = 'home_pulse_${_lang}';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(Uri.parse('$baseUrl/home/pulse'), headers: _langHeader());
    final data = Map<String, dynamic>.from(await _processResponse(response) as Map);
    AppCache.instance.set(key, data, ttl: AppCache.ttlMedium);
    return data;
  }

  Future<Map<String, dynamic>> getExplore() async {
    final key = 'explore_${_lang}';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(
      Uri.parse('$baseUrl/home/explore'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    AppCache.instance.set(key, data, ttl: AppCache.ttlMedium);
    return data;
  }

  Future<List<dynamic>> getRecentSearches() async {
    final data = await _authenticatedGet('/home/recent-searches');
    return data['recent_searches'] ?? [];
  }

  /// The Store: every live listing plus the top-level categories, in one call.
  /// Falls back to one request per category while an older backend is live.
  Future<Map<String, dynamic>> getStore() async {
    final key = 'store_${_lang}';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    Map<String, dynamic> result;
    try {
      final response = await _net.get(Uri.parse('$baseUrl/services/store'), headers: _langHeader());
      result = Map<String, dynamic>.from(await _processResponse(response) as Map);
    } catch (_) {
      final cats = await getCategories(withServicesOnly: true);
      final lists = await Future.wait(cats.map((c) =>
          getServicesByCategory('${c['id']}').catchError((_) => <dynamic>[])));
      final seen = <String>{};
      final services = <dynamic>[];
      final categories = <Map<String, dynamic>>[];
      for (var i = 0; i < cats.length; i++) {
        var n = 0;
        for (final s in lists[i]) {
          if (s is Map && seen.add('${s['id']}')) {
            services.add({...s, 'root_category_id': cats[i]['id']});
            n++;
          }
        }
        if (n > 0) categories.add({'id': cats[i]['id'], 'name': cats[i]['name'], 'count': n});
      }
      result = {'categories': categories, 'services': services};
    }
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  /// All client reviews of a provider, with the real average (null = none yet).
  Future<Map<String, dynamic>> getProviderReviews(String providerId) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/reviews/provider/$providerId'),
      headers: _langHeader(),
    );
    return Map<String, dynamic>.from(await _processResponse(response) as Map);
  }

  Future<List<dynamic>> getServicesByCategory(String categoryId) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/services/category/$categoryId'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['services'] ?? [];
  }

  Future<Map<String, dynamic>> getProviderServices(String providerId) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/services/provider/$providerId'),
      headers: _langHeader(),
    );
    return await _processResponse(response);
  }

  Future<List<dynamic>> getSubCategories(String parentId,
      {bool withServicesOnly = false}) async {
    final key =
        'subcategories_${_lang}_$parentId${withServicesOnly ? '_nonempty' : ''}';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(
      Uri.parse('$baseUrl/home/categories/children/$parentId${withServicesOnly ? '?with_services=1' : ''}'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    final result = data['categories'] ?? [];
    AppCache.instance.set(key, result,
        ttl: withServicesOnly ? AppCache.ttlLong : AppCache.ttlStatic);
    return result;
  }

  Future<Map<String, dynamic>> search(String query) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/home/search?query=$query'),
      headers: _langHeader(),
    );
    return await _processResponse(response);
  }

  Future<List<dynamic>> searchCategories(String query) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/home/categories/search/dropdown?query=$query'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['categories'] ?? [];
  }

  // ===========================================================================
  // PROVIDER MANAGEMENT
  // ===========================================================================

  Future<List<dynamic>> getMyServices() async {
    const key = 'my_services';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/services/my-services');
    final result = data['services'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    if (data['limits'] is Map) {
      AppCache.instance.set(
        'my_services_limits',
        Map<String, dynamic>.from(data['limits'] as Map),
        ttl: AppCache.ttlMedium,
      );
    }
    return result;
  }

  /// The listing limit the backend applies right now:
  /// {tier, is_trial, limit (null = unlimited), used}.
  Future<Map<String, dynamic>> getMyServiceLimits() async {
    final cached = AppCache.instance.get<Map<String, dynamic>>('my_services_limits');
    if (cached != null) return cached;
    AppCache.instance.invalidate('my_services');
    await getMyServices();
    return AppCache.instance.get<Map<String, dynamic>>('my_services_limits') ??
        const {};
  }

  /// After a downgrade: which listings stay live (up to the plan's limit);
  /// the rest stay saved but hidden. PUT /services/plan-live.
  Future<void> setLiveListings(List<String> keep) async {
    await _authenticatedPut('/services/plan-live', {'keep': keep});
    AppCache.instance.invalidate('my_services');
    AppCache.instance.invalidate('my_services_limits');
  }

  /// Public plan catalog (prices in GEL, limits, feature keys). Falls back
  /// to the built-in copy when offline so the plans screen always renders.
  /// Confirms an App Store / Google Play purchase with the backend, which
  /// re-checks it with the store and switches the plan on.
  Future<Map<String, dynamic>> verifyStorePurchase({
    required String platform,
    required String productId,
    required String reference,
  }) async {
    final data = await _authenticatedPost('/store/verify', {
      'platform': platform,
      'product_id': productId,
      if (platform == 'apple') 'transaction_id': reference else 'purchase_token': reference,
    });
    AppCache.instance.invalidate('user_profile');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<PlanCatalog> getPlanCatalog() async {
    const key = 'plan_catalog';
    final cached = AppCache.instance.get<PlanCatalog>(key);
    if (cached != null) return cached;
    try {
      final response = await _net.get(
        Uri.parse('$baseUrl/plans'),
        headers: _langHeader(),
      );
      final data = await _processResponse(response);
      final catalog = PlanCatalog.fromJson(Map<String, dynamic>.from(data as Map));
      if (catalog.helper.isEmpty || catalog.newcomer.isEmpty) {
        return PlanCatalog.fallback();
      }
      AppCache.instance.set(key, catalog, ttl: AppCache.ttlMedium);
      return catalog;
    } catch (_) {
      return PlanCatalog.fallback();
    }
  }

  Future<Map<String, dynamic>> createDraftServices(
    List<String> categoryIds,
  ) async {
    final result = await _authenticatedPost('/services', {
      "category_ids": categoryIds,
      "currency": "GEL",
    });
    AppCache.instance.invalidate('my_services');
    return result;
  }

  /// Returns the backend response; publish_blocked: true means the changes
  /// were saved but the listing can't go live until verification is done.
  Future<Map<String, dynamic>> updateService(
    String serviceId,
    Map<String, dynamic> data,
  ) async {
    final r = await _authenticatedPut('/services/$serviceId', data);
    AppCache.instance.invalidate('my_services');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Future<void> deleteService(String serviceId) async {
    await _authenticatedDelete('/services/$serviceId');
    AppCache.instance.invalidate('my_services');
  }

  Future<Map<String, dynamic>> buySubscription(String tier) async {
    return await _authenticatedPost('/upgrades/subscribe', {"tier": tier});
  }

  Future<Map<String, dynamic>> buyBoost({
    required String targetId,
    required String boostDuration,
  }) async {
    return await _authenticatedPost('/upgrades/boost', {
      "target_id": targetId,
      "boost_duration": boostDuration,
    });
  }

  Future<String> uploadServiceImage(File imageFile) => _uploadFile('services', imageFile);

  Future<List<dynamic>> getProviderSchedule(String providerId) async {
    return (await _authenticatedGet(
          '/users/schedule/$providerId',
        ))['schedule'] ??
        [];
  }

  Future<Map<String, dynamic>> getProviderStats() async {
    const key = 'provider_stats';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/users/provider-stats');
    AppCache.instance.set(key, data, ttl: AppCache.ttlMedium);
    return data;
  }

  // ===========================================================================
  // PLATFORM SETTINGS
  // ===========================================================================

  /// Business numbers the app must agree with the backend on: service fee,
  /// booking horizon, currency. Public and briefly cached, so an admin change
  /// reaches clients without a release.
  Future<Map<String, dynamic>> getPlatformSettings() async {
    const key = 'platform_settings';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final result = await _authenticatedGet('/settings');
    final settings = Map<String, dynamic>.from(
      (result['settings'] as Map?) ?? const {},
    );
    AppCache.instance.set(key, settings, ttl: AppCache.ttlMedium);
    return settings;
  }

  // ===========================================================================
  // BOOKINGS & REVIEWS
  // ===========================================================================

  /// Creates a booking. When card payments are on, the server answers with
  /// `payment_required: true` and a `checkout` ({id, checkout_url, amount}):
  /// the booking is created once Flitt confirms the hold (see
  /// [getCardCheckout]).
  Future<Map<String, dynamic>> createBooking({
    required String serviceId,
    required String scheduledTime,
    required String locationDetails,
    required double totalPrice,
    String? serviceType,
    String? comments,
    /// How the customer pays the provider directly: 'cash' or 'transfer'.
    String? providerPaymentMethod,
    /// Ticked "I agree to the Terms and Privacy Policy" at checkout.
    bool termsAccepted = false,
  }) async {
    final result = await _authenticatedPost('/bookings', {
      "service_id": serviceId,
      "scheduled_time": scheduledTime,
      "location_details": locationDetails,
      "total_price": totalPrice,
      "service_type": serviceType,
      "comments": comments,
      // This build can pay by card on Flitt's page (CardCheckoutScreen).
      "card_checkout": true,
      // ...and has the fee-only checkout: card = booking fee, provider paid directly.
      "fee_checkout": true,
      if (providerPaymentMethod != null) "provider_payment_method": providerPaymentMethod,
      if (termsAccepted) "terms_accepted": true,
    });
    // The new booking must show up straight away, and the wallet was charged.
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
    AppCache.instance.invalidate('wallet');
    return result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
  }

  /// Card checkout state: pending | paid | declined | expired | failed.
  /// The server asks Flitt when it is still pending.
  Future<Map<String, dynamic>> getCardCheckout(String checkoutId) async {
    final result = await _authenticatedGet('/payments/checkouts/$checkoutId');
    if (result is Map && result['status'] == 'paid') {
      AppCache.instance.invalidate('client_bookings');
    }
    return result is Map ? Map<String, dynamic>.from(result) : <String, dynamic>{};
  }

  Future<List<dynamic>> getClientBookings() async {
    const key = 'client_bookings';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result =
        (await _authenticatedGet('/bookings/client'))['bookings'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  Future<List<dynamic>> getProviderRequests() async {
    const key = 'provider_requests';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result =
        (await _authenticatedGet('/bookings/provider'))['requests'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  /// Client changes time, address or notes before the provider responds.
  Future<Map<String, dynamic>> editBookingDetails(
    String bookingId, {
    DateTime? scheduledTime,
    String? locationDetails,
    String? comments,
  }) async {
    final result = await _authenticatedPut('/bookings/$bookingId/details', {
      if (scheduledTime != null) 'scheduled_time': scheduledTime.toUtc().toIso8601String(),
      if (locationDetails != null) 'location_details': locationDetails,
      if (comments != null) 'comments': comments,
    });
    AppCache.instance.invalidate('client_bookings');
    return (result is Map && result['booking'] is Map)
        ? Map<String, dynamic>.from(result['booking'])
        : <String, dynamic>{};
  }

  /// What cancelling now would mean: { allowed, status, late, charged_amount,
  /// free_cancellation_hours, hours_before } or { allowed: false, reason }.
  Future<Map<String, dynamic>> getCancellationPreview(String bookingId) async {
    final r = await _authenticatedGet('/bookings/$bookingId/cancellation');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  /// Client cancels. A late cancellation (inside the free window) needs
  /// [acceptLate]; the server refuses it otherwise.
  Future<Map<String, dynamic>> cancelBookingAsClient(String bookingId, {bool acceptLate = false}) async {
    final r = await _authenticatedPut('/bookings/$bookingId/cancel', {
      if (acceptLate) 'accept_late': true,
    });
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('wallet');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  // ===========================================================================
  // DIRECT PAYMENTS — how providers accept payment (LifeKit moves no money)
  // ===========================================================================

  /// The signed-in user's own payment details: {methods, bank, updated_at}.
  Future<Map<String, dynamic>> getMyPaymentDetails() async =>
      Map<String, dynamic>.from(await _authenticatedGet('/payment-details/me'));

  Future<Map<String, dynamic>> savePaymentDetails({
    required bool cash,
    required bool card,
    required bool transfer,
    String? bankName,
    String? accountHolder,
    String? iban,
  }) async {
    final data = await _authenticatedPut('/payment-details/me', {
      'cash': cash,
      'card': card,
      'transfer': transfer,
      'bank_name': bankName,
      'account_holder': accountHolder,
      'iban': iban,
    });
    AppCache.instance.invalidatePrefix('pay_methods_');
    return Map<String, dynamic>.from(data);
  }

  // ---- Notification preferences (which categories go by push / email) ----
  Future<Map<String, dynamic>> getNotificationPrefs() async =>
      Map<String, dynamic>.from(await _authenticatedGet('/users/notification-prefs'));

  /// [push]/[email]: {category: bool}; masters switch a whole channel.
  Future<Map<String, dynamic>> saveNotificationPrefs({
    Map<String, bool>? push,
    Map<String, bool>? email,
    bool? pushMaster,
    bool? emailMaster,
  }) async =>
      Map<String, dynamic>.from(await _authenticatedPut('/users/notification-prefs', {
        if (push != null) 'push': push,
        if (email != null) 'email': email,
        if (pushMaster != null) 'push_master': pushMaster,
        if (emailMaster != null) 'email_master': emailMaster,
      }));

  /// Whether push notifications are switched on for LifeKit (Firebase set up).
  Future<bool> isPushAvailable() async {
    try {
      final r = await _net.get(Uri.parse('$baseUrl/push/status'));
      final d = await _processResponse(r);
      return d is Map && d['available'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Public: which methods a provider accepts (never bank details).
  Future<Map<String, dynamic>> getProviderPaymentMethods(String userId) async {
    final key = 'pay_methods_$userId';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(Uri.parse('$baseUrl/payment-details/methods/$userId'));
    final data = await _processResponse(response);
    final methods = Map<String, dynamic>.from((data['methods'] as Map?) ?? const {});
    AppCache.instance.set(key, methods, ttl: AppCache.ttlMedium);
    return methods;
  }

  // ── Favourite providers (brief step 7) ──
  /// [{provider_id, full_name, profile_picture_url, saved_at}], newest first.
  Future<List<Map<String, dynamic>>> getFavouriteProviders() async {
    final data = await _authenticatedGet('/favourites');
    return ((data['favourites'] as List?) ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> setFavouriteProvider(String providerId, bool favourite) async {
    if (favourite) {
      await _authenticatedPut('/favourites/$providerId', {});
    } else {
      await _authenticatedDelete('/favourites/$providerId');
    }
  }

  /// How to pay for a booking: {methods, bank?, bank_hidden_reason,
  /// client_marked_paid_at, provider_confirmed_paid_at}.
  Future<Map<String, dynamic>> getBookingPaymentDetails(String bookingId) async =>
      Map<String, dynamic>.from(
          await _authenticatedGet('/payment-details/booking/$bookingId'));

  /// Client: "I've paid". Provider: "Payment received". Only a record.
  Future<Map<String, dynamic>> markBookingPaid(String bookingId) async {
    final data = await _authenticatedPut('/bookings/$bookingId/paid', {});
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
    return Map<String, dynamic>.from(data);
  }

  Future<void> updateBookingStatus(String bookingId, String status) async {
    await _authenticatedPut('/bookings/$bookingId/status', {"status": status});
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
  }

  Future<void> completeBooking(String bookingId) async {
    await _authenticatedPut('/bookings/$bookingId/complete', {});
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
  }

  /// Customer reports a problem. [reasonCode] is not_provided |
  /// not_as_described | other; [photos] are URLs from [uploadDisputePhoto].
  Future<void> openBookingDispute(
    String bookingId, {
    required String reasonCode,
    required String description,
    List<String> photos = const [],
  }) async {
    await _authenticatedPost('/bookings/$bookingId/dispute', {
      'reason_code': reasonCode,
      'description': description,
      'photos': photos,
    });
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
  }

  /// { dispute, can_open, window_closes_at, can_respond }
  Future<Map<String, dynamic>> getBookingDispute(String bookingId) async {
    final r = await _authenticatedGet('/bookings/$bookingId/dispute');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  /// Provider's side of an open dispute (one reply).
  Future<void> respondToDispute(String bookingId, String response, {List<String> photos = const []}) async {
    await _authenticatedPost('/bookings/$bookingId/dispute/response', {
      'response': response,
      'photos': photos,
    });
  }

  Future<String> uploadDisputePhoto(File imageFile) => _uploadFile('disputes', imageFile);

  // ── Identity verification (Didit) ───────────────────────────────────────
  /// Starts (or resumes) the ID + selfie check; returns Didit's hosted URL.
  Future<String> startIdentityVerification({String? language}) async {
    final r = await _authenticatedPost('/kyc/session', {if (language != null) 'language': language});
    final url = r is Map ? r['url'] : null;
    if (url is! String) throw Exception('Could not start verification');
    return url;
  }

  // ── Account checks (email, phone, 18+, provider review) ────────────────
  Future<Map<String, dynamic>> getAccountChecks() async {
    final r = await _authenticatedGet('/account/checks');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> confirmAge() async {
    final r = await _authenticatedPost('/account/age-confirm', {'confirmed': true});
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  /// Returns the normalised number the code was sent to.
  Future<String> sendPhoneCode(String phone, {String? language}) async {
    final r = await _authenticatedPost('/account/phone/send', {
      'phone_number': phone,
      if (language != null) 'language': language,
    });
    return r is Map && r['phone_number'] is String ? r['phone_number'] as String : phone;
  }

  Future<Map<String, dynamic>> checkPhoneCode(String phone, String code) async {
    final r = await _authenticatedPost('/account/phone/check', {'phone_number': phone, 'code': code});
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> submitProviderReview() async {
    final r = await _authenticatedPost('/account/provider/submit', {});
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  // ── Provider compliance (brief tasks 6, 7, 8, 11) ──────────────────────
  Map<String, dynamic> _map(dynamic r) => r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};

  /// { checks, documents, agreement, payout_account }
  Future<Map<String, dynamic>> getProviderCompliance() async => _map(await _authenticatedGet('/provider/compliance'));

  Future<Map<String, dynamic>> setTeachesMinors(bool value) async =>
      _map(await _authenticatedPut('/provider/teaches-minors', {'teaches_minors': value}));

  /// kind: skill_proof | criminal_record | payout_proof. Returns the document.
  Future<Map<String, dynamic>> uploadProviderDocument(
    File file, {
    required String kind,
    String? note,
    String? issuedOn,
  }) {
    return _withNetworkGuard(() async {
      Future<http.Response> send(String token) async {
        final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/provider/documents'))
          ..headers.addAll(_authHeaders(token))
          ..fields['kind'] = kind;
        if (note != null && note.isNotEmpty) request.fields['note'] = note;
        if (issuedOn != null) request.fields['issued_on'] = issuedOn;
        final mime = (lookupMimeType(file.path) ?? 'image/jpeg').split('/');
        request.files.add(await http.MultipartFile.fromPath('file', file.path, contentType: MediaType(mime[0], mime[1])));
        final streamed = await request.send().timeout(const Duration(seconds: 60));
        return http.Response.fromStream(streamed);
      }

      var response = await send(await _requireToken());
      if (_isExpiredLogin(response)) {
        final newToken = await _refreshToken();
        if (newToken == null) throw Exception("Session Expired");
        response = await send(newToken);
      }
      final data = await _processResponse(response);
      return data is Map && data['document'] is Map ? Map<String, dynamic>.from(data['document']) : <String, dynamic>{};
    });
  }

  Future<void> deleteProviderDocument(String id) async => _authenticatedDelete('/provider/documents/$id');

  Future<String?> getProviderDocumentUrl(String id) async => _map(await _authenticatedGet('/provider/documents/$id/url'))['url'] as String?;

  /// { agreement: {title, subtitle, blocks[]}, current_version, signed, needs_signing }
  Future<Map<String, dynamic>> getProviderAgreement() async => _map(await _authenticatedGet('/provider/agreement'));

  Future<Map<String, dynamic>> signProviderAgreement(String fullName) async =>
      _map(await _authenticatedPost('/provider/agreement/sign', {'accepted': true, 'full_name': fullName}));

  Future<String?> getAgreementPdfUrl() async => _map(await _authenticatedGet('/provider/agreement/pdf'))['url'] as String?;

  Future<Map<String, dynamic>> savePayoutAccount({
    required String holderName,
    required String iban,
    required String proofDocumentId,
  }) async =>
      _map(await _authenticatedPut('/provider/payout-account', {
        'holder_name': holderName,
        'iban': iban,
        'proof_document_id': proofDocumentId,
      }));

  /// month: YYYY-MM (Tbilisi). { month, bookings[], payouts[], totals }
  Future<Map<String, dynamic>> getProviderStatement(String month) async =>
      _map(await _authenticatedGet('/provider/statement?month=$month'));

  /// { status: none|pending|review|approved|rejected|expired, document_rejected }
  Future<Map<String, dynamic>> getIdentityStatus() async {
    final r = await _authenticatedGet('/kyc/status');
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{'status': 'none'};
  }

  Future<Map<String, dynamic>> getReviews(String serviceId) async {
    return await _authenticatedGet('/reviews/$serviceId');
  }

  Future<void> submitReview({
    required String bookingId,
    required String serviceId,
    required String revieweeId,
    required String reviewerRole, // 'client' or 'provider'
    required int rating,
    required String comment,
  }) async {
    await _authenticatedPost('/reviews', {
      "booking_id": bookingId,
      "service_id": serviceId,
      "reviewee_id": revieweeId,
      "reviewer_role": reviewerRole,
      "rating": rating,
      "comment": comment,
    });
  }

  // ===========================================================================
  // WALLET & PAYMENTS
  // ===========================================================================

  Future<Map<String, dynamic>> getWallet() async {
    const key = 'wallet';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/wallet');
    AppCache.instance.set(key, data, ttl: AppCache.ttlLong);
    return data;
  }

  Future<Map<String, dynamic>> onboardStripeConnect() async {
    return await _authenticatedPost('/wallet/onboard-connect', {});
  }

  Future<Map<String, dynamic>> getStripeLoginLink() async {
    return await _authenticatedPost('/wallet/login-link', {});
  }

  Future<void> withdrawFromWallet(double amount) async {
    await _authenticatedPost('/wallet/withdraw', {"amount": amount});
    AppCache.instance.invalidate('wallet');
  }

  Future<Map<String, dynamic>> initDeposit(double amount) async {
    return await _authenticatedPost('/wallet/deposit', {"amount": amount});
  }

  Future<void> confirmDeposit(String paymentIntentId) async {
    await _authenticatedPost('/wallet/confirm-deposit', {
      "paymentIntentId": paymentIntentId,
    });
    AppCache.instance.invalidate('wallet');
  }

  // ===========================================================================
  // NOTIFICATIONS
  // ===========================================================================

  Future<List<dynamic>> getNotifications() async {
    const key = 'notifications';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result =
        (await _authenticatedGet('/users/notifications'))['notifications'] ??
        [];
    AppCache.instance.set(key, result, ttl: const Duration(seconds: 45));
    return result;
  }

  Future<void> markNotificationRead(String id) async {
    await _authenticatedPut('/users/notifications/$id/read', {});
    AppCache.instance.invalidate('notifications');
    AppCache.instance.invalidate('unread_counts');
  }

  Future<void> markAllNotificationsRead() async {
    await _authenticatedPut('/users/notifications/read-all', {});
    AppCache.instance.invalidate('notifications');
    AppCache.instance.invalidate('unread_counts');
  }

  Future<void> deleteNotification(String id) async {
    await _authenticatedDelete('/users/notifications/$id');
    AppCache.instance.invalidate('notifications');
    AppCache.instance.invalidate('unread_counts');
  }

  // ===========================================================================
  // CHAT
  // ===========================================================================

  Future<List<dynamic>> getConversations() async {
    const key = 'conversations';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result = (await _authenticatedGet('/chats'))['conversations'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlShort);
    return result;
  }

  Future<List<dynamic>> getMessages(String bookingId) async {
    return (await _authenticatedGet('/chats/$bookingId'))['messages'] ?? [];
  }

  Future<void> markChatAsRead(String bookingId) async {
    await _authenticatedPut('/chats/$bookingId/read', {});
    // Drop the cached list and badge counts, or the chat keeps showing as
    // unread until the cache expires.
    AppCache.instance.invalidate('conversations');
    AppCache.instance.invalidate('unread_counts');
  }

  /// Returns true when contact details in the message were hidden (the
  /// booking isn't confirmed yet).
  Future<bool> sendMessage(String bookingId, String content, {String? imageUrl}) async {
    final r = await _authenticatedPost('/chats/message', {
      "booking_id": bookingId,
      "content": content,
      if (imageUrl != null) "image_url": imageUrl,
    });
    AppCache.instance.invalidate('conversations');
    return r is Map && r['masked'] == true;
  }

  // ---------------------------------------------------------------------------
  // "Ask a question" before booking (contact details are hidden by the server)
  // ---------------------------------------------------------------------------

  /// Opens (or reopens) the question thread with a listing's provider.
  Future<Map<String, dynamic>> startEnquiry(String serviceId) async {
    final r = await _authenticatedPost('/enquiries', {'service_id': serviceId});
    return Map<String, dynamic>.from((r as Map)['enquiry'] as Map);
  }

  Future<List<dynamic>> getEnquiries() async {
    final r = await _authenticatedGet('/enquiries');
    return (r is Map ? r['enquiries'] as List? : null) ?? [];
  }

  Future<List<dynamic>> getEnquiryMessages(String enquiryId) async {
    final r = await _authenticatedGet('/enquiries/$enquiryId/messages');
    return (r is Map ? r['messages'] as List? : null) ?? [];
  }

  /// Returns { message, masked }.
  Future<Map<String, dynamic>> sendEnquiryMessage(String enquiryId, String content) async {
    final r = await _authenticatedPost('/enquiries/$enquiryId/messages', {'content': content});
    return r is Map ? Map<String, dynamic>.from(r) : <String, dynamic>{};
  }

  Future<String> uploadChatImage(File imageFile) => _uploadFile('chats', imageFile);

  // ===========================================================================
  // SKILL SWAP
  // ===========================================================================

  Future<Map<String, dynamic>> createSwapRequest({
    required String proposerServiceId,
    required String targetUserId,
    String? targetServiceId,
    String? targetCategoryId,
    String? targetCategoryName,
    String serviceType = 'Default',
    String? notes,
    String? scheduledTime,
    double aiMatchScore = 0,
    String aiMatchReason = '',
    Map<String, dynamic>? terms,
  }) async {
    final result = await _authenticatedPost('/swap-requests', {
      ...?terms,
      'proposer_service_id': proposerServiceId,
      'target_user_id': targetUserId,
      if (targetServiceId != null) 'target_service_id': targetServiceId,
      if (targetCategoryId != null) 'target_category_id': targetCategoryId,
      if (targetCategoryName != null)
        'target_category_name': targetCategoryName,
      'service_type': serviceType,
      if (notes != null) 'notes': notes,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
      'ai_match_score': aiMatchScore,
      'ai_match_reason': aiMatchReason,
    });
    AppCache.instance.invalidate('outgoing_swaps');
    return result;
  }

  Future<List<dynamic>> getIncomingSwaps() async {
    const key = 'incoming_swaps';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result =
        (await _authenticatedGet('/swap-requests/incoming'))['swaps'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  Future<List<dynamic>> getOutgoingSwaps() async {
    const key = 'outgoing_swaps';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final result =
        (await _authenticatedGet('/swap-requests/outgoing'))['swaps'] ?? [];
    AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  Future<List<dynamic>> getSwapBoard() async {
    return (await _authenticatedGet('/swap-requests/board'))['board'] ?? [];
  }

  /// How many skill swaps this person has completed (a trust signal).
  Future<int> getSwapsCompleted(String userId) async {
    final r = await _authenticatedGet('/swap-requests/stats/$userId');
    return (r['swaps_completed'] as num?)?.toInt() ?? 0;
  }

  Future<List<dynamic>> getSwapAvailableServices() async {
    return (await _authenticatedGet(
          '/swap-requests/available-services',
        ))['services'] ??
        [];
  }

  Future<List<dynamic>> getAiRankedSwapBoard() async {
    return (await _authenticatedGet(
          '/swap-requests/board/ai-ranked',
        ))['board'] ??
        [];
  }

  Future<Map<String, dynamic>> getSwapRequest(String swapId) async {
    return (await _authenticatedGet('/swap-requests/$swapId'))['swap'] ?? {};
  }

  Future<Map<String, dynamic>> getBookingById(String bookingId) async {
    return (await _authenticatedGet('/bookings/$bookingId'))['booking'] ?? {};
  }

  Future<Map<String, dynamic>> acceptSwap(
    String swapId, {
    String? targetServiceId,
    String? scheduledTime,
  }) async {
    final result = await _authenticatedPut('/swap-requests/$swapId/accept', {
      if (targetServiceId != null) 'target_service_id': targetServiceId,
      if (scheduledTime != null) 'scheduled_time': scheduledTime,
    });
    AppCache.instance.invalidate('incoming_swaps');
    AppCache.instance.invalidate('outgoing_swaps');
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
    return result;
  }

  void _swapsChanged() {
    AppCache.instance.invalidate('incoming_swaps');
    AppCache.instance.invalidate('outgoing_swaps');
    AppCache.instance.invalidate('client_bookings');
    AppCache.instance.invalidate('provider_requests');
  }

  Future<void> declineSwap(String swapId, {String? reason}) async {
    await _authenticatedPut('/swap-requests/$swapId/decline', {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    _swapsChanged();
  }

  /// Either person, any time before the swap is done. Open sessions are
  /// cancelled with it.
  Future<void> cancelSwap(String swapId, {String? reason}) async {
    await _authenticatedPut('/swap-requests/$swapId/cancel', {
      if (reason != null && reason.isNotEmpty) 'reason': reason,
    });
    _swapsChanged();
  }

  /// Counter offer: change services, times, places or lengths of either half.
  /// [askedInstead] marks it as "can you offer this instead?".
  Future<Map<String, dynamic>> counterSwap(
    String swapId,
    Map<String, dynamic> terms, {
    String? note,
    bool askedInstead = false,
  }) async {
    final r = await _authenticatedPut('/swap-requests/$swapId/counter', {
      ...terms,
      if (note != null && note.isNotEmpty) 'note': note,
      if (askedInstead) 'kind': 'asked_instead',
    });
    _swapsChanged();
    return (r is Map ? r['swap'] : null) as Map<String, dynamic>? ?? {};
  }

  /// Returns true when contact details were hidden (offer not agreed yet).
  Future<bool> sendSwapNote(String swapId, String note) async {
    final r = await _authenticatedPost('/swap-requests/$swapId/note', {'note': note});
    _swapsChanged();
    return r is Map && r['masked'] == true;
  }

  /// My wants list (skills I'm looking for).
  Future<List<dynamic>> getMySwapWants() async {
    return (await _authenticatedGet('/swap-requests/wants'))['wants'] ?? [];
  }

  Future<List<dynamic>> getSwapWantsOf(String userId) async {
    return (await _authenticatedGet('/swap-requests/wants/of/$userId'))['wants'] ?? [];
  }

  Future<Map<String, dynamic>> addSwapWant(String label, {String? categoryId}) async {
    final r = await _authenticatedPost('/swap-requests/wants', {
      'label': label,
      if (categoryId != null) 'category_id': categoryId,
    });
    return (r['want'] as Map?)?.cast<String, dynamic>() ?? {};
  }

  Future<void> removeSwapWant(String wantId) async {
    await _authenticatedDelete('/swap-requests/wants/$wantId');
  }

  Future<List<dynamic>> getAiSkillSwapMatches({
    required String myServiceId,
    required String targetCategoryId,
  }) async {
    return (await _authenticatedPost('/ai/skill-swap-matches', {
          'my_service_id': myServiceId,
          'target_category_id': targetCategoryId,
        }))['matches'] ??
        [];
  }

  static const feedPageSize = 20;

  /// One page of the ranked feed. Only the first page is cached; [force]
  /// skips the cache (pull-to-refresh).
  /// [tag] filters by post topic (skill_offer, tip, swap, looking_for, service).
  Future<List<dynamic>> getFeeds({int offset = 0, bool force = false, String? tag}) async {
    final key = tag == null ? 'feeds' : 'feeds_$tag';
    if (offset == 0 && !force) {
      final cached = AppCache.instance.get<List<dynamic>>(key);
      if (cached != null) return cached;
    }
    final tagQuery = tag == null ? '' : '&tag=${Uri.encodeQueryComponent(tag)}';
    final data = await _authenticatedGet('/feeds/posts?limit=$feedPageSize&offset=$offset$tagQuery');
    final result = data is List ? data : [];
    if (offset == 0) AppCache.instance.set(key, result, ttl: AppCache.ttlMedium);
    return result;
  }

  Future<String> uploadPostImage(File imageFile) => _uploadFile('posts', imageFile);

  Future<String> uploadGroupImage(File imageFile) => _uploadFile('groups', imageFile);

  Future<Map<String, dynamic>> createPost({
    required String content,
    String? title,
    List<String>? imageUrls,
    String tag = 'general',
  }) async {
    final safeUrls = (imageUrls ?? []).take(3).toList();
    final result = await _authenticatedPost('/feeds/posts', {
      'content': content,
      if (title != null && title.isNotEmpty) 'title': title,
      if (safeUrls.isNotEmpty) 'image_url': safeUrls.first,
      if (safeUrls.isNotEmpty) 'image_urls': safeUrls,
      'tag': tag,
    });
    AppCache.instance.invalidate('feeds');
    return result is Map<String, dynamic> ? result : {};
  }

  Future<List<dynamic>> getEvents() async {
    const key = 'events';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(Uri.parse('$baseUrl/feeds/events'));
    final result = await _processResponse(response);
    final list = result is List ? result : [];
    AppCache.instance.set(key, list, ttl: AppCache.ttlMedium);
    return list;
  }

  Future<Map<String, dynamic>> buyEventTicket({
    required String eventId,
    required int quantity,
    required double totalPrice,
  }) async {
    final result = await _authenticatedPost('/events/buy-ticket', {
      "event_id": eventId,
      "quantity": quantity,
      "total_price": totalPrice,
    });
    AppCache.instance.invalidate('wallet');
    return result;
  }

  /// [liked]: the state the user wants (the UI updates instantly). The server
  /// sets exactly that, so quick repeated taps can't double-toggle.
  Future<Map<String, dynamic>> toggleLike(String postId, {bool? liked}) async {
    final result = await _authenticatedPost(
        '/feeds/posts/$postId/like', {if (liked != null) 'liked': liked});
    return result is Map<String, dynamic> ? result : {};
  }

  Future<Map<String, dynamic>> shareServiceToFeed(String serviceId) async {
    final result = await _authenticatedPost(
      '/feeds/posts/share-service/$serviceId',
      {},
    );
    return result is Map<String, dynamic> ? result : {};
  }

  Future<List<dynamic>> getComments(String postId) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/feeds/posts/$postId/comments'),
    );
    return await _processResponse(response);
  }

  /// [parentId]: reply to that comment (one level of replies).
  Future<dynamic> postComment(String postId, String content, {String? parentId}) async {
    return await _authenticatedPost('/feeds/posts/$postId/comments', {
      "content": content,
      if (parentId != null) "parent_id": parentId,
    });
  }

  // ─────────────────────────────────────────────
  // EVENT SOCIAL (likes + comments)
  // ─────────────────────────────────────────────

  Future<Map<String, dynamic>> getEventMeta(String eventId) async {
    return await _authenticatedGet('/feeds/events/$eventId/meta');
  }

  Future<void> toggleEventLike(String eventId) async {
    await _authenticatedPost('/feeds/events/$eventId/like', {});
  }

  Future<List<dynamic>> getEventComments(String eventId) async {
    final data = await _authenticatedGet('/feeds/events/$eventId/comments');
    return data is List ? data : [];
  }

  Future<void> postEventComment(String eventId, String content) async {
    await _authenticatedPost('/feeds/events/$eventId/comments', {
      "content": content,
    });
  }

  Future<void> changePassword(String oldPassword, String newPassword) async {
    await _authenticatedPut('/auth/update-password', {
      "current_password": oldPassword,
      "new_password": newPassword,
    });
  }

  Future<void> forgotPassword(String email, {String? language}) async {
    await _withNetworkGuard(() async {
      final response = await _net.post(
        Uri.parse('$baseUrl/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          "email": email,
          "source": "mobile",
          if (language != null) "language": language,
        }),
      );
      await _processResponse(response);
    });
  }

  /// Saves OAuth tokens from a Supabase social sign-in.
  Future<void> saveOAuthTokens(String accessToken, String refreshToken) async {
    await _saveTokens(accessToken, refreshToken);
    await _markSignedIn();
  }

  /// Upserts the profile row for a social (OAuth) user.
  Future<void> ensureSocialProfile(String accessToken) async {
    try {
      await http
          .post(
            Uri.parse('$baseUrl/auth/ensure-social-profile'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $accessToken',
            },
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      // Non-blocking — profile creation failures don't stop sign-in
    }
  }

  // Places (Google when the server has a key, else OpenStreetMap).
  // Coordinates are snapped to the server's ~5 km grid so nearby users share
  // the same cached answer (Google bills per request).
  String _placesAt(double lat, double lng) {
    String s(double v) => ((v / 0.05).round() * 0.05).toStringAsFixed(2);
    return 'lat=${s(lat)}&lng=${s(lng)}&lang=$_lang';
  }

  Future<List<dynamic>> getNearbyPlaces(double lat, double lng, {String category = 'all'}) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/places/nearby?${_placesAt(lat, lng)}&category=$category'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['places'] ?? [];
  }

  Future<List<dynamic>> getPopularPlaces(double lat, double lng) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/places/popular?${_placesAt(lat, lng)}'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['places'] ?? [];
  }

  /// Curated rows (top rated, open now, cafés, food, sights, nightlife…) and
  /// the area they are in: {collections: [...], area: {city, country}}.
  Future<Map<String, dynamic>> getPlacesDiscover(double lat, double lng) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/places/discover?${_placesAt(lat, lng)}'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return {
      'collections': (data['collections'] as List?) ?? const [],
      'area': data['area'],
    };
  }

  /// Full Google details: photos, reviews, hours, phone, amenities.
  Future<Map<String, dynamic>?> getPlaceDetails(String placeId) async {
    final response = await _net.get(
      Uri.parse('$baseUrl/places/g/${Uri.encodeComponent(placeId)}?lang=$_lang'),
      headers: _langHeader(),
    );
    final data = await _processResponse(response);
    return data['place'] as Map<String, dynamic>?;
  }

  Future<List<dynamic>> getGroups() async {
    const key = 'groups';
    final cached = AppCache.instance.get<List<dynamic>>(key);
    if (cached != null) return cached;
    final response = await _net.get(Uri.parse('$baseUrl/feeds/groups'));
    final result = await _processResponse(response);
    final list = result is List ? result : [];
    AppCache.instance.set(key, list, ttl: AppCache.ttlMedium);
    return list;
  }

  /// Joins a public group. For a private group this sends a join request
  /// instead and returns true (an admin approves it).
  Future<bool> joinGroup(String groupId) async {
    final res = await _authenticatedPost('/feeds/groups/$groupId/join', {});
    AppCache.instance.invalidate('groups');
    return res is Map && res['requested'] == true;
  }

  /// Pending join requests for a private group (group admins).
  Future<List<dynamic>> getGroupJoinRequests(String groupId) async {
    final res = await _authenticatedGet('/feeds/groups/$groupId/requests');
    return res is List ? res : const [];
  }

  Future<void> answerGroupJoinRequest(String groupId, String userId, {required bool approve}) async {
    await _authenticatedPost('/feeds/groups/$groupId/requests/$userId/${approve ? 'approve' : 'decline'}', {});
  }

  Future<void> cancelGroupJoinRequest(String groupId) async {
    await _authenticatedDelete('/feeds/groups/$groupId/request');
  }

  Future<void> createGroup({
    required String name,
    required String description,
    String? imageUrl,
    bool anyoneCanPost = true,
  }) async {
    await _authenticatedPost('/feeds/groups', {
      "name": name,
      "description": description,
      "image_url": imageUrl,
      "anyone_can_post": anyoneCanPost,
    });
  }
  // Future<List<dynamic>> getGroupPosts(String groupId) async {
  //   final response = await _net.get(
  //     Uri.parse('$baseUrl/feeds/groups/$groupId/posts'),
  //   );
  //   return _processResponse(response);
  // }

  Future<void> updateGroupSettings(String groupId, bool anyoneCanPost) async {
    await _authenticatedPut('/feeds/groups/$groupId/settings', {
      "anyone_can_post": anyoneCanPost,
    });
  }

  Future<void> removeGroupMember(String groupId, String targetUserId) async {
    await _authenticatedDelete('/feeds/groups/$groupId/members/$targetUserId');
  }

  Future<Map<String, dynamic>> getGroupDetail(String groupId) async {
    return await _authenticatedGet('/feeds/groups/$groupId');
  }

  Future<List<dynamic>> getGroupPosts(String groupId) async {
    return await _authenticatedGet('/feeds/groups/$groupId/posts');
  }

  Future<void> createGroupPost(
    String groupId,
    String content,
    String? imageUrl, {
    String? serviceId,
    String? parentId,
  }) async {
    await _authenticatedPost('/feeds/groups/$groupId/posts', {
      "content": content,
      "image_url": imageUrl,
      "service_id": serviceId,
      "parent_id": parentId,
    });
  }

  // NEW/CORRECT
  Future<List<dynamic>> getGroupMembers(String groupId) async {
    // _authenticatedGet automatically adds the Bearer Token for you
    return await _authenticatedGet('/feeds/groups/$groupId/members');
  }

  Future<void> toggleMemberAdmin(
    String groupId,
    String userId,
    bool status,
  ) async {
    // Use a specific route or update the membership record
    await _authenticatedPut('/feeds/groups/$groupId/members/$userId/admin', {
      "is_admin": status,
    });
  }

  Future<void> kickMember(String groupId, String userId) async {
    await _authenticatedDelete('/feeds/groups/$groupId/members/$userId');
  }

  Future<void> toggleGroupPostLike(String postId) async {
    await _authenticatedPost('/feeds/groups/posts/$postId/like', {});
  }

  Future<List<dynamic>> getGroupPostComments(String postId) async {
    final response = await _authenticatedGet(
      '/feeds/groups/posts/$postId/comments',
    );
    return response;
  }

  Future<void> postGroupComment(String postId, String content) async {
    await _authenticatedPost('/feeds/groups/posts/$postId/comments', {
      "content": content,
    });
  }

  Future<void> leaveGroup(String groupId) async {
    await _authenticatedDelete('/feeds/groups/$groupId/leave');
  }

  // 1. Toggle Admin Status for a member
  Future<void> toggleGroupAdmin(
    String groupId,
    String userId,
    bool isAdmin,
  ) async {
    await _authenticatedPut('/feeds/groups/$groupId/members/$userId/admin', {
      "is_admin": isAdmin,
    });
  }

  // 2. Permanently delete a group (Creator only)
  Future<void> deleteGroup(String groupId) async {
    await _authenticatedDelete('/feeds/groups/$groupId');
    AppCache.instance.invalidate('groups');
  }

  // 3. Update group profile (name, description, image_url, anyone_can_post, is_private)
  Future<Map<String, dynamic>> updateGroup(
    String groupId, {
    String? name,
    String? description,
    String? imageUrl,
    bool? anyoneCanPost,
    bool? isPrivate,
  }) async {
    final body = <String, dynamic>{};
    if (name != null) body['name'] = name;
    if (description != null) body['description'] = description;
    if (imageUrl != null) body['image_url'] = imageUrl;
    if (anyoneCanPost != null) body['anyone_can_post'] = anyoneCanPost;
    if (isPrivate != null) body['is_private'] = isPrivate;
    final result = await _authenticatedPut('/feeds/groups/$groupId', body);
    return result is Map<String, dynamic> ? result : {};
  }

  // Delete a group post
  Future<void> deleteGroupPost(String postId) async {
    await _authenticatedDelete('/feeds/groups/posts/$postId');
  }

  // Delete a feed post (owner or admin)
  Future<void> deletePost(String postId) async {
    await _authenticatedDelete('/feeds/posts/$postId');
    AppCache.instance.invalidate('feeds');
  }

  // Delete own comment on a feed post
  Future<void> deleteComment(String postId, String commentId) async {
    await _authenticatedDelete('/feeds/posts/$postId/comments/$commentId');
  }

  // Delete own comment on a group post
  Future<void> deleteGroupComment(String postId, String commentId) async {
    await _authenticatedDelete(
      '/feeds/groups/posts/$postId/comments/$commentId',
    );
  }

  // Saved posts (bookmarks)
  Future<Map<String, dynamic>> toggleBookmark(String postId, {bool? saved}) async {
    final result = await _authenticatedPost('/feeds/toggle-bookmark', {
      "postId": postId,
      if (saved != null) "saved": saved,
    });
    return result is Map<String, dynamic> ? result : {};
  }

  Future<List<dynamic>> getSavedPosts() async {
    final data = await _authenticatedGet('/feeds/saved-posts');
    return data is List ? data : [];
  }

  // Helper to get the logged-in user's ID
  Future<String?> getCurrentUserId() async {
    try {
      final profileData = await getUserProfile();
      return profileData['profile']['id'];
    } catch (e) {
      debugPrint("Error getting current user ID: $e");
      return null;
    }
  }

  Future<void> requestNewCategory(String name, String description) async {
    await _authenticatedPost('/services/request-category', {
      "category_name": name,
      "description": description,
    });
  }

  // ===========================================================================
  // AI — Module 2.4: Service Creation Assistant
  // ===========================================================================

  Future<Map<String, dynamic>> generateServiceWithAI(String prompt) async {
    return await _authenticatedPost('/ai/generate-service', {"prompt": prompt});
  }

  // AI Swap Proposal Generator — Pro/Business only
  Future<String> generateSwapProposal({
    required String myServiceTitle,
    required String targetServiceTitle,
    required String targetUserName,
  }) async {
    final data = await _authenticatedPost('/ai/generate-swap-proposal', {
      'my_service_title': myServiceTitle,
      'target_service_title': targetServiceTitle,
      'target_user_name': targetUserName,
    });
    return (data['proposal'] as String?) ?? '';
  }

  // Module 2.1 — LifeKit AI Assistant (core chat engine)
  Future<Map<String, dynamic>> sendAiChatMessage(
    String message,
    List<Map<String, String>> history,
  ) async {
    return await _authenticatedPost('/ai/chat', {
      "message": message,
      "history": history,
    });
  }

  // Module 2.2 — AI Onboarding Engine
  Future<Map<String, dynamic>> generateOnboardingPlan(
    String goals,
    String skills,
    String interests,
  ) async {
    return await _authenticatedPost('/ai/onboarding-plan', {
      "goals": goals,
      "skills": skills,
      "interests": interests,
    });
  }

  // Module 2.3 — AI Opportunity Engine
  Future<Map<String, dynamic>> getAiOpportunities() async {
    const key = 'ai_opportunities';
    final cached = AppCache.instance.get<Map<String, dynamic>>(key);
    if (cached != null) return cached;
    final data = await _authenticatedGet('/ai/opportunities');
    AppCache.instance.set(key, data, ttl: const Duration(minutes: 10));
    return data;
  }

  // Module 2.5/2.6 — AI Discovery Engine (cached 6h — each call costs an AI request)
  Future<Map<String, dynamic>> getAiDiscovery({bool force = false}) async {
    final key = 'ai_discovery_$_lang';
    if (!force) {
      final cached = AppCache.instance.get<Map<String, dynamic>>(key);
      if (cached != null) return cached;
    }
    final data = await _authenticatedGet('/ai/discovery');
    AppCache.instance.set(key, data, ttl: const Duration(hours: 6));
    return data;
  }

  /// Runs [fetch] at most once per day per user + language, keeping the
  /// result on the device. Used for AI content that only changes daily.
  Future<Map<String, dynamic>> _oncePerDay(
    String name,
    Future<dynamic> Function() fetch,
  ) async {
    final now = DateTime.now();
    final user = await getCurrentUserId() ?? 'anon';
    final key =
        'daily_${name}_${user}_${_lang}_${now.year}-${now.month}-${now.day}';
    final prefs = await SharedPreferences.getInstance();
    final hit = prefs.getString(key);
    if (hit != null) {
      try {
        return Map<String, dynamic>.from(jsonDecode(hit) as Map);
      } catch (_) {}
    }
    final raw = await fetch();
    final data = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    // Drop earlier days for this item so storage doesn't grow.
    final stale = prefs
        .getKeys()
        .where((k) => k.startsWith('daily_${name}_') && k != key)
        .toList();
    for (final k in stale) {
      await prefs.remove(k);
    }
    await prefs.setString(key, jsonEncode(data));
    return data;
  }

  /// Marks a day of Gracy's 7-day plan done (or not). Returns the updated
  /// plan in the user's language.
  Future<List<dynamic>> setPlanDayDone(int day, bool done) async {
    final data = await _authenticatedPost('/users/onboarding-plan/progress', {
      'day': day,
      'done': done,
    });
    AppCache.instance.invalidate('user_profile');
    return (data['onboarding_plan'] as List?) ?? const [];
  }

  // Home greeting bubble — one AI call per user per day.
  Future<String> getAiGreeting() async {
    final data = await _oncePerDay(
      'greeting',
      () => _authenticatedGet('/ai/greeting?hour=${DateTime.now().hour}'),
    );
    return (data['message'] ?? '').toString();
  }

  // Module 2.5/2.7 — AI City Pulse (one per user per day)
  Future<Map<String, dynamic>> getCityPulse({
    double? lat,
    double? lng,
    required String city,
    required String localTime,
  }) {
    return _oncePerDay(
      'city_pulse',
      () => _authenticatedPost('/ai/city-pulse', {
        'lat': lat,
        'lng': lng,
        'city': city,
        'local_time': localTime,
      }),
    );
  }
}
