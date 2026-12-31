import 'package:shared_preferences/shared_preferences.dart';

/// What the person said they came for, right after sign-up.
enum StartIntent { find, offer, both }

enum StartStep { photo, explore, book, helper, verify, service, review }

/// [waiting]: the person did their part, LifeKit (or the ID check) is on it.
enum StartState { todo, waiting, done }

class StartItem {
  final StartStep step;
  final StartState state;

  /// Sent back (ID not accepted, or the team asked for changes).
  final bool needsFix;
  const StartItem(this.step, this.state, {this.needsFix = false});
}

/// The "Get started" list on Home. Pure, so the rules are easy to test.
class GetStarted {
  /// Accounts from before the welcome question see the client steps while they
  /// are new or have never booked, and keep a list they started ([build]'s
  /// `seen`) until it's done.
  static const newAccountDays = 14;

  final List<StartItem> items;
  final bool forHelper;
  const GetStarted(this.items, {required this.forHelper});

  int get total => items.length;
  int get done => items.where((i) => i.state == StartState.done).length;
  bool get complete => items.isNotEmpty && done == total;

  /// The step to point at; null when all that's left is waiting for us.
  StartStep? get next {
    for (final i in items) {
      if (i.state == StartState.todo) return i.step;
    }
    return null;
  }

  /// Null when there is nothing to guide this person through.
  static GetStarted? build({
    required Map<String, dynamic>? profile,
    StartIntent? intent,
    bool explored = false,
    bool hasBooking = false,
    bool seen = false,
    Map<String, dynamic>? checks,
    List<dynamic> services = const [],
    DateTime? now,
  }) {
    if (profile == null) return null;
    final isHelper = profile['is_service_provider'] == true;
    final review = '${checks?['review_status'] ?? profile['provider_review_status'] ?? 'none'}';
    final created = DateTime.tryParse('${profile['created_at'] ?? ''}');
    final isNew = created != null &&
        (now ?? DateTime.now()).difference(created).inDays < newAccountDays;

    final helperSide = isHelper || intent == StartIntent.offer || intent == StartIntent.both;
    final clientSide = intent == StartIntent.find || intent == StartIntent.both || (intent == null && !isHelper && (isNew || !hasBooking || seen));
    if (!helperSide && !clientSide) return null;

    StartState flag(bool v) => v ? StartState.done : StartState.todo;
    final hasPhoto = '${profile['profile_picture_url'] ?? ''}'.trim().isNotEmpty;
    final items = <StartItem>[
      StartItem(StartStep.photo, flag(hasPhoto)),
      if (clientSide) ...[
        // Looking around leads to a booking, so a booking covers it.
        if (!helperSide) StartItem(StartStep.explore, flag(explored || hasBooking)),
        StartItem(StartStep.book, flag(hasBooking)),
      ],
      if (helperSide) ..._helperItems(isHelper: isHelper, review: review, checks: checks, services: services),
    ];
    return GetStarted(items, forHelper: helperSide);
  }

  static List<StartItem> _helperItems({
    required bool isHelper,
    required String review,
    required Map<String, dynamic>? checks,
    required List<dynamic> services,
  }) {
    final identity = '${checks?['identity_status'] ?? 'none'}';
    final verified = (checks?['steps'] as Map?)?['identity'] == true || review == 'approved';
    // A draft with a price is a service they filled in; an empty one isn't.
    final hasService = services.whereType<Map>().any((s) {
      final status = '${s['status'] ?? ''}';
      final price = double.tryParse('${s['price'] ?? ''}') ?? 0;
      return status == 'active' || status == 'pending' || price > 0;
    });
    return [
      StartItem(StartStep.helper, isHelper ? StartState.done : StartState.todo),
      StartItem(
        StartStep.verify,
        verified ? StartState.done : (identity == 'review' ? StartState.waiting : StartState.todo),
        needsFix: !verified && identity == 'rejected',
      ),
      StartItem(StartStep.service, hasService ? StartState.done : StartState.todo),
      StartItem(
        StartStep.review,
        switch (review) {
          'approved' => StartState.done,
          'pending' => StartState.waiting,
          _ => StartState.todo,
        },
        needsFix: review == 'rejected',
      ),
    ];
  }
}

/// What this device remembers about the list, per account.
class StartPrefs {
  final String userId;
  const StartPrefs(this.userId);

  String _k(String name) => 'start_${name}_$userId';

  Future<StartIntent?> intent() async {
    final v = (await SharedPreferences.getInstance()).getString(_k('intent'));
    for (final i in StartIntent.values) {
      if (i.name == v) return i;
    }
    return null;
  }

  Future<void> setIntent(StartIntent i) async =>
      (await SharedPreferences.getInstance()).setString(_k('intent'), i.name);

  Future<bool> flag(String name) async => (await SharedPreferences.getInstance()).getBool(_k(name)) ?? false;
  Future<void> setFlag(String name) async => (await SharedPreferences.getInstance()).setBool(_k(name), true);

  static const explored = 'explored';
  static const hidden = 'hidden';

  /// The list was seen unfinished, so finishing it deserves a "well done".
  static const seen = 'seen';
}
