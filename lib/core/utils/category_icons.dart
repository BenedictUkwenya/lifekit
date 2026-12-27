import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// One glyph + colour per category name, shared by every category list.
///
/// Categories have no images in the database, so we derive them from the
/// name. Rules are checked in order, so more specific keywords come first
/// (e.g. "Mental Health" before "Health", "Wig installation" before
/// "installation").
///
/// Glyphs are hand-drawn line icons on a 24 grid with one stroke weight, so
/// every category reads as part of the same set. Colours come from one soft
/// palette: [circle] is the filled bubble behind a white glyph (Home style),
/// [tint] is a deeper shade for glyphs drawn on a light background.
class CategoryIcons {
  CategoryIcons._();

  // ── Palette: soft, warm, harmonised with the burgundy brand ─────────────
  static const _salmon = _Tone(Color(0xFFF4A086), Color(0xFFC2603F));
  static const _rose = _Tone(Color(0xFFEF9A9E), Color(0xFFB8525A));
  static const _aqua = _Tone(Color(0xFF7ECFDA), Color(0xFF2F8C9A));
  static const _lavender = _Tone(Color(0xFFA99BE0), Color(0xFF6352B0));
  static const _blush = _Tone(Color(0xFFF0A9C4), Color(0xFFB34F7A));
  static const _mint = _Tone(Color(0xFF8DC7A0), Color(0xFF3F8456));
  static const _honey = _Tone(Color(0xFFEFBE63), Color(0xFFA9761A));
  static const _sky = _Tone(Color(0xFF8FB1E6), Color(0xFF3F67A8));
  static const _sage = _Tone(Color(0xFF9CCFB8), Color(0xFF3D7D62));
  static const _apricot = _Tone(Color(0xFFF2A97C), Color(0xFFB8642F));
  static const _latte = _Tone(Color(0xFFC9A98C), Color(0xFF85613F));
  static const _slate = _Tone(Color(0xFFA7B4C6), Color(0xFF55657D));
  static const _brand = _Tone(Color(0xFFD98A9B), Color(0xFF89273B));

  // ── Glyphs (24×24, stroke paths) ────────────────────────────────────────
  static const _g = (
    mind: 'M9 21v-3H6.5A1.5 1.5 0 0 1 5 16.5V14l-2-1 2-3.5A7 7 0 0 1 19 10c0 2.5-1 4-2 5v6 M10.5 8.5a2 2 0 1 1 2.5 2c-.6.2-1 .7-1 1.3',
    stretch: 'M12 6a2 2 0 1 0 0-4 2 2 0 0 0 0 4z M4 8l8 1.5L20 8 M12 9.5V14 M12 14l-3 7 M12 14l3 7',
    leaf: 'M5 19c0-9 6-15 15-15 0 9-6 15-15 15z M5 19l8-8',
    dumbbell: 'M6.5 6.5v11 M17.5 6.5v11 M3.5 9v6 M20.5 9v6 M6.5 12h11',
    bag: 'M5 8h14l-1 13H6z M9 8V6a3 3 0 0 1 6 0v2',
    run: 'M14.5 5a2 2 0 1 0 0-4 2 2 0 0 0 0 4z M5 11l3-3.5 4.5.5 2.5 3.5H19 M10 8l-1.5 6 4 3V22 M8.5 14L6 21',
    ball: 'M12 21a9 9 0 1 0 0-18 9 9 0 0 0 0 18z M5.6 5.6c3.4 3 3.4 9.8 0 12.8 M18.4 5.6c-3.4 3-3.4 9.8 0 12.8',
    mountain: 'M2.5 20l7-12 4 6.5 2.5-3.5 5.5 9z',
    note: 'M9 18V5l11-2v13 M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0z M20 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z',
    headphones: 'M4 15v-3a8 8 0 0 1 16 0v3 M4 15h3v6H4z M17 15h3v6h-3z',
    camera: 'M3 8h4l2-3h6l2 3h4v12H3z M12 17a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z',
    party: 'M11 3l1.8 5.2L18 10l-5.2 1.8L11 17l-1.8-5.2L4 10l5.2-1.8z M19 15v5 M16.5 17.5h5',
    food: 'M3 18h18 M5 15a7 7 0 0 1 14 0z M12 6V4',
    // Pram: hood, basket, handle and two wheels (the old one read as a cart).
    stroller: 'M3 11h15a5 5 0 0 1-5 5H8a5 5 0 0 1-5-5z M10 11V4a7 7 0 0 1 7 7 M18 11l1.5-4H22 M7.5 21a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z M14.5 21a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z',
    paw: 'M5.5 11a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z M9.5 7a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z M14.5 7a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z M18.5 11a1.8 1.8 0 1 0 0-3.6 1.8 1.8 0 0 0 0 3.6z M12 11c-3 0-6 4.5-6 7 0 1.7 1.3 2.5 3 2.5 1.3 0 2-.6 3-.6s1.7.6 3 .6c1.7 0 3-.8 3-2.5 0-2.5-3-7-6-7z',
    scissors: 'M6 9a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M6 21a3 3 0 1 0 0-6 3 3 0 0 0 0 6z M8.5 7.5L20 19 M8.5 16.5L20 5',
    map: 'M3 6l6-3 6 3 6-3v15l-6 3-6-3-6 3z M9 3v15 M15 6v15',
    drop: 'M12 3s6 6.5 6 11a6 6 0 0 1-12 0c0-4.5 6-11 6-11z',
    bolt: 'M13 2L4 14h7l-1 8 9-12h-7z',
    flower: 'M12 3c1.5 3 1.5 5 0 7-1.5-2-1.5-4 0-7z M12 10c3 0 5 1 6 3-3 1-5 0-6-3z M12 10c-3 0-5 1-6 3 3 1 5 0 6-3z M12 10v11',
    hand: 'M8 13V5.5a1.5 1.5 0 0 1 3 0V11 M11 10V4a1.5 1.5 0 0 1 3 0v7 M14 10.5V6a1.5 1.5 0 0 1 3 0v8a7 7 0 0 1-7 7H9.5a5 5 0 0 1-4-2l-2.6-3.6a1.5 1.5 0 0 1 2.3-1.9L8 15',
    brush: 'M18 3l3 3-9 9-3-3z M9 12c-2 0-4 1.5-4 4 0 1.5-1 2.5-2 3 4 1 9 0 9-4',
    hanger: 'M10 5a2 2 0 1 1 2 2v2L3 16v2h18v-2l-9-7',
    roller: 'M4 4h14v5H4z M18 6.5h2v5h-8v3 M10 14.5h4V21h-4z',
    wrench: 'M14.5 4.5a4 4 0 0 0 5 5L11 18a2.1 2.1 0 0 1-3-3z M14.5 4.5l2 2',
    laundry: 'M5 3h14v18H5z M5 7h14 M12 18a4 4 0 1 0 0-8 4 4 0 0 0 0 8z M8 5h.01',
    clean: 'M5 9h14l-1.5 11h-11z M8 9a4 4 0 0 1 8 0 M18 3v3 M16.5 4.5h3',
    truck: 'M2 6h12v10H2z M14 9h4l3 3v4h-7 M6 19a2 2 0 1 0 0-4 2 2 0 0 0 0 4z M17 19a2 2 0 1 0 0-4 2 2 0 0 0 0 4z',
    building: 'M4 21V4h10v17 M14 9h6v12 M2 21h20 M8 8h2 M8 12h2 M8 16h2 M17 13h.01 M17 17h.01',
    docs: 'M7 3h7l4 4v14H7z M14 3v4h4 M10 12h5 M10 16h5',
    translate: 'M4 5h10 M9 3v2 M6 5c1 4 4 7 7 8 M12 5c-1 4-4 7-8 9 M13 21l4-9 4 9 M14.5 18h5',
    phone: 'M7 2h10v20H7z M11 18h2',
    laptop: 'M5 5h14v10H5z M2 19h20',
    cap: 'M2 9l10-5 10 5-10 5z M6 11v5c3 2.5 9 2.5 12 0v-5 M22 9v6',
    people: 'M8.5 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7z M2 20c0-3.6 2.9-6 6.5-6s6.5 2.4 6.5 6 M16 4.3a3.5 3.5 0 0 1 0 6.4 M18 14.5c2.4.8 4 2.8 4 5.5',
    home: 'M4 11l8-7 8 7v9h-5v-6h-6v6H4z',
    sparkle: 'M12 3l1.8 5.2L19 10l-5.2 1.8L12 17l-1.8-5.2L5 10l5.2-1.8z',
  );

  /// Glyph for "Create service" and other add buttons.
  static const String addGlyph = 'M12 5v14 M5 12h14';

  /// Glyph for "More / all categories".
  static const String gridGlyph =
      'M4 4h6v6H4z M14 4h6v6h-6z M4 14h6v6H4z M14 14h6v6h-6z';

  static final List<_Rule> _rules = [
    _Rule(['mental', 'counsel'], _g.mind, Icons.psychology_rounded, _lavender),
    _Rule(['physio', 'chiropract'], _g.stretch, Icons.accessibility_new_rounded, _sage),
    _Rule(['nutrition'], _g.leaf, Icons.eco_rounded, _mint),
    _Rule(['gym', 'fitness', 'trainer'], _g.dumbbell, Icons.fitness_center_rounded, _apricot),
    _Rule(['errand', 'grocery', 'pickup', 'drop off'], _g.bag, Icons.shopping_bag_outlined, _honey),
    _Rule(['running', 'run '], _g.run, Icons.directions_run_rounded, _apricot),
    _Rule(['tennis', 'sport'], _g.ball, Icons.sports_tennis_rounded, _mint),
    _Rule(['hike', 'nature'], _g.mountain, Icons.hiking_rounded, _sage),
    _Rule(['dance'], _g.note, Icons.music_note_rounded, _blush),
    _Rule(['dj', 'music'], _g.headphones, Icons.headphones_rounded, _lavender),
    _Rule(['photo'], _g.camera, Icons.photo_camera_rounded, _slate),
    _Rule(['party', 'event', 'plus one', 'companion', 'lifestyle'], _g.party, Icons.celebration_rounded, _blush),
    _Rule(['dinner', 'chef', 'catering', 'meal'], _g.food, Icons.restaurant_rounded, _apricot),
    _Rule(['baby', 'nanny', 'child', 'hourly care', 'overnight', 'family', 'care'], _g.stroller, Icons.child_care_rounded, _rose),
    _Rule(['dog', 'pet'], _g.paw, Icons.pets_rounded, _latte),
    _Rule(['grooming'], _g.scissors, Icons.content_cut_rounded, _latte),
    _Rule(['tour', 'museum'], _g.map, Icons.tour_rounded, _mint),
    _Rule(['sink', 'faucet', 'leak', 'drain', 'toilet', 'shower', 'plumb'], _g.drop, Icons.plumbing_rounded, _sky),
    _Rule(['electric', 'wiring', 'wire', 'socket', 'light'], _g.bolt, Icons.electrical_services_rounded, _honey),
    _Rule(['braid', 'cornrow', 'locs', 'crotchet', 'crochet', 'wig', 'hair', 'barber', 'blow', 'colouring', 'styling', 'beauty', 'salon'], _g.flower, Icons.face_retouching_natural_rounded, _blush),
    _Rule(['nail', 'manicure', 'pedicure', 'gel', 'french', 'acrylic', 'chrome', 'ombre', '3d art'], _g.hand, Icons.back_hand_outlined, _rose),
    _Rule(['makeup', 'glam', 'henna'], _g.brush, Icons.brush_rounded, _blush),
    _Rule(['fashion'], _g.hanger, Icons.checkroom_rounded, _lavender),
    _Rule(['health', 'wellness'], _g.leaf, Icons.spa_rounded, _sage),
    _Rule(['paint'], _g.roller, Icons.format_paint_rounded, _apricot),
    _Rule(['tv ', 'tv mount', 'drill', 'furniture', 'handyman', 'maint', 'accessories', 'install'], _g.wrench, Icons.handyman_rounded, _honey),
    _Rule(['laundry', 'ironing', 'wash and fold'], _g.laundry, Icons.local_laundry_service_rounded, _sky),
    _Rule(['clean', 'interior', 'exterior'], _g.clean, Icons.cleaning_services_rounded, _aqua),
    _Rule(['moving', 'movers', 'packing'], _g.truck, Icons.local_shipping_outlined, _latte),
    _Rule(['apartment', 'roommate', 'relocation', 'matching'], _g.building, Icons.home_work_outlined, _sky),
    _Rule(['visa', 'residency', 'business registration', 'insurance', 'legaliz'], _g.docs, Icons.assignment_ind_outlined, _sky),
    _Rule(['translat', 'interpret', 'language', 'communication'], _g.translate, Icons.translate_rounded, _aqua),
    _Rule(['laptop', 'phone repair'], _g.phone, Icons.devices_rounded, _slate),
    _Rule(['tech', 'digital', 'computer', 'profile setup'], _g.laptop, Icons.computer_rounded, _slate),
    _Rule(['resume', 'thesis', 'research'], _g.docs, Icons.description_outlined, _honey),
    _Rule(['tutor', 'assignment', 'exam', 'university', 'edu', 'guidance'], _g.cap, Icons.school_rounded, _lavender),
    _Rule(['activity', 'partner'], _g.people, Icons.groups_rounded, _salmon),
    _Rule(['home'], _g.home, Icons.home_rounded, _brand),
  ];

  /// Translated category name → English name. The rules above are English, so
  /// without this every Georgian or Russian category gets the fallback icon.
  static final Map<String, String> _english = {};

  /// Remembers the English names (`name_en`) found anywhere in an API answer.
  static void learn(dynamic json) {
    if (json is Map) {
      final name = json['name'], en = json['name_en'];
      if (name is String && en is String && name != en) _english[name] = en;
      json.values.forEach(learn);
    } else if (json is List) {
      json.forEach(learn);
    }
  }

  static _Rule? _match(String? name) {
    final n = '${(_english[name] ?? name ?? '').toLowerCase()} ';
    for (final r in _rules) {
      if (r.keys.any(n.contains)) return r;
    }
    return null;
  }

  static _Tone _tone(String? name) => _match(name)?.tone ?? _brand;

  /// SVG path data for the category's line glyph.
  static String path(String? name) => _match(name)?.path ?? _g.sparkle;

  /// Material fallback, for places that need an [IconData].
  static IconData icon(String? name) => _match(name)?.icon ?? Icons.auto_awesome_rounded;

  /// Soft fill for the round bubble behind a white glyph.
  static Color circle(String? name) => _tone(name).soft;

  /// Deeper shade for a glyph drawn on a light background.
  static Color tint(String? name) => _tone(name).deep;

  /// Light wash for small tiles behind a [tint] glyph.
  static Color background(String? name) => _tone(name).soft.withValues(alpha: 0.18);

  /// Two colours for a cover gradient when a listing has no photo.
  static List<Color> cover(String? name) {
    final t = _tone(name);
    return [t.soft, Color.lerp(t.soft, t.deep, 0.45)!];
  }

  /// The category's line glyph.
  static Widget glyph(String? name, {double size = 24, Color color = Colors.white, double stroke = 1.9}) =>
      LineGlyph(path(name), size: size, color: color, stroke: stroke);

  /// Home-style bubble: soft colour circle with a white glyph.
  static Widget bubble(String? name, {double size = 56}) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: circle(name),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: circle(name).withValues(alpha: 0.35), blurRadius: 10, offset: const Offset(0, 4)),
          ],
        ),
        alignment: Alignment.center,
        child: glyph(name, size: size * 0.46),
      );
}

/// A stroke icon drawn from SVG path data on a 24×24 grid.
class LineGlyph extends StatelessWidget {
  final String path;
  final double size;
  final Color color;
  final double stroke;
  const LineGlyph(this.path, {super.key, this.size = 24, this.color = Colors.white, this.stroke = 1.9});

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#000" '
        'stroke-width="$stroke" stroke-linecap="round" stroke-linejoin="round"><path d="$path"/></svg>',
        width: size,
        height: size,
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
      );
}

class _Tone {
  final Color soft;
  final Color deep;
  const _Tone(this.soft, this.deep);
}

class _Rule {
  final List<String> keys;
  final String path;
  final IconData icon;
  final _Tone tone;
  const _Rule(this.keys, this.path, this.icon, this.tone);
}
