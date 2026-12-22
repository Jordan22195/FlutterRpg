import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/entities/entities.dart';
import '../data/action_result.dart';
import '../data/offline_progress_data.dart';
import '../data/skill_data.dart';
import 'inventory_service.dart';
import '../catalogs/items/items.dart';

/// Collects what an offline settle paid out into one report, and hands the
/// finished report to the ui.
///
/// Every recording method is a no-op while [OfflineProgressData.processing]
/// is down, so the action controllers can call in unconditionally: the
/// buffer only opens for the stretch of a settle.
///
/// Everything in the report comes from the action results: the items, the
/// kills, the xp, and the count of actions that actually happened. Nothing
/// is inferred from the player's own totals, and nothing is counted before
/// the action has had its say - an action that declines to act (its fire
/// went out, its materials ran out) reports the nothing it did.
class OfflineProgressService {
  final InventoryService _inventoryService;

  OfflineProgressService(this._inventoryService);

  /// Told of every result handed in, live or settling - unlike the report,
  /// which only takes them while a settle is under way. Every action
  /// already reports here, so this is where the activity log listens.
  ActionResultObserver? observer;

  /// How long the player has to have been away before a settle is worth a
  /// popup. Progress still settles below this - [ActionTimingService
  /// .offlineThreshold] is only a few seconds, and backgrounding the app for
  /// a moment should not raise a dialog.
  static const Duration reportThreshold = Duration(seconds: 5);

  /// Opens the buffer for one settle, discarding whatever the last one left.
  void begin(OfflineProgressData data, Duration timeAway) {
    data.report = OfflineProgressReport()..timeAway = timeAway;
    data.earlyStop = false;
    data.processing = true;
  }

  /// Potions the settle drank to keep their buffs up. Counted so the report
  /// can say where the stack went.
  void recordPotionsUsed(OfflineProgressData data, List<ItemId> ids) {
    if (!data.processing) return;
    for (final id in ids) {
      data.report.potionsUsed.update(id, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  /// [floor] is the dungeon floor the result was fought on, when the loop
  /// was running one, so the report can split kills by floor.
  void record(
    OfflineProgressData data,
    EncounterActionResult result, {
    int? floor,
  }) {
    observer?.onEncounterResult(result);
    if (!data.processing) return;
    _recordActions(data, result.actionsPerformed);
    if (result.damageDone > 0) data.report.damageDealt += result.damageDone;
    _recordXp(data, result.xp);
    _inventoryService.addItems(data.report.items, result.items);
    for (final item in result.equipment) {
      // its own copy: sharing one instance between two inventories would
      // double-count when stacks merge. a copy is a single piece, so a
      // batch's stack size is carried across explicitly.
      _inventoryService.addEquipment(
        data.report.items,
        item.copy()..count = item.count,
      );
    }
    for (final entity in result.entitiesDefeated) {
      if (entity.count <= 0) continue;
      data.report.entitiesDefeated.update(
        entity.id,
        (count) => count + entity.count,
        ifAbsent: () => entity.count,
      );
      if (floor != null && floor >= 0) {
        data.report.floorDefeated
            .putIfAbsent(floor, () => {})
            .update(
              entity.id,
              (count) => count + entity.count,
              ifAbsent: () => entity.count,
            );
      }
    }
  }

  /// [count] of [food] eaten while the settle ran.
  void recordFood(OfflineProgressData data, ItemId food, int count) {
    if (!data.processing || count <= 0) return;
    data.report.foodEaten.update(
      food,
      (n) => n + count,
      ifAbsent: () => count,
    );
  }

  /// Explore has its own result type: it settles a whole batch in one fire
  /// rather than one action at a time, and what it turns up is as much
  /// entities as loot.
  /// Xp the settle paid outside any action - the core skills, trained off
  /// the stamina bar.
  void recordXp(OfflineProgressData data, Map<SkillId, double> xp) {
    if (!data.processing) return;
    _recordXp(data, xp);
  }

  void recordExplore(OfflineProgressData data, ExploreResult result) {
    observer?.onExploreResult(result);
    if (!data.processing) return;
    _recordActions(data, result.actionsPerformed);
    // explore trains one skill, so its result carries a bare number rather
    // than a map
    _recordXp(data, {SkillId.EXPLORATION: result.xp});
    _inventoryService.addItems(data.report.items, result.items);
    for (final first in result.firstDiscoveries) {
      if (!data.report.firstFinds.contains(first)) {
        data.report.firstFinds.add(first);
      }
    }
    for (final entity in result.entities) {
      if (entity.count <= 0) continue;
      data.report.entities.update(
        entity.id,
        (count) => count + entity.count,
        ifAbsent: () => entity.count,
      );
    }
  }

  /// The batch that just fired handed its loop over to something else part
  /// way through the stretch it was given — a dungeon card's next member,
  /// or the card refilled for another lap. The settle needs to know,
  /// because the actions it reported cover only the part of the segment it
  /// spent before the hand-off.
  void recordEarlyStop(OfflineProgressData data) {
    if (!data.processing) return;
    data.earlyStop = true;
  }

  /// Reads the hand-off flag and puts it back down, so one segment's
  /// hand-off is never charged to the next.
  bool takeEarlyStop(OfflineProgressData data) {
    final stopped = data.earlyStop;
    data.earlyStop = false;
    return stopped;
  }

  /// The fight that killed the player, and when. A death always earns a
  /// report, however short the gap that held it.
  void recordDeath(OfflineProgressData data, {EntityId? killedBy, int? floor}) {
    observer?.onDeath(killedBy);
    if (!data.processing) return;
    data.report.died = true;
    data.report.killedBy = killedBy;
    if (floor != null && floor >= 0) data.report.diedOnFloor = floor;
  }

  /// How far into the gap the death landed. Known only once the settle has
  /// finished walking, so it arrives separately from [recordDeath].
  void recordDeathTime(OfflineProgressData data, Duration after) {
    data.report.diedAfter = after;
  }

  /// Closes the buffer. A report that is empty, or covers too short a gap to
  /// be worth interrupting the player over, is dropped rather than shown.
  ///
  /// One that lands while the last is still waiting to be read - its dialog
  /// up when the app went away again - is folded into that one instead of
  /// replacing or queueing behind it. The dialog is what [consume]s, so
  /// otherwise closing it would throw away a gap the player never saw, and
  /// they would come back from hours away to a summary of the minute before.
  void finish(OfflineProgressData data) {
    data.processing = false;
    if (data.report.isEmpty) return;
    final unread = data.pending;
    if (unread != null) {
      _merge(unread, data.report);
      data.reportSequence++;
      return;
    }
    // dying is always worth saying, however brief the gap
    if (!data.report.died && data.report.timeAway < reportThreshold) return;
    data.pending = data.report;
    data.reportSequence++;
  }

  /// Called once the ui has shown the report.
  void consume(OfflineProgressData data) {
    data.pending = null;
  }

  /// Adds [later] - the gap after [into]'s - onto [into]: one absence, as
  /// long as the two together, that paid out everything both did.
  void _merge(OfflineProgressReport into, OfflineProgressReport later) {
    if (later.died) {
      into.died = true;
      into.killedBy = later.killedBy;
      // its clock started where the first gap ended
      if (later.diedAfter != null) {
        into.diedAfter = into.timeAway + later.diedAfter!;
      }
    }
    if (later.stoppedAfter != null) {
      into.stoppedAfter = into.timeAway + later.stoppedAfter!;
    }
    if (later.diedOnFloor != null) into.diedOnFloor = later.diedOnFloor;
    into.outOf = later.outOf ?? into.outOf;
    if (into.headline.isEmpty) {
      into.headline = later.headline;
      into.activitySkill = later.activitySkill;
    }
    if (into.dungeonId == DungeonId.NULL) into.dungeonId = later.dungeonId;
    into.chestsEarned += later.chestsEarned;
    into.damageDealt += later.damageDealt;
    for (final e in later.floorClears.entries) {
      into.floorClears.update(e.key, (n) => n + e.value, ifAbsent: () => e.value);
    }
    for (final floor in later.floorDefeated.entries) {
      final to = into.floorDefeated.putIfAbsent(floor.key, () => {});
      for (final e in floor.value.entries) {
        to.update(e.key, (n) => n + e.value, ifAbsent: () => e.value);
      }
    }
    void addNew<T>(List<T> to, List<T> from) {
      for (final x in from) {
        if (!to.contains(x)) to.add(x);
      }
    }

    addNew(into.firstBossKills, later.firstBossKills);
    addNew(into.firstFinds, later.firstFinds);
    addNew(into.roadsOpenable, later.roadsOpenable);
    addNew(into.buffsExpired, later.buffsExpired);
    // the later gap's fires are the ones still burning now
    into.firesBurning = later.firesBurning;
    into.buffsExpired.removeWhere(later.firesBurning.containsKey);
    if (later.exploredZone != null) {
      if (into.exploredZone != later.exploredZone) {
        into.exploredFrom = later.exploredFrom;
      }
      into.exploredZone = later.exploredZone;
      into.exploredTo = later.exploredTo;
    }
    // boost: durations add, the start is the first gap's and the end the
    // second's
    into.boostSkill ??= later.boostSkill;
    if (later.boostMultiplier > into.boostMultiplier) {
      into.boostMultiplier = later.boostMultiplier;
    }
    into.boostedSeconds += later.boostedSeconds;
    into.normalSeconds += later.normalSeconds;
    into.restingSeconds += later.restingSeconds;
    into.staminaStart ??= later.staminaStart;
    into.staminaEnd = later.staminaEnd ?? into.staminaEnd;
    if (later.staminaMax > 0) into.staminaMax = later.staminaMax;
    into.staminaEmptied = into.staminaEmptied || later.staminaEmptied;
    for (final e in later.levelsFrom.entries) {
      into.levelsFrom.putIfAbsent(e.key, () => e.value);
    }
    into.newItems.addAll(later.newItems);
    into.timeAway += later.timeAway;
    into.capped = into.capped || later.capped;
    into.actionCount += later.actionCount;
    for (final entry in later.xp.entries) {
      into.xp.update(
        entry.key,
        (total) => total + entry.value,
        ifAbsent: () => entry.value,
      );
    }
    _inventoryService.addItems(
      into.items,
      _inventoryService.getObjectStackList(later.items),
    );
    for (final piece in later.items.equipment) {
      _inventoryService.addEquipment(
        into.items,
        piece.copy()..count = piece.count,
      );
    }
    void addCounts<K>(Map<K, int> to, Map<K, int> from) {
      for (final entry in from.entries) {
        to.update(
          entry.key,
          (n) => n + entry.value,
          ifAbsent: () => entry.value,
        );
      }
    }

    addCounts(into.entities, later.entities);
    addCounts(into.entitiesDefeated, later.entitiesDefeated);
    addCounts(into.potionsUsed, later.potionsUsed);
    addCounts(into.foodEaten, later.foodEaten);
    addCounts(into.spent, later.spent);
  }

  /// The actions one fire actually performed, which is not always the count
  /// it was handed.
  void _recordActions(OfflineProgressData data, int count) {
    if (count <= 0) return;
    data.report.actionCount += count;
  }

  void _recordXp(OfflineProgressData data, Map<SkillId, double> xp) {
    for (final entry in xp.entries) {
      if (entry.value <= 0) continue;
      data.report.xp.update(
        entry.key,
        (total) => total + entry.value,
        ifAbsent: () => entry.value,
      );
    }
  }
}

/// Something that wants every action result as it lands, live or offline.
/// Called before the report's own processing check.
abstract interface class ActionResultObserver {
  void onEncounterResult(EncounterActionResult result);
  void onExploreResult(ExploreResult result);
  void onDeath(EntityId? killedBy);
}
