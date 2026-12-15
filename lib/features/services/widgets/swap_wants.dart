import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/services/api_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../l10n/app_localizations.dart';

const _kGold = Color(0xFFE8A020);

/// "Looking for" — the skills someone wants in a swap. Editable in place:
/// tap ＋ to add, ✕ to remove. Changes save straight away.
class SwapWantsEditor extends StatefulWidget {
  /// Shown on a dark background (the swap hub hero) instead of white.
  final bool dark;
  final bool compact;
  final ValueChanged<List<String>>? onChanged;

  const SwapWantsEditor({super.key, this.dark = false, this.compact = false, this.onChanged});

  @override
  State<SwapWantsEditor> createState() => _SwapWantsEditorState();
}

class _SwapWantsEditorState extends State<SwapWantsEditor> {
  final _api = ApiService();
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  List<Map<String, dynamic>> _wants = [];
  List<String> _suggestions = [];
  bool _loading = true;
  bool _adding = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        _api.getMySwapWants(),
        _api.getCategories().catchError((_) => <dynamic>[]),
      ]);
      if (!mounted) return;
      setState(() {
        _wants = results[0].map((w) => Map<String, dynamic>.from(w as Map)).toList();
        _suggestions = results[1]
            .map((c) => '${(c as Map)['name'] ?? ''}'.trim())
            .where((n) => n.isNotEmpty)
            .toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _notify() => widget.onChanged?.call(_wants.map((w) => '${w['label']}').toList());

  Future<void> _add(String raw) async {
    final label = raw.trim();
    if (label.isEmpty || _saving) return;
    if (_wants.any((w) => '${w['label']}'.toLowerCase() == label.toLowerCase())) {
      _ctrl.clear();
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _saving = true);
    try {
      final w = await _api.addSwapWant(label);
      if (!mounted) return;
      setState(() {
        _wants = [..._wants, w];
        _ctrl.clear();
        _saving = false;
      });
      _notify();
      _focus.requestFocus();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  Future<void> _remove(Map<String, dynamic> w) async {
    HapticFeedback.lightImpact();
    final before = _wants;
    setState(() => _wants = _wants.where((x) => x['id'] != w['id']).toList());
    _notify();
    try {
      await _api.removeSwapWant('${w['id']}');
    } catch (e) {
      if (!mounted) return;
      setState(() => _wants = before);
      _notify();
      AppToast.error(context, appErrorMessage(context, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fg = widget.dark ? Colors.white : Colors.black87;
    final sub = widget.dark ? Colors.white60 : Colors.grey[600]!;

    if (_loading) {
      return SizedBox(
        height: 36,
        child: Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _kGold)),
        ),
      );
    }

    final typed = _ctrl.text.trim().toLowerCase();
    final mine = _wants.map((w) => '${w['label']}'.toLowerCase()).toSet();
    final ideas = _suggestions
        .where((s) => !mine.contains(s.toLowerCase()))
        .where((s) => typed.isEmpty || s.toLowerCase().contains(typed))
        .take(8)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.compact && _wants.isEmpty && !_adding)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(l10n.swapWantsEmpty, style: GoogleFonts.poppins(fontSize: 12, color: sub, height: 1.4)),
          ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final w in _wants)
              _WantChip(label: '${w['label']}', dark: widget.dark, onRemove: () => _remove(w)),
            if (!_adding)
              _AddChip(
                label: _wants.isEmpty ? l10n.swapWantsAddFirst : l10n.swapWantsAdd,
                dark: widget.dark,
                onTap: () {
                  setState(() => _adding = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
                },
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: !_adding
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextField(
                        controller: _ctrl,
                        focusNode: _focus,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: _add,
                        style: GoogleFonts.poppins(fontSize: 14, color: fg),
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: l10n.swapWantsHint,
                          hintStyle: GoogleFonts.poppins(fontSize: 13, color: sub),
                          filled: true,
                          fillColor: widget.dark ? Colors.white.withValues(alpha: 0.08) : const Color(0xFFF5F6FA),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          suffixIcon: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l10n.swapWantsDone,
                                icon: Icon(Icons.close_rounded, color: sub, size: 20),
                                onPressed: () => setState(() {
                                  _adding = false;
                                  _ctrl.clear();
                                }),
                              ),
                              IconButton(
                                tooltip: l10n.swapWantsAdd,
                                icon: _saving
                                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _kGold))
                                    : const Icon(Icons.add_circle_rounded, color: _kGold),
                                onPressed: () => _add(_ctrl.text),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (ideas.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(l10n.swapWantsIdeas, style: GoogleFonts.poppins(fontSize: 11, color: sub)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final s in ideas)
                              ActionChip(
                                label: Text(s, style: GoogleFonts.poppins(fontSize: 12, color: fg)),
                                avatar: Icon(Icons.add_rounded, size: 16, color: widget.dark ? Colors.white70 : AppColors.primary),
                                backgroundColor: widget.dark ? Colors.white.withValues(alpha: 0.06) : Colors.white,
                                side: BorderSide(color: widget.dark ? Colors.white24 : Colors.grey.shade300),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                onPressed: () => _add(s),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _WantChip extends StatelessWidget {
  final String label;
  final bool dark;
  final VoidCallback onRemove;
  const _WantChip({required this.label, required this.dark, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [_kGold.withValues(alpha: dark ? 0.28 : 0.16), _kGold.withValues(alpha: dark ? 0.16 : 0.08)]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _kGold.withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.search_rounded, size: 14, color: _kGold),
            const SizedBox(width: 4),
            Text(label, style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: dark ? Colors.white : const Color(0xFF8A5A00))),
            InkWell(
              onTap: onRemove,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: Icon(Icons.close_rounded, size: 15, color: dark ? Colors.white70 : const Color(0xFF8A5A00)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddChip extends StatelessWidget {
  final String label;
  final bool dark;
  final VoidCallback onTap;
  const _AddChip({required this.label, required this.dark, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: dark ? Colors.white38 : AppColors.primary.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add_rounded, size: 16, color: dark ? Colors.white : AppColors.primary),
            const SizedBox(width: 4),
            Text(label, style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w600, color: dark ? Colors.white : AppColors.primary)),
          ],
        ),
      ),
    );
  }
}

/// Read-only "Looking for" chips (someone else's wants).
class SwapWantsChips extends StatelessWidget {
  final List<String> wants;
  final Set<String> highlight;
  const SwapWantsChips({super.key, required this.wants, this.highlight = const {}});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final w in wants)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: highlight.contains(w.toLowerCase()) ? AppColors.primary.withValues(alpha: 0.12) : const Color(0xFFF3F4F6),
              borderRadius: BorderRadius.circular(16),
              border: highlight.contains(w.toLowerCase()) ? Border.all(color: AppColors.primary.withValues(alpha: 0.4)) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (highlight.contains(w.toLowerCase())) ...[
                  Icon(Icons.check_circle_rounded, size: 13, color: AppColors.primary),
                  const SizedBox(width: 4),
                ],
                Text(w, style: GoogleFonts.poppins(fontSize: 12, color: Colors.black87)),
              ],
            ),
          ),
      ],
    );
  }
}

/// Bottom sheet with the editor, reachable from anywhere ("Edit my wants").
Future<void> showSwapWantsSheet(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: _kGold.withValues(alpha: 0.14), shape: BoxShape.circle),
                  child: const Icon(Icons.manage_search_rounded, color: _kGold),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.swapWantsTitle, style: GoogleFonts.poppins(fontSize: 17, fontWeight: FontWeight.w700)),
                      Text(l10n.swapWantsSub, style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[600])),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const SwapWantsEditor(),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(l10n.swapWantsDone, style: GoogleFonts.poppins(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
