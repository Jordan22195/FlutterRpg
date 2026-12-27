import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../data/skill_data.dart';
import '../data/skill_unlocks.dart';
import 'player_data_controller.dart';

/// One skill's climb, as the unlock ribbon shows it: from [from] to [to],
/// and what the levels in between opened.
@immutable
class LevelUp {
  const LevelUp({
    required this.skill,
    required this.from,
    required this.to,
    required this.unlocks,
    required this.serial,
  });

  final SkillId skill;
  final int from;
  final int to;

  /// Everything whose level requirement falls in (from, to], lowest first.
  final List<SkillUnlock> unlocks;

  /// Rises with every change, so the ribbon can tell a merged climb (the
  /// same skill again while its ribbon is up) from the one it was showing.
  final int serial;
}

/// Watches the player's skill levels while the game runs and turns each
/// rise into feedback: a pop on the skill's rings and a haptic tap for
/// every level, a ribbon for the levels that unlock something, and a NEW
/// mark on each unlock until the player has looked at it.
///
/// Levels gained in an offline settle are not celebrated here — the offline
/// dialog reports those — so the settle calls [absorbOffline], which only
/// marks what they unlocked.
///
/// The NEW marks are the save's own set (PlayerData.newUnlocks), so they
/// outlast a relaunch.
class LevelUpController extends ChangeNotifier {
  LevelUpController({
    required PlayerDataController playerData,
    required List<SkillUnlock> Function(SkillId) unlocksFor,
    required Set<String> marks,
    VoidCallback? haptic,
  }) : _playerData = playerData,
       _unlocksFor = unlocksFor,
       _fresh = marks,
       _haptic = haptic ?? HapticFeedback.mediumImpact {
    _known = _levels();
    _pruneStale();
    _playerData.addListener(check);
  }

  final PlayerDataController _playerData;
  final List<SkillUnlock> Function(SkillId) _unlocksFor;
  final VoidCallback _haptic;

  late Map<SkillId, int> _known;
  final _ribbons = <LevelUp>[];
  final _popSerial = <SkillId, int>{};

  /// The save's set of unseen unlocks, written through.
  final Set<String> _fresh;
  int _serial = 0;

  /// The skills that have a level to watch.
  static final _skills = [
    for (final id in SkillId.values)
      if (id != SkillId.NULL) id,
  ];

  Map<SkillId, int> _levels() => {
    for (final id in _skills) id: _playerData.getSkillLevel(id),
  };

  /// Drops marks for unlocks the catalog no longer has (renamed or
  /// retired since the save): nothing could ever clear them, so the Skills
  /// tab would wear its dot for good.
  void _pruneStale() {
    if (_fresh.isEmpty) return;
    final skills = {
      for (final key in _fresh)
        if (SkillId.values.asNameMap()[key.split('|').first] case final s?) s,
    };
    final valid = {
      for (final skill in skills)
        for (final u in _unlocksFor(skill)) unlockKey(skill, u),
    };
    _fresh.removeWhere((k) => !valid.contains(k));
  }

  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    _playerData.removeListener(check);
    super.dispose();
  }

  // ---- reading ----

  /// The ribbon on show, or null when none is waiting.
  LevelUp? get ribbon => _ribbons.isEmpty ? null : _ribbons.first;

  /// How many times [skill]'s rings have been told to pop this session. A
  /// ring pops when this moves past what it last saw.
  int popSerial(SkillId skill) => _popSerial[skill] ?? 0;

  /// The key an unlock's NEW mark is held under.
  static String unlockKey(SkillId skill, SkillUnlock unlock) =>
      '${skill.name}|${unlock.category}|${unlock.name}';

  /// The key a recipe's NEW mark is held under: the same one its row in
  /// the skill's unlock list gets.
  static String recipeKey(SkillId skill, String recipeName) =>
      '${skill.name}|Recipe|$recipeName';

  bool isNew(String key) => _fresh.contains(key);

  /// Whether any of [skill]'s unlocks are still marked NEW.
  bool hasNewFor(SkillId skill) {
    final prefix = '${skill.name}|';
    return _fresh.any((k) => k.startsWith(prefix));
  }

  /// Whether any unlock at all is still marked NEW.
  bool get hasAnyNew => _fresh.isNotEmpty;

  // ---- acting ----

  /// Compares the levels now with the ones last seen and celebrates every
  /// rise. Wired to the player data, so it runs whenever xp lands.
  void check() {
    final now = _levels();
    var changed = false;
    for (final skill in _skills) {
      final before = _known[skill] ?? now[skill]!;
      final after = now[skill]!;
      if (after > before) {
        _celebrate(skill, before, after);
        changed = true;
      }
    }
    _known = now;
    if (changed) notifyListeners();
  }

  /// Takes the levels as they stand as already seen, celebrating nothing:
  /// for an offline settle, whose levels the offline dialog reports.
  void rebaseline() => _known = _levels();

  /// Takes the levels an offline settle brought as seen - no pop, no
  /// haptic, no ribbon: the offline dialog is their celebration - but marks
  /// everything they unlocked NEW, so the Skills tab still points at it.
  void absorbOffline() {
    final now = _levels();
    var marked = false;
    for (final skill in _skills) {
      final before = _known[skill] ?? now[skill]!;
      final after = now[skill]!;
      if (after <= before) continue;
      for (final u in unlocksBetween(skill, before, after)) {
        marked = _fresh.add(unlockKey(skill, u)) || marked;
      }
    }
    _known = now;
    if (marked) notifyListeners();
  }

  /// [skill]'s unlocks whose level falls in (from, to], lowest first.
  List<SkillUnlock> unlocksBetween(SkillId skill, int from, int to) =>
      _unlocksFor(skill)
          .where((u) => u.levelRequirement > from && u.levelRequirement <= to)
          .toList()
        ..sort((a, b) => a.levelRequirement.compareTo(b.levelRequirement));

  /// Takes the ribbon on show away, so the next one waiting comes up.
  void dismissRibbon() {
    if (_ribbons.isEmpty) return;
    _ribbons.removeAt(0);
    notifyListeners();
  }

  void markSeen(String key) {
    if (_fresh.remove(key)) notifyListeners();
  }

  /// Clears the NEW mark on every one of [skill]'s unlocks. The skill screen
  /// calls this just after it unmounts, which can be after the session it
  /// belonged to is gone: the marks still clear, with no one left to tell.
  void markSkillSeen(SkillId skill) {
    final prefix = '${skill.name}|';
    final before = _fresh.length;
    _fresh.removeWhere((k) => k.startsWith(prefix));
    if (_fresh.length != before && !_disposed) notifyListeners();
  }

  void _celebrate(SkillId skill, int from, int to) {
    _popSerial[skill] = popSerial(skill) + 1;
    _haptic();

    final unlocks =
        _unlocksFor(skill)
            .where((u) => u.levelRequirement > from && u.levelRequirement <= to)
            .toList()
          ..sort((a, b) => a.levelRequirement.compareTo(b.levelRequirement));
    if (unlocks.isEmpty) return;
    for (final u in unlocks) {
      _fresh.add(unlockKey(skill, u));
    }

    // the same skill again while its ribbon waits or shows: one ribbon for
    // the whole climb, not a stack of them
    final i = _ribbons.indexWhere((r) => r.skill == skill);
    if (i >= 0) {
      final old = _ribbons[i];
      _ribbons[i] = LevelUp(
        skill: skill,
        from: old.from,
        to: to,
        unlocks: [...old.unlocks, ...unlocks],
        serial: ++_serial,
      );
      return;
    }
    _ribbons.add(
      LevelUp(
        skill: skill,
        from: from,
        to: to,
        unlocks: unlocks,
        serial: ++_serial,
      ),
    );
  }
}

/// The level-up controller over [context], listened to, or null where none
/// is provided — a widget pumped on its own in a test, or a screen built
/// outside the app — so the rings and cards it decorates still draw.
LevelUpController? watchLevelUps(BuildContext context) {
  try {
    return Provider.of<LevelUpController>(context);
  } on ProviderNotFoundException {
    return null;
  }
}

/// As [watchLevelUps], without listening: for taps and teardown.
LevelUpController? readLevelUps(BuildContext context) {
  try {
    return Provider.of<LevelUpController>(context, listen: false);
  } on ProviderNotFoundException {
    return null;
  }
}
