import '../../l10n/app_localizations.dart';

/// "45 ₾", "30 ₾ · per hour" — a listing service's price as customers see it
/// (per service is the default and isn't spelled out).
String optionPriceText(AppLocalizations l10n, Map opt) {
  final p = double.tryParse('${opt['price']}') ?? 0;
  final price = p == p.roundToDouble() ? p.toInt().toString() : p.toStringAsFixed(2);
  final unit = switch ('${opt['unit']}') {
    'hour' => l10n.lsUnitHour,
    'session' => l10n.lsUnitSession,
    _ => null,
  };
  return unit == null ? '$price ₾' : '$price ₾ · $unit';
}

/// The provider's optional note on a service, or null.
String? optionNote(Map opt) {
  final n = '${opt['note'] ?? ''}'.trim();
  return n.isEmpty ? null : n;
}
