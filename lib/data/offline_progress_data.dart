import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zone_id.dart';
import 'inventory_data.dart';
import 'skill_data.dart';
import '../catalogs/items/items.dart';

/// Everything one offline settle paid out, merged into a single summary.
///
/// The offline window can fire the bound action more than once (a locked
/// boost splits it into a boosted stretch and an unboosted remainder), and
/// an explore settles a whole batch in one fire, so this is an aggregate
/// rather than a log of individual actions.
class OfflineProgressReport {
  /// How long the player was away, as the settle measured it.
  Duration timeAway = Duration.zero;

  /// The absence ran past [OfflineProgressSystem.maxOfflineDuration], so
  /// only its first stretch paid out.
  bool capped = false;

  /// Actions the settle paid for, summed across every stretch.
  int actionCount = 0;

  /// Xp gained per skill.
  Map<SkillId, double> xp = {};

  /// What was gained. An inventory rather than a plain list because the
  /// stacks have to merge and equipment instances never stack.
  InventoryData items = InventoryData(itemMap: {});

  /// Entities exploring turned up, counted by kind. The zone keeps them;
  /// this is what to tell the player they walked into while away.
  Map<EntityId, int> entities = {};

  /// Entities the bound action killed, counted by kind. Combat kills and
  /// gathering nodes both land here - anything an encounter took down.
  Map<EntityId, int> entitiesDefeated = {};

  /// Potions the settle drank to keep their buffs up, counted by kind. The
  /// stack visibly shrank, so the player is told what it went on.
  Map<ItemId, int> potionsUsed = {};

  /// The fight killed the player while they were away. They come back on
  /// 1 hp with the loop stopped, exactly as a death on screen leaves them.
  bool died = false;

  /// What killed them, and how far into the gap it happened.
  EntityId? killedBy;
  Duration? diedAfter;

  // ---- what the activity was ----

  /// What the loop was doing, in the activity log's words ("Ran Silt
  /// Warrens in Mudmouth"). Empty when nothing was bound.
  String headline = '';

  /// The skill the action trains, for the header's icon.
  SkillId activitySkill = SkillId.NULL;

  // ---- why it stopped ----

  /// How far into the gap the loop stopped short of it, when it did and
  /// the player did not die: materials ran out, a node was stripped.
  Duration? stoppedAfter;

  /// The input whose stack the settle emptied, when one did: the likeliest
  /// reason the loop stopped.
  ItemId? outOf;

  // ---- what it used ----

  /// Food eaten while away, by hand or by the auto-eater.
  Map<ItemId, int> foodEaten = {};

  /// Everything else the settle consumed - crafting inputs, fuel - worked
  /// out as before + gained - after for each item. Potions and food are
  /// kept apart in [potionsUsed] and [foodEaten].
  Map<ItemId, int> spent = {};

  // ---- dungeons ----

  /// The dungeon the loop was running, when it was.
  DungeonId dungeonId = DungeonId.NULL;

  /// Chests the full clears earned.
  int chestsEarned = 0;

  /// Clears of each floor, by floor index.
  Map<int, int> floorClears = {};

  /// Kills on each floor, by floor index.
  Map<int, Map<EntityId, int>> floorDefeated = {};

  /// The floor the player died on.
  int? diedOnFloor;

  /// Bosses killed for the first time ever.
  List<EntityId> firstBossKills = [];

  /// Damage the fights dealt.
  int damageDealt = 0;

  // ---- exploring ----

  /// Entities found for the first time on their node.
  List<EntityId> firstFinds = [];

  /// Roads that became openable while away.
  List<ZoneId> roadsOpenable = [];

  /// The zone explored, and its explored percent before and after; null
  /// when the loop was not exploring.
  ZoneId? exploredZone;
  int? exploredFrom;
  int? exploredTo;

  // ---- buffs ----

  /// Buffs and fires that ran out while away, by the item that made them.
  List<ItemId> buffsExpired = [];

  /// Fires still burning in the zone, with the time they have left.
  Map<ItemId, Duration> firesBurning = {};

  // ---- boost and stamina ----

  /// The stance a locked boost ran in: Speed or Strength. Null when the
  /// boost was never locked.
  SkillId? boostSkill;

  /// The top multiplier the boost reached.
  double boostMultiplier = 1;

  /// Seconds run boosted, run at normal speed, and spent idle recovering.
  double boostedSeconds = 0;
  double normalSeconds = 0;
  double restingSeconds = 0;

  /// The stamina bar at the start and end of the gap, and its ceiling.
  double? staminaStart;
  double? staminaEnd;
  double staminaMax = 0;

  /// The bar hit zero while a boost held it.
  bool staminaEmptied = false;

  // ---- levels and items ----

  /// Each skill's level when the gap started, for the rings and unlocks.
  Map<SkillId, int> levelsFrom = {};

  /// Items gained that the player held none of when the gap started.
  Set<ItemId> newItems = {};

  /// How many kills that adds up to, for the summary line above the tiles.
  int get enemiesDefeated =>
      entitiesDefeated.values.fold(0, (sum, count) => sum + count);

  /// Nothing worth showing the player. A settle can land here legitimately:
  /// a gap too short to complete an action, or one where the action's
  /// conditions were already unmet.
  bool get isEmpty =>
      !died &&
      actionCount == 0 &&
      xp.isEmpty &&
      items.itemMap.isEmpty &&
      items.equipment.isEmpty &&
      entities.isEmpty &&
      entitiesDefeated.isEmpty &&
      potionsUsed.isEmpty &&
      foodEaten.isEmpty;
}

/// The buffer offline progress is collected into.
///
/// Not serialized: offline progress is recalculated from
/// [PlayerData.lastActionTime] on resume, so a report never has to survive a
/// save.
class OfflineProgressData {
  /// Up only while [ActionTimingSystem.offlineProgressUpdate] is settling.
  /// Action results are buffered while it is up and ignored otherwise, so
  /// normal play never feeds the report.
  bool processing = false;

  /// The report being filled.
  OfflineProgressReport report = OfflineProgressReport();

  /// A finished report waiting for the ui to show it.
  OfflineProgressReport? pending;

  /// A bound action handed the loop over to something else mid-batch — a
  /// dungeon card's next member, or the same card refilled for another lap.
  /// The batch stopped short of the actions it was asked for, so its
  /// segment is charged the share it actually did rather than the whole
  /// stretch. Read and cleared once per segment by
  /// [OfflineProgressSystem.settle].
  bool earlyStop = false;

  /// Bumped whenever a report becomes [pending]. The shell watches this
  /// rather than the report itself, so a second settle with identical
  /// numbers still raises the popup.
  int reportSequence = 0;
}
