import 'package:flutter/material.dart';

import '../../core/services/api_service.dart';
import '../../core/utils/error_handler.dart';
import '../../core/widgets/app_toast.dart';
import 'screens/edit_service_screen.dart';

/// Starts a listing in a main category (brief, Dec 2026): one listing per
/// category, where the provider adds suggested or custom services, each with
/// its own price. Creates the draft and opens the editor.
///
/// Returns what the editor returned, or {"plan_limit": true, "message": …}
/// when the provider's plan has no room for another listing.
Future<dynamic> startListing(
  BuildContext context, {
  required String categoryId,
  Map<String, dynamic>? prefill,
}) async {
  final nav = Navigator.of(context);
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => const Center(child: CircularProgressIndicator()),
  );
  try {
    final response = await ApiService().createDraftServices([categoryId]);
    nav.pop(); // the progress dialog
    final created = (response['services'] as List?) ?? const [];
    if (created.isEmpty) return null;
    final service = Map<String, dynamic>.from(created.first as Map);
    prefill?.forEach((k, v) {
      if (v != null) service[k] = v;
    });
    return nav.push(MaterialPageRoute(builder: (_) => EditServiceScreen(service: service)));
  } catch (e) {
    nav.pop();
    if (e is ApiException && e.statusCode == 403) {
      return {"plan_limit": true, "message": e.message};
    }
    if (context.mounted) AppToast.error(context, appErrorMessage(context, e));
    return null;
  }
}
