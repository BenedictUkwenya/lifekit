// Pieces that make Home feel alive: a photo hero, a stories row with a
// full-screen viewer, a live activity strip, a next-booking countdown and a
// waving hand. Data comes from GET /home/pulse (see ApiService.getHomePulse).
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/dates.dart';
import '../../../core/utils/tbilisi_time.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/category_icons.dart';
import '../../../core/widgets/motion.dart';
import '../../../l10n/app_localizations.dart';

// ─────────────────────────────────────────────────────────────────────────
// 1. PHOTO HERO: slow zoom + crossfade every 5 s
// ─────────────────────────────────────────────────────────────────────────

class HomeHero extends StatefulWidget {
  final List<Map<String, dynamic>> slides;
  final void Function(Map<String, dynamic> slide) onTap;
  const HomeHero({super.key, required this.slides, required this.onTap});

  @override
  State<HomeHero> createState() => _HomeHeroState();
}

class _HomeHeroState extends State<HomeHero> {
  int _i = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    _timer?.cancel();
    if (widget.slides.length < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() => _i = (_i + 1) % widget.slides.length);
    });
  }

  void _go(int delta) {
    HapticFeedback.selectionClick();
    setState(() => _i = (_i + delta) % widget.slides.length);
    _start(); // a swipe restarts the clock
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slides.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final s = widget.slides[_i % widget.slides.length];
    final isEvent = s['type'] == 'event';
    final price = (s['price'] as num?)?.toDouble() ?? 0;

    return GestureDetector(
      onTap: () => widget.onTap(s),
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v.abs() > 200) _go(v < 0 ? 1 : widget.slides.length - 1);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 210,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 900),
                // The default layout lets a 4:3 photo stay narrower than the card.
                layoutBuilder: (current, previous) => Stack(
                  fit: StackFit.expand,
                  children: [...previous, if (current != null) current],
                ),
                child: _KenBurns(key: ValueKey('${s['type']}_${s['id']}_$_i'), url: '${s['image']}'),
              ),
              // Legible text on any photo.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0x33000000), Color(0xCC1A0A0F)],
                    stops: [0.35, 0.6, 1],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                top: 14,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(isEvent ? Icons.event_rounded : Icons.auto_awesome_rounded, size: 13, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Text(isEvent ? l10n.heroEvent : l10n.heroService,
                        style: GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary)),
                  ]),
                ),
              ),
              Positioned(
                left: 18,
                right: 18,
                bottom: 16,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 500),
                  transitionBuilder: (c, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
                      child: c,
                    ),
                  ),
                  child: Row(
                    key: ValueKey(_i),
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('${s['title'] ?? ''}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                    color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700, height: 1.2)),
                            const SizedBox(height: 3),
                            Text(
                              [
                                if ('${s['subtitle'] ?? ''}'.isNotEmpty) localisedDates('${s['subtitle']}', AppLocalizations.of(context).localeName),
                                if (!isEvent && '${s['provider_name'] ?? ''}'.isNotEmpty) '${s['provider_name']}',
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(color: Colors.white.withValues(alpha: 0.85), fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
                        alignment: Alignment.center,
                        child: Text(
                          isEvent
                              ? l10n.heroSeeEvent
                              : (price > 0 ? l10n.heroFrom('${price % 1 == 0 ? price.toStringAsFixed(0) : price.toStringAsFixed(2)} ₾') : l10n.heroBook),
                          style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.slides.length > 1)
                Positioned(
                  right: 16,
                  top: 18,
                  child: Row(children: [
                    for (var k = 0; k < widget.slides.length; k++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.only(left: 4),
                        width: k == _i ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: k == _i ? 1 : 0.55),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A photo that slowly zooms in while it is shown.
class _KenBurns extends StatelessWidget {
  final String url;
  const _KenBurns({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1.0, end: 1.12),
      duration: const Duration(seconds: 7),
      curve: Curves.easeOut,
      builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 300),
        placeholder: (_, __) => Container(color: const Color(0xFFEBD3D9)),
        errorWidget: (_, __, ___) => Container(color: const Color(0xFFEBD3D9)),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 2. STORIES ROW + FULL-SCREEN VIEWER
// ─────────────────────────────────────────────────────────────────────────

class HomeStories extends StatelessWidget {
  final List<Map<String, dynamic>> stories;
  final void Function(Map<String, dynamic> story) onAction;
  const HomeStories({super.key, required this.stories, required this.onAction});

  @override
  Widget build(BuildContext context) {
    if (stories.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        clipBehavior: Clip.none,
        itemCount: stories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 14),
        itemBuilder: (context, i) {
          final s = stories[i];
          final name = '${s['name'] ?? ''}';
          final first = name.split(' ').first;
          return Pressable(
            onTap: () => StoryViewer.open(context, stories, i, onAction),
            child: SizedBox(
              width: 68,
              child: Column(children: [
                _StoryRing(avatar: s['avatar']?.toString(), name: name, event: s['type'] == 'event')
                    .popIn(delay: Duration(milliseconds: 60 * i)),
                const SizedBox(height: 6),
                Text(first,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(fontSize: 11.5, fontWeight: FontWeight.w500, color: const Color(0xFF1A1A1A))),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _StoryRing extends StatelessWidget {
  final String? avatar;
  final String name;
  final bool event;
  const _StoryRing({required this.avatar, required this.name, required this.event});

  @override
  Widget build(BuildContext context) {
    final initials = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).take(2).map((w) => w[0].toUpperCase()).join();
    return Container(
      width: 66,
      height: 66,
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: event
              ? const [Color(0xFFEFBE63), Color(0xFFF4A086)]
              : const [AppColors.primary, Color(0xFFEF9A9E)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(2.5),
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        child: CircleAvatar(
          backgroundColor: CategoryIcons.circle(name),
          backgroundImage: avatar != null && avatar!.startsWith('http') ? CachedNetworkImageProvider(avatar!) : null,
          child: avatar != null && avatar!.startsWith('http')
              ? null
              : Text(initials, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

/// Full-screen stories: progress bars, tap left/right, swipe down to close.
class StoryViewer extends StatefulWidget {
  final List<Map<String, dynamic>> stories;
  final int start;
  final void Function(Map<String, dynamic> story) onAction;
  const StoryViewer({super.key, required this.stories, required this.start, required this.onAction});

  static Future<void> open(
    BuildContext context,
    List<Map<String, dynamic>> stories,
    int start,
    void Function(Map<String, dynamic>) onAction,
  ) {
    HapticFeedback.lightImpact();
    return Navigator.of(context).push(PageRouteBuilder(
      opaque: false,
      barrierColor: Colors.black,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, __, ___) => StoryViewer(stories: stories, start: start, onAction: onAction),
      transitionsBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(scale: Tween(begin: 0.94, end: 1.0).animate(a), child: child),
      ),
    ));
  }

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> with SingleTickerProviderStateMixin {
  late int _story = widget.start;
  int _frame = 0;
  late final AnimationController _progress =
      AnimationController(vsync: this, duration: const Duration(seconds: 5))
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _next();
        });
  double _drag = 0;

  List<dynamic> get _frames => (widget.stories[_story]['frames'] as List?) ?? const [];

  @override
  void initState() {
    super.initState();
    _progress.forward();
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _next() {
    if (_frame < _frames.length - 1) {
      setState(() => _frame++);
    } else if (_story < widget.stories.length - 1) {
      setState(() {
        _story++;
        _frame = 0;
      });
    } else {
      Navigator.of(context).maybePop();
      return;
    }
    _progress.forward(from: 0);
  }

  void _prev() {
    if (_frame > 0) {
      setState(() => _frame--);
    } else if (_story > 0) {
      setState(() {
        _story--;
        _frame = 0;
      });
    }
    _progress.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = widget.stories[_story];
    final frame = _frames.isEmpty ? const {} : _frames[_frame.clamp(0, _frames.length - 1)] as Map;
    final isEvent = s['type'] == 'event';
    final top = MediaQuery.of(context).padding.top;
    final bottom = MediaQuery.of(context).padding.bottom;

    return GestureDetector(
      onTapUp: (d) => d.globalPosition.dx < MediaQuery.of(context).size.width / 3 ? _prev() : _next(),
      onLongPressStart: (_) => _progress.stop(),
      onLongPressEnd: (_) => _progress.forward(),
      onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(0, 400)),
      onVerticalDragEnd: (_) {
        if (_drag > 120) {
          Navigator.of(context).maybePop();
        } else {
          setState(() => _drag = 0);
        }
      },
      child: Transform.translate(
        offset: Offset(0, _drag),
        child: Opacity(
          opacity: (1 - _drag / 500).clamp(0.3, 1),
          child: Material(
            color: Colors.black,
            child: Stack(fit: StackFit.expand, children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                child: CachedNetworkImage(
                  key: ValueKey('$_story/$_frame'),
                  imageUrl: '${frame['image'] ?? s['avatar'] ?? ''}',
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const Center(child: CircularProgressIndicator(color: Colors.white54)),
                  errorWidget: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x99000000), Color(0x00000000), Color(0x00000000), Color(0xCC000000)],
                    stops: [0, 0.2, 0.6, 1],
                  ),
                ),
              ),
              // Progress bars
              Positioned(
                top: top + 10,
                left: 12,
                right: 12,
                child: Row(children: [
                  for (var k = 0; k < _frames.length; k++)
                    Expanded(
                      child: Container(
                        height: 3,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(color: Colors.white30, borderRadius: BorderRadius.circular(2)),
                        child: k < _frame
                            ? const ColoredBox(color: Colors.white)
                            : k > _frame
                                ? null
                                : AnimatedBuilder(
                                    animation: _progress,
                                    builder: (_, __) => FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: _progress.value,
                                      child: Container(
                                        decoration: BoxDecoration(
                                            color: Colors.white, borderRadius: BorderRadius.circular(2)),
                                      ),
                                    ),
                                  ),
                      ),
                    ),
                ]),
              ),
              // Who
              Positioned(
                top: top + 24,
                left: 14,
                right: 8,
                child: Row(children: [
                  SizedBox(
                      width: 40,
                      height: 40,
                      child: _StoryRing(avatar: s['avatar']?.toString(), name: '${s['name'] ?? ''}', event: isEvent)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('${s['name'] ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
                  ),
                ]),
              ),
              // Caption + action
              Positioned(
                left: 18,
                right: 18,
                bottom: bottom + 22,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if ('${frame['caption'] ?? ''}'.isNotEmpty)
                    Text(localisedDates('${frame['caption']}', AppLocalizations.of(context).localeName),
                        maxLines: 3,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600, height: 1.35)),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onAction(s);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
                      ),
                      child: Text(isEvent ? l10n.storyViewEvent : l10n.storyViewProfile,
                          style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 3. LIVE ACTIVITY STRIP
// ─────────────────────────────────────────────────────────────────────────

class ActivityTicker extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  const ActivityTicker({super.key, required this.items});

  @override
  State<ActivityTicker> createState() => _ActivityTickerState();
}

class _ActivityTickerState extends State<ActivityTicker> with SingleTickerProviderStateMixin {
  int _i = 0;
  Timer? _timer;
  // Created up front (not lazily): a lazy controller would first be built in
  // dispose() when the strip never showed, which Flutter forbids.
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    if (widget.items.isNotEmpty) _pulse.repeat();
    if (widget.items.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (mounted) setState(() => _i = (_i + 1) % widget.items.length);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  String _text(AppLocalizations l10n, Map<String, dynamic> it) {
    final category = '${it['category'] ?? ''}';
    final area = '${it['area'] ?? ''}';
    switch (it['kind']) {
      case 'booking':
        if (category.isEmpty) return l10n.actBookingAny;
        return area.isEmpty ? l10n.actBookingNoArea(category) : l10n.actBooking(category, area);
      case 'helper':
        return l10n.actHelper;
      case 'event':
        return category.isEmpty ? l10n.actEventAny : l10n.actEvent(category);
      default:
        return l10n.actPost;
    }
  }

  String _ago(AppLocalizations l10n, String? at) {
    final t = DateTime.tryParse(at ?? '');
    if (t == null) return '';
    final d = DateTime.now().difference(t.toLocal());
    if (d.inMinutes < 1) return l10n.feedsJustNow;
    if (d.inMinutes < 60) return l10n.feedsMinAgo(d.inMinutes);
    if (d.inHours < 24) return l10n.feedsHourAgo(d.inHours);
    return l10n.feedsDayAgo(d.inDays);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final it = widget.items[_i % widget.items.length];
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white),
      ),
      child: Row(children: [
        // Pulsing "live" dot.
        SizedBox(
          width: 14,
          height: 14,
          child: AnimatedBuilder(
            animation: _pulse,
            builder: (_, __) => Stack(alignment: Alignment.center, children: [
              Container(
                width: 6 + 8 * _pulse.value,
                height: 6 + 8 * _pulse.value,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF22A060).withValues(alpha: 0.35 * (1 - _pulse.value)),
                ),
              ),
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF22A060)),
              ),
            ]),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 450),
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.6), end: Offset.zero).animate(a),
                child: c,
              ),
            ),
            child: Row(
              key: ValueKey(_i),
              children: [
                Expanded(
                  child: Text(_text(l10n, it),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(fontSize: 12.5, fontWeight: FontWeight.w500, color: const Color(0xFF1A1A1A))),
                ),
                const SizedBox(width: 8),
                Text(_ago(l10n, it['at']?.toString()),
                    style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 4. NEXT BOOKING with a live countdown
// ─────────────────────────────────────────────────────────────────────────

class NextBookingCard extends StatefulWidget {
  final DateTime when;
  final String title;
  final VoidCallback onTap;
  const NextBookingCard({super.key, required this.when, required this.title, required this.onTap});

  /// Shown from 7 days before until 30 minutes after the start.
  static bool shows(DateTime when) {
    final d = when.difference(DateTime.now());
    return d.inMinutes >= -30 && d.inDays < 7;
  }

  @override
  State<NextBookingCard> createState() => _NextBookingCardState();
}

class _NextBookingCardState extends State<NextBookingCard> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final now = tbilisiNow();
    final w = toTbilisi(widget.when);
    final d = widget.when.difference(DateTime.now());
    final time = DateFormat.Hm(locale).format(w);
    final today = DateTime.utc(now.year, now.month, now.day);
    final dayDiff = DateTime.utc(w.year, w.month, w.day).difference(today).inDays;

    final String when;
    final bool soon = d.inMinutes <= 180;
    if (d.inMinutes <= 0) {
      when = l10n.nextBookingNow;
    } else if (soon) {
      final h = d.inHours, m = d.inMinutes % 60;
      when = l10n.nextBookingIn(h > 0 ? l10n.durHoursMinutes(h, m) : l10n.durMinutes(m));
    } else if (dayDiff == 0) {
      when = l10n.nextBookingToday(time);
    } else if (dayDiff == 1) {
      when = l10n.nextBookingTomorrow(time);
    } else {
      when = '${DateFormat.EEEE(locale).format(w)}, $time';
    }

    final colors = soon
        ? const [Color(0xFF2B0B14), Color(0xFF89273B)]
        : const [Color(0xFF6B1F33), Color(0xFFB34A62)];
    return Pressable(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: colors.last.withValues(alpha: 0.3), blurRadius: 16, offset: const Offset(0, 8))],
        ),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle),
            child: const Icon(Icons.event_available_rounded, color: Colors.white, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l10n.nextBookingTitle,
                  style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w500)),
              Text(widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 14.5, fontWeight: FontWeight.w700)),
            ]),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: Text(when,
                style: GoogleFonts.poppins(color: AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────
// 5. SMALL TOUCHES
// ─────────────────────────────────────────────────────────────────────────

/// Greeting for the time of day: morning before 12, afternoon before 18.
String timeGreeting(AppLocalizations l10n, String name, [DateTime? now]) {
  final h = (now ?? DateTime.now()).hour;
  if (h >= 5 && h < 12) return l10n.homeGreetMorning(name);
  if (h >= 12 && h < 18) return l10n.homeGreetAfternoon(name);
  return l10n.homeGreetEvening(name);
}

/// A hand that waves twice when it appears.
class WavingHand extends StatefulWidget {
  final double size;
  const WavingHand({super.key, this.size = 18});

  @override
  State<WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<WavingHand> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, child) {
        // Two waves: 0 -> 14deg -> -8deg -> 14deg -> -4deg -> 0
        const keys = [0.0, 0.25, -0.14, 0.25, -0.07, 0.0];
        final t = _c.value * (keys.length - 1);
        final i = t.floor().clamp(0, keys.length - 2);
        final angle = keys[i] + (keys[i + 1] - keys[i]) * Curves.easeInOut.transform(t - i);
        return Transform.rotate(angle: angle, alignment: const Alignment(0.3, 0.8), child: child);
      },
      child: Text('👋', style: TextStyle(fontSize: widget.size)),
    );
  }
}
