import 'package:flutter/material.dart';

/// One icon + colour per category name, shared by every category list.
///
/// Categories have no images in the database, so we derive them from the
/// name. Rules are checked in order, so more specific keywords come first
/// (e.g. "Mental Health" before "Health", "Wig installation" before
/// "installation").
class CategoryIcons {
  CategoryIcons._();

  static final List<_Rule> _rules = [
    _Rule(['mental', 'counsel'], Icons.psychology_rounded, Colors.indigo),
    _Rule(['physio', 'chiropract'], Icons.accessibility_new_rounded, Colors.teal),
    _Rule(['nutrition'], Icons.eco_rounded, Colors.green),
    _Rule(['gym', 'fitness', 'trainer'], Icons.fitness_center_rounded, Colors.deepOrange),
    _Rule(['errand', 'grocery', 'pickup', 'drop off'], Icons.shopping_bag_outlined, Colors.orange),
    _Rule(['running', 'run '], Icons.directions_run_rounded, Colors.deepOrange),
    _Rule(['tennis', 'sport'], Icons.sports_tennis_rounded, Colors.lightGreen),
    _Rule(['hike', 'nature'], Icons.hiking_rounded, Colors.green),
    _Rule(['dance'], Icons.music_note_rounded, Colors.pink),
    _Rule(['dj', 'music'], Icons.headphones_rounded, Colors.deepPurple),
    _Rule(['photo'], Icons.photo_camera_rounded, Colors.blueGrey),
    _Rule(['party', 'event', 'plus one', 'companion', 'lifestyle'], Icons.celebration_rounded, Colors.pink),
    _Rule(['dinner', 'chef', 'catering', 'meal'], Icons.restaurant_rounded, Colors.deepOrange),
    _Rule(['baby', 'nanny', 'child', 'hourly care', 'overnight', 'family', 'care'], Icons.child_care_rounded, Colors.red),
    _Rule(['dog', 'pet'], Icons.pets_rounded, Colors.brown),
    _Rule(['grooming'], Icons.content_cut_rounded, Colors.brown),
    _Rule(['tour', 'museum'], Icons.tour_rounded, Colors.cyan),
    _Rule(['sink', 'faucet', 'leak', 'drain', 'toilet', 'shower', 'plumb'], Icons.plumbing_rounded, Colors.blue),
    _Rule(['electric', 'wiring', 'wire', 'socket', 'light'], Icons.electrical_services_rounded, Colors.amber),
    _Rule(['braid', 'cornrow', 'locs', 'crotchet', 'crochet', 'wig', 'hair', 'barber', 'blow', 'colouring', 'styling', 'beauty', 'salon'], Icons.face_retouching_natural_rounded, Colors.purple),
    _Rule(['nail', 'manicure', 'pedicure', 'gel', 'french', 'acrylic', 'chrome', 'ombre', '3d art'], Icons.back_hand_outlined, Colors.pink),
    _Rule(['makeup', 'glam', 'henna'], Icons.brush_rounded, Colors.purple),
    _Rule(['fashion'], Icons.checkroom_rounded, Colors.deepPurple),
    _Rule(['health', 'wellness'], Icons.spa_rounded, Colors.teal),
    _Rule(['paint'], Icons.format_paint_rounded, Colors.orange),
    _Rule(['tv ', 'tv mount', 'drill', 'furniture', 'handyman', 'maint', 'accessories', 'install'], Icons.handyman_rounded, Colors.blueGrey),
    _Rule(['laundry', 'ironing', 'wash and fold'], Icons.local_laundry_service_rounded, Colors.lightBlue),
    _Rule(['clean', 'interior', 'exterior'], Icons.cleaning_services_rounded, Colors.cyan),
    _Rule(['moving', 'movers', 'packing'], Icons.local_shipping_outlined, Colors.brown),
    _Rule(['apartment', 'roommate', 'relocation', 'matching'], Icons.home_work_outlined, Colors.indigo),
    _Rule(['visa', 'residency', 'business registration', 'insurance', 'legaliz'], Icons.assignment_ind_outlined, Colors.indigo),
    _Rule(['translat', 'interpret', 'language', 'communication'], Icons.translate_rounded, Colors.blue),
    _Rule(['laptop', 'phone repair'], Icons.devices_rounded, Colors.blueGrey),
    _Rule(['tech', 'digital', 'computer', 'profile setup'], Icons.computer_rounded, Colors.blueGrey),
    _Rule(['resume', 'thesis', 'research'], Icons.description_outlined, Colors.orange),
    _Rule(['tutor', 'assignment', 'exam', 'university', 'edu', 'guidance'], Icons.school_rounded, Colors.orange),
    _Rule(['activity', 'partner'], Icons.groups_rounded, Colors.deepOrange),
    _Rule(['home'], Icons.home_rounded, Colors.indigo),
  ];

  static _Rule? _match(String? name) {
    final n = '${(name ?? '').toLowerCase()} ';
    for (final r in _rules) {
      if (r.keys.any(n.contains)) return r;
    }
    return null;
  }

  static IconData icon(String? name) => _match(name)?.icon ?? Icons.auto_awesome_rounded;

  /// Strong colour for the glyph; use [background] for the tile behind it.
  static Color tint(String? name) => _match(name)?.color.shade600 ?? Colors.blueGrey.shade500;

  static Color background(String? name) => tint(name).withValues(alpha: 0.12);
}

class _Rule {
  final List<String> keys;
  final IconData icon;
  final MaterialColor color;
  const _Rule(this.keys, this.icon, this.color);
}
