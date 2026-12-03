import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../l10n/app_localizations.dart';
import '../constants/app_colors.dart';
import '../constants/countries.dart';
import '../services/country_service.dart';

/// A provider's nationality flag. Renders nothing when no nationality is set,
/// so it can be dropped next to any name.
class NationalityFlag extends StatelessWidget {
  final String? code;
  final double size;

  const NationalityFlag(this.code, {super.key, this.size = 16});

  @override
  Widget build(BuildContext context) {
    final c = countryByCode(code);
    if (c == null) return const SizedBox.shrink();
    final lang = Localizations.localeOf(context).languageCode;
    return Tooltip(
      message: c.name(lang),
      child: Semantics(
        label: c.name(lang),
        child: Text(
          CountryService.flagEmoji(c.code),
          style: TextStyle(fontSize: size, height: 1.1),
        ),
      ),
    );
  }
}

/// Bottom sheet to choose a nationality. Returns the ISO code, '' to clear,
/// or null when dismissed.
Future<String?> showNationalityPicker(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _NationalitySheet(current: current),
  );
}

class _NationalitySheet extends StatefulWidget {
  final String? current;
  const _NationalitySheet({this.current});

  @override
  State<_NationalitySheet> createState() => _NationalitySheetState();
}

class _NationalitySheetState extends State<_NationalitySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final q = _q.trim().toLowerCase();
    final list = kCountries.where((c) {
      if (q.isEmpty) return true;
      return c.name(lang).toLowerCase().contains(q) ||
          c.en.toLowerCase().contains(q) ||
          c.code.toLowerCase() == q;
    }).toList()
      ..sort((a, b) => a.name(lang).compareTo(b.name(lang)));
    // Georgia first: it's the home market.
    final ge = list.indexWhere((c) => c.code == 'GE');
    if (ge > 0 && q.isEmpty) list.insert(0, list.removeAt(ge));

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.8,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              l10n.nationalityLabel,
              style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              autofocus: false,
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: l10n.nationalitySearch,
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: const Color(0xFFF5F5F5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (widget.current != null && widget.current!.isNotEmpty)
            TextButton.icon(
              onPressed: () => Navigator.pop(context, ''),
              icon: const Icon(Icons.close_rounded, size: 18),
              label: Text(l10n.nationalityClear),
            ),
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 16,
              ),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final c = list[i];
                final selected = c.code == widget.current?.toUpperCase();
                return ListTile(
                  leading: Text(
                    CountryService.flagEmoji(c.code),
                    style: const TextStyle(fontSize: 24),
                  ),
                  title: Text(
                    c.name(lang),
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_circle_rounded, color: AppColors.primary)
                      : null,
                  onTap: () => Navigator.pop(context, c.code),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
