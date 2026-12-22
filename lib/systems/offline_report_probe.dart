import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zone_id.dart';
import '../data/buff_data.dart';
import '../data/dungeon_progress_data.dart';
import '../data/dungeon_run.dart';
import '../data/inventory_data.dart';
import '../data/offline_progress_data.dart';
import '../data/skill_data.dart';

/// The state an offline settle started from, kept so the report can be
/// filled by comparing it with the state the settle left behind.
class OfflineSnapshot {
  OfflineSnapshot._({
    required this.headline,
    required this.activitySkill,
    required this.levels,
    required this.items,
    required this.equipmentIds,
    required this.dungeonId,
    required this.runs,
    required this.chests,
    required this.zone,
    required this.exploring,
    required this.explored,
    required this.openable,
    required this.globalBuffs,
    required this.zoneBuffs,
  });

  final String headline;
  final SkillId activitySkill;
  final Map<SkillId, int> levels;
  final Map<ItemId, int> items;
  final Set<ItemId> equipmentIds;
  final DungeonId dungeonId;
  final Map<int, int> runs;
  final int chests;
  final ZoneId zone;
  final bool exploring;
  final int explored;
  final Set<ZoneId> openable;
  final Set<ItemId> globalBuffs;
  final Set<ItemId> zoneBuffs;
}

/// Reads what an offline settle did to the game around the action - the
/// dungeon's clears and chests, roads and exploration, buffs running out,
/// what the bag spent - by snapshotting before the settle and comparing
/// after. Everything the bound actions report themselves goes through
/// [OfflineProgressService]; this covers what only shows as a change.
class OfflineReportProbe {
  OfflineReportProbe({
    required this.inventory,
    required this.buffs,
    required this.dungeonRun,
    required this.dungeonProgress,
    required this.currentZone,
    required this.levelOf,
    required this.describe,
    required this.isExploring,
    required this.zonePercent,
    required this.openablePaths,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final InventoryData inventory;
  final BuffData Function() buffs;
  final DungeonRun dungeonRun;
  final DungeonProgressData dungeonProgress;
  final ZoneId Function() currentZone;
  final int Function(SkillId) levelOf;

  /// What the loop is doing, in the activity log's words, and the skill it
  /// trains; null with nothing bound.
  final ({String headline, SkillId skill})? Function() describe;
  final bool Function() isExploring;
  final int Function(ZoneId) zonePercent;
  final List<ZoneId> Function(ZoneId) openablePaths;
  final DateTime Function() _clock;

  static final _skills = [
    for (final id in SkillId.values)
      if (id != SkillId.NULL) id,
  ];

  OfflineSnapshot capture() {
    final what = describe();
    final zone = currentZone();
    final dungeon = dungeonRun.active ? dungeonRun.dungeonId : DungeonId.NULL;
    final b = buffs();
    return OfflineSnapshot._(
      headline: what?.headline ?? '',
      activitySkill: what?.skill ?? SkillId.NULL,
      levels: {for (final id in _skills) id: levelOf(id)},
      items: Map.of(inventory.itemMap),
      equipmentIds: {for (final e in inventory.equipment) e.id},
      dungeonId: dungeon,
      runs: dungeon == DungeonId.NULL
          ? const {}
          : Map.of(dungeonProgress.runs[dungeon] ?? const {}),
      chests: dungeon == DungeonId.NULL
          ? 0
          : dungeonProgress.chests[dungeon] ?? 0,
      zone: zone,
      exploring: isExploring(),
      explored: zonePercent(zone),
      openable: openablePaths(zone).toSet(),
      globalBuffs: b.globalBuffs.keys.toSet(),
      zoneBuffs: {for (final f in (b.zoneBuffs[zone] ?? const {}).values) f.id},
    );
  }

  void fill(OfflineSnapshot before, OfflineProgressReport report) {
    report.headline = before.headline;
    report.activitySkill = before.activitySkill;
    report.levelsFrom = Map.of(before.levels);

    _items(before, report);
    _dungeon(before, report);
    _exploring(before, report);
    _buffs(before, report);
  }

  void _items(OfflineSnapshot before, OfflineProgressReport report) {
    final gained = report.items.itemMap;
    for (final id in gained.keys) {
      if ((before.items[id] ?? 0) <= 0) report.newItems.add(id);
    }
    for (final piece in report.items.equipment) {
      if (!before.equipmentIds.contains(piece.id)) report.newItems.add(piece.id);
    }

    // consumed = what it had + what came in - what is left. potions and
    // food are counted where they were drunk and eaten
    final after = inventory.itemMap;
    for (final id in {...before.items.keys, ...gained.keys}) {
      final used =
          (before.items[id] ?? 0) +
          (gained[id] ?? 0) -
          (after[id] ?? 0) -
          (report.potionsUsed[id] ?? 0) -
          (report.foodEaten[id] ?? 0);
      if (used > 0) report.spent[id] = used;
    }

    // a loop that stopped short most likely ran out of what it was eating
    if (report.stoppedAfter != null) {
      for (final id in report.spent.keys) {
        if ((after[id] ?? 0) <= 0) {
          report.outOf = id;
          break;
        }
      }
    }
  }

  void _dungeon(OfflineSnapshot before, OfflineProgressReport report) {
    final id = before.dungeonId;
    if (id == DungeonId.NULL || !id.isReal) return;
    report.dungeonId = id;
    final runs = dungeonProgress.runs[id] ?? const {};
    final entries = id.definition.entries;
    for (final floor in runs.keys) {
      final was = before.runs[floor] ?? 0;
      final now = runs[floor] ?? 0;
      if (now <= was) continue;
      report.floorClears[floor] = now - was;
      // a boss floor cleared for the first time ever: its boss is the last
      // member of the card
      if (was == 0 && floor < entries.length) {
        final members = entries[floor].entities;
        if (members.isNotEmpty) {
          final boss = members.last.entityId;
          final def = boss.definition;
          if (def is CombatEntityDefinition && def.isDungeonBoss) {
            report.firstBossKills.add(boss);
          }
        }
      }
    }
    final chests = (dungeonProgress.chests[id] ?? 0) - before.chests;
    if (chests > 0) report.chestsEarned = chests;
  }

  void _exploring(OfflineSnapshot before, OfflineProgressReport report) {
    final zone = before.zone;
    if (before.exploring) {
      report.exploredZone = zone;
      report.exploredFrom = before.explored;
      report.exploredTo = zonePercent(zone);
    }
    for (final to in openablePaths(zone)) {
      if (!before.openable.contains(to)) report.roadsOpenable.add(to);
    }
  }

  void _buffs(OfflineSnapshot before, OfflineProgressReport report) {
    final b = buffs();
    final now = _clock();
    final fires = {
      for (final f in (b.zoneBuffs[before.zone] ?? const {}).values) f.id: f,
    };
    for (final id in before.globalBuffs) {
      if (!b.globalBuffs.containsKey(id)) report.buffsExpired.add(id);
    }
    for (final id in before.zoneBuffs) {
      if (!fires.containsKey(id)) report.buffsExpired.add(id);
    }
    for (final f in fires.values) {
      final left = f.expirationTime.difference(now);
      if (left > Duration.zero) report.firesBurning[f.id] = left;
    }
  }
}
