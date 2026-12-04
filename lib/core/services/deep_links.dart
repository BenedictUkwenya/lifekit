import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';

/// Group invite links: `https://www.lifekithub.com/g/<id>` (shared from the
/// app) and `lifekit://group/<id>` (the website's "Open in LifeKit" button).
///
/// The id waits in [pendingGroupId] until the signed-in home screen takes it,
/// so a link that launches the app before login still lands on the group.
class DeepLinks {
  DeepLinks._();
  static final DeepLinks instance = DeepLinks._();

  final ValueNotifier<String?> pendingGroupId = ValueNotifier<String?>(null);
  StreamSubscription<Uri>? _sub;

  static const webBase = 'https://www.lifekithub.com';
  static String groupInviteUrl(String groupId) => '$webBase/g/$groupId';

  static final _uuid = RegExp(r'^[0-9a-fA-F-]{36}$');

  /// Group id from an invite link, or null for anything else (auth callbacks
  /// on io.supabase.lifekit:// are left to Supabase).
  static String? groupIdFrom(Uri uri) {
    String? id;
    if (uri.scheme == 'lifekit' && uri.host == 'group' && uri.pathSegments.isNotEmpty) {
      id = uri.pathSegments.first;
    } else if ((uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.endsWith('lifekithub.com') &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments.first == 'g') {
      id = uri.pathSegments[1];
    }
    return (id != null && _uuid.hasMatch(id)) ? id : null;
  }

  Future<void> start() async {
    if (_sub != null) return;
    final links = AppLinks();
    try {
      final initial = await links.getInitialLink();
      if (initial != null) _handle(initial);
    } catch (_) {
      // No launch link (or the platform doesn't support it).
    }
    _sub = links.uriLinkStream.listen(_handle, onError: (_) {});
  }

  void _handle(Uri uri) {
    final id = groupIdFrom(uri);
    if (id != null) pendingGroupId.value = id;
  }

  /// Returns and clears the waiting group id.
  String? take() {
    final id = pendingGroupId.value;
    pendingGroupId.value = null;
    return id;
  }
}
