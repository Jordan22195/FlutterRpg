import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import '../data/action_result.dart';
import '../data/activity_history_data.dart';
import '../data/bound_action.dart';
import '../data/skill_data.dart';

/// The bookkeeping on [ActivityHistoryData]: which entry a stretch of an
/// action belongs to, and adding what it did onto that entry. Nothing here
/// reads the wall clock; callers hand over the instant.
class ActivityHistoryService {
  /// A live stretch of the same action that comes this long after the
  /// entry's last one is a new run of it, not the old one carried on. An
  /// offline settle never splits: the action ran straight through the gap.
  static const Duration idleSplit = Duration(minutes: 30);

  /// The entry [key] adds to at [at]: the latest one when it is the same
  /// action and still running, otherwise a new one. Starting one drops the
  /// oldest past [ActivityHistoryData.maxEntries].
  ActivityLogEntry entryFor(
    ActivityHistoryData data,
    ActivityKey key,
    DateTime at, {
    bool offline = false,
  }) {
    final latest = data.latest;
    if (latest != null &&
        latest.key.sameActivity(key) &&
        (offline || at.difference(latest.endedAt) <= idleSplit)) {
      if (at.isAfter(latest.endedAt)) latest.endedAt = at;
      return latest;
    }
    final entry = ActivityLogEntry(key: key, startedAt: at);
    data.entries.add(entry);
    final over = data.entries.length - ActivityHistoryData.maxEntries;
    if (over > 0) data.entries.removeRange(0, over);
    return entry;
  }

  /// [micros] of the loop running [key], ending at [at].
  void addTime(
    ActivityHistoryData data,
    ActivityKey key,
    int micros,
    DateTime at, {
    bool offline = false,
  }) {
    if (micros <= 0) return;
    final entry = entryFor(data, key, at, offline: offline);
    entry.activeMicros += micros;
    if (offline) entry.offlineMicros += micros;
    // a brand new entry's start is where its first stretch began
    final began = at.subtract(Duration(microseconds: micros));
    if (entry.activeMicros == micros && began.isBefore(entry.startedAt)) {
      entry.startedAt = began;
    }
  }

  void addEncounterResult(
    ActivityHistoryData data,
    ActivityKey key,
    EncounterActionResult result,
    DateTime at, {
    bool offline = false,
  }) {
    if (!_hasAnything(
      result.actionsPerformed,
      result.xp,
      result.items.length + result.equipment.length,
    )) {
      return;
    }
    final entry = entryFor(data, key, at, offline: offline);
    if (result.actionsPerformed > 0) {
      entry.actionCount += result.actionsPerformed;
    }
    _addXp(entry, result.xp);
    for (final stack in result.items) {
      _add(entry.items, stack.id, stack.count);
    }
    for (final piece in result.equipment) {
      _add(entry.items, piece.id, piece.count);
    }
    for (final killed in result.entitiesDefeated) {
      _add(entry.entitiesDefeated, killed.id, killed.count);
    }
  }

  void addExploreResult(
    ActivityHistoryData data,
    ActivityKey key,
    ExploreResult result,
    DateTime at, {
    bool offline = false,
  }) {
    if (!_hasAnything(result.actionsPerformed, {
      SkillId.EXPLORATION: result.xp,
    }, result.items.length + result.entities.length)) {
      return;
    }
    final entry = entryFor(data, key, at, offline: offline);
    if (result.actionsPerformed > 0) {
      entry.actionCount += result.actionsPerformed;
    }
    _addXp(entry, {SkillId.EXPLORATION: result.xp});
    for (final stack in result.items) {
      _add(entry.items, stack.id, stack.count);
    }
    for (final found in result.entities) {
      _add(entry.entitiesFound, found.id, found.count);
    }
  }

  void addPotion(
    ActivityHistoryData data,
    ActivityKey key,
    ItemId potion,
    DateTime at, {
    bool offline = false,
  }) {
    _add(entryFor(data, key, at, offline: offline).potionsUsed, potion, 1);
  }

  void addFood(
    ActivityHistoryData data,
    ActivityKey key,
    ItemId food,
    int count,
    DateTime at, {
    bool offline = false,
  }) {
    if (count <= 0) return;
    _add(entryFor(data, key, at, offline: offline).foodEaten, food, count);
  }

  void addDeath(
    ActivityHistoryData data,
    ActivityKey key,
    EntityId? killedBy,
    DateTime at, {
    bool offline = false,
  }) {
    final entry = entryFor(data, key, at, offline: offline);
    entry.deaths++;
    if (killedBy != null) entry.killedBy = killedBy;
  }

  // a result that did nothing - a guard that declined to act - starts no
  // entry of its own
  bool _hasAnything(int actions, Map<SkillId, double> xp, int stacks) =>
      actions > 0 || stacks > 0 || xp.values.any((v) => v > 0);

  void _addXp(ActivityLogEntry entry, Map<SkillId, double> xp) {
    for (final e in xp.entries) {
      if (e.value <= 0) continue;
      entry.xp[e.key] = (entry.xp[e.key] ?? 0) + e.value;
    }
  }

  static void _add<K>(Map<K, int> map, K key, int count) {
    if (count <= 0) return;
    map[key] = (map[key] ?? 0) + count;
  }

  /// "Chopped Oak Tree in Southglen" - what the entry was, in a line.
  /// [recipeName] resolves a craft or enchant recipe id to its name.
  String headline(
    ActivityLogEntry entry, {
    String Function(String recipeId)? recipeName,
  }) {
    final key = entry.key;
    final zone = key.zoneId == ZoneId.NULL ? null : key.zoneId.definition.name;
    final where = zone == null ? '' : ' in $zone';
    String target() =>
        key.entityId == EntityId.NULL ? '' : ' ${key.entityId.definition.name}';
    String recipe() {
      if (key.recipeId.isEmpty) return '';
      return ' ${recipeName?.call(key.recipeId) ?? key.recipeId}';
    }

    switch (key.kind) {
      case BoundActionKind.EXPLORE:
        return 'Explored${zone == null ? '' : ' $zone'}';
      case BoundActionKind.ENCOUNTER:
        return '${_encounterVerb(key.skill)}${target()}$where';
      case BoundActionKind.CRAFT:
        return 'Crafted${recipe()}$where';
      case BoundActionKind.ENCHANT:
        return 'Enchanted${recipe()}$where';
      case BoundActionKind.DUNGEON_SLOT:
        final name = key.dungeonId == DungeonId.NULL
            ? 'a dungeon'
            : key.dungeonId.definition.name;
        return 'Ran $name$where';
      case BoundActionKind.TRAVEL:
        return 'Travelled${zone == null ? '' : ' to $zone'}';
    }
  }

  /// "defeated 50, gained 48 items, 1,200 xp, used 2 potions" - the
  /// entry's totals in a line, leaving out what it has none of.
  String summary(ActivityLogEntry entry) {
    final parts = <String>[];
    if (entry.totalDefeated > 0) parts.add('defeated ${entry.totalDefeated}');
    final found = entry.entitiesFound.values.fold(0, (a, b) => a + b);
    if (found > 0) parts.add('found $found');
    if (entry.totalItems > 0) {
      parts.add(
        'gained ${entry.totalItems} item${entry.totalItems == 1 ? '' : 's'}',
      );
    }
    if (entry.totalXp >= 1) parts.add('${entry.totalXp.floor()} xp');
    if (entry.totalPotions > 0) {
      parts.add(
        'used ${entry.totalPotions} '
        'potion${entry.totalPotions == 1 ? '' : 's'}',
      );
    }
    if (entry.totalFood > 0) parts.add('ate ${entry.totalFood} food');
    if (entry.deaths > 0) {
      parts.add('died${entry.deaths > 1 ? ' ${entry.deaths}×' : ''}');
    }
    return parts.join(', ');
  }

  static String _encounterVerb(SkillId skill) {
    switch (skill) {
      case SkillId.WOODCUTTING:
        return 'Chopped';
      case SkillId.MINING:
        return 'Mined';
      case SkillId.FISHING:
        return 'Fished';
      case SkillId.HERBALISM:
        return 'Gathered';
      case SkillId.ATTACK:
      case SkillId.RANGED:
      case SkillId.MAGIC:
      case SkillId.DEFENCE:
        return 'Fought';
      default:
        return 'Worked';
    }
  }
}
