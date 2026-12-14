import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'api_service.dart';

/// Where the user is, for Places: GPS when allowed, otherwise the rough
/// location of their connection (from our server), otherwise Tbilisi.
/// So someone in Lagos sees Lagos and someone in Tbilisi sees Tbilisi.
class AppLocation {
  AppLocation._();

  static const _tbilisi = AppLocationResult(41.7151, 44.8271, source: 'default');
  static const _prefsKey = 'app_location_v1';
  static AppLocationResult? _session;
  static Future<AppLocationResult>? _inFlight;

  /// Last known answer straight away (for instant first paint), or null.
  static Future<AppLocationResult?> cached() async {
    if (_session != null) return _session;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null) return null;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return AppLocationResult(
        (j['lat'] as num).toDouble(),
        (j['lng'] as num).toDouble(),
        city: j['city'] as String?,
        source: 'cache',
      );
    } catch (_) {
      return null;
    }
  }

  /// Resolve the location. [ask] shows the permission prompt if needed
  /// (only on the Places screen; Home and Explore never prompt).
  static Future<AppLocationResult> current({bool ask = false}) {
    if (_session != null && (!ask || _session!.isGps)) return Future.value(_session);
    return _inFlight ??= _resolve(ask).whenComplete(() => _inFlight = null);
  }

  static Future<AppLocationResult> _resolve(bool ask) async {
    final gps = await _gps(ask);
    final result = gps ?? await _fromConnection() ?? _tbilisi;
    _session = result;
    if (result.source != 'default') {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefsKey, jsonEncode({'lat': result.lat, 'lng': result.lng, 'city': result.city}));
      } catch (_) {}
    }
    return result;
  }

  static Future<AppLocationResult?> _gps(bool ask) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied && ask) perm = await Geolocator.requestPermission();
      if (perm != LocationPermission.always && perm != LocationPermission.whileInUse) return null;
      final last = await Geolocator.getLastKnownPosition();
      final pos = last ??
          await Geolocator.getCurrentPosition(
            desiredAccuracy: LocationAccuracy.low,
            timeLimit: const Duration(seconds: 5),
          );
      return AppLocationResult(pos.latitude, pos.longitude, source: 'gps');
    } catch (_) {
      return null;
    }
  }

  static Future<AppLocationResult?> _fromConnection() async {
    try {
      final res = await http
          .get(Uri.parse('${ApiService().baseUrl}/places/where'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      final lat = (j['lat'] as num?)?.toDouble();
      final lng = (j['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return AppLocationResult(lat, lng, city: j['city'] as String?, source: 'ip');
    } catch (_) {
      return null;
    }
  }
}

class AppLocationResult {
  final double lat;
  final double lng;
  final String? city;
  final String source; // gps | ip | cache | default
  const AppLocationResult(this.lat, this.lng, {this.city, required this.source});

  bool get isGps => source == 'gps';
}
