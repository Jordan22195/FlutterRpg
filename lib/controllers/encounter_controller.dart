import '../data/regen_details.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/world_data.dart';
import 'package:rpg/services/weighted_drop_table_service.dart';
import 'package:rpg/services/exploration_service.dart';
import '../data/bound_action.dart';
import '../data/offline_progress_data.dart';
import '../services/offline_progress_service.dart';
import '../catalogs/dungeons/dungeons.dart';
import '../data/dungeon_run.dart';
import '../data/entity_queue.dart';
import '../data/encounter_data.dart';
import '../data/floor_clear_summary.dart';
import '../services/dungeon_service.dart';
import '../services/encounter_service.dart';
import '../data/dungeon_progress_data.dart';
import '../systems/dungeon_system.dart';
import '../systems/encounter_system.dart';
import '../services/inventory_service.dart';
import '../data/ObjectStack.dart';

// controllers coordinate between ui and systems or services
// systems coordinate multiple services

class EncounterController extends ChangeNotifier {
  // nonserialized data
  final EncounterData _encounterState;

  // controllers
  final ActionTimingController _actionTimingController;

  // data
  final PlayerData _playerState;
  final WorldData _worldState;
  final InventoryData _inventoryState;
  final DungeonRun _dungeonRun;
  final DungeonProgressData _dungeonProgress;
  final OfflineProgressData _offlineProgressData;

  // services
  final EncounterService _encounterService;
  final OfflineProgressService _offlineProgressService;
  final ExplorationService _explorationService;
  final PlayerDataService _playerDataService;
  final InventoryService _inventoryService;
  final DungeonService _dungeonService;

  //systems
  final EncounterSystem _encounterSystem;
  final DungeonSystem _dungeonSystem;

  EncounterActionResult latestActionResult = EncounterActionResult();

  // increments every time an encounter action fires; lets the ui replay
  // per-action feedback (damage numbers) even when the value repeats
  int actionSequence = 0;

  // last damage the combat entity dealt to the player, with its own
  // sequence so the ui can replay the hit feedback
  int latestEntityDamage = 0;
  int entityAttackSequence = 0;
  DateTime? _lastEntityAttackAt;

  // increments each time the player is killed in an encounter. the shell
  // watches this to drop back to the map screen and announce the death;
  // a sequence (rather than a flag) so repeat deaths always register
  int deathSequence = 0;

  /// How long the loop stands still on a cleared floor's summary before the
  /// next floor starts on its own. Zero runs straight on, as laps settled
  /// with the app closed always do.
  Duration floorIntermission = const Duration(seconds: 6);

  /// How long the cleared floor stays on screen as it fell before the
  /// summary takes over, so the killing blow gets a moment to land.
  Duration summaryDelay = const Duration(milliseconds: 500);

  /// The floor just cleared, while the loop pauses on it before the next.
  FloorClearSummary? _intermission;
  FloorClearSummary? get intermission => _intermission;

  /// Whether the pause has got past [summaryDelay], so the summary shows.
  bool _summaryShowing = false;
  bool get summaryShowing => _intermission != null && _summaryShowing;
  Timer? _summaryTimer;

  /// The summary's Cancel was pressed: the loop has stopped, and the
  /// summary stays up — with no countdown — until the player moves on.
  bool _intermissionStopped = false;
  bool get intermissionStopped => _intermission != null && _intermissionStopped;

  void _clearIntermission() {
    _intermission = null;
    _summaryShowing = false;
    _intermissionStopped = false;
    _summaryTimer?.cancel();
    _summaryTimer = null;
  }

  @override
  void dispose() {
    _summaryTimer?.cancel();
    super.dispose();
  }

  /// The last frame the running floor's lap clock was moved on at; null
  /// while the loop isn't running a floor.
  DateTime? _lastLapFrameAt;

  EncounterController({
    required PlayerData playerData,
    required EncounterData encounterState,
    required DungeonRun dungeonRun,
    required DungeonProgressData dungeonProgress,
    required DungeonService dungeonService,

    required EncounterService encounterService,
    required WorldData worldState,
    required ExplorationService explorationService,
    required ActionTimingController actionTimingController,
    required WeightedDropTableService dropTableService,
    required PlayerDataService playerDataService,
    required InventoryData inventoryState,
    required InventoryService inventoryService,
    required EncounterSystem encounterSystem,
    required DungeonSystem dungeonSystem,
    required OfflineProgressData offlineProgressData,
    required OfflineProgressService offlineProgressService,
  }) : _playerState = playerData,
       _offlineProgressData = offlineProgressData,
       _offlineProgressService = offlineProgressService,
       _encounterState = encounterState,
       _dungeonRun = dungeonRun,
       _dungeonProgress = dungeonProgress,
       _dungeonService = dungeonService,
       _encounterService = encounterService,
       _worldState = worldState,
       _explorationService = explorationService,
       _actionTimingController = actionTimingController,
       _playerDataService = playerDataService,
       _inventoryState = inventoryState,
       _encounterSystem = encounterSystem,
       _dungeonSystem = dungeonSystem,
       _inventoryService = inventoryService;

  void doFishingEncounterAction(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    latestActionResult = _encounterSystem.executeFishingAction(
      playerState: _playerState,
      encounter: _encounterState,
      world: _worldState,
      playerInventory: _inventoryState,
      actionCount: count,
      offline: offline,
      at: at,
    );
    actionSequence++;
    _recordOfflineResult();

    // the enemy that just died takes its half-wound swing with it; whatever
    // stands up next starts from the top of its interval
    if (latestActionResult.enemyDied ||
        latestActionResult.entitiesDefeated.isNotEmpty) {
      _lastEntityAttackAt = null;
    }

    // fishing spots never deplete, so they are barred from dungeon cards
    // and there is no queue to advance here

    // check action conditions are met before the action fires again
    if (!_fishingConditionsMet()) {
      _actionTimingController.stop();
    }
    notifyListeners();
  }

  void doHerbalismEncounterAction(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    finishIntermission();
    latestActionResult = _encounterSystem.executeHerbalismAction(
      playerState: _playerState,
      encounter: _encounterState,
      worldState: _worldState,
      playerInventory: _inventoryState,
      actionCount: count,
      offline: offline,
      at: at,
      span: span,
    );
    actionSequence++;
    _recordOfflineResult();
    _recordLapAction(offline: offline);

    if (_advanceDungeonQueue(offline: offline)) {
      notifyListeners();
      return;
    }

    // check action conditions are met before the action fires again
    if (!_herbalismConditionsMet()) {
      _actionTimingController.stop();
    }
    notifyListeners();
  }

  // basic gather conditions plus the herb's herbalism level gate
  bool _herbalismConditionsMet() {
    if (!_encounterService.herbalismConditionsMet(
          _playerState,
          _encounterState,
        ) &&
        !_waitingOnRegen()) {
      return false;
    }
    return _encounterSystem.meetsLevelRequirement(
      _playerState,
      _encounterState.entity!.id,
    );
  }

  // basic fishing conditions plus the spot's fishing level gate and a rod
  bool _fishingConditionsMet() {
    if (!_encounterService.fishingConditionsMet(
      _playerState,
      _encounterState,
    )) {
      return false;
    }
    return _encounterSystem.canWork(_playerState, _encounterState.entity!.id);
  }

  /// The pool in front of the player is out, but it is a zone's farm pool
  /// whose nodes are regrowing: the farm waits for the next one rather than
  /// stopping (design/EXPLORATION_NODES.md §3). Still needs a live player.
  bool _waitingOnRegen() {
    final e = _encounterState.entity;
    if (e == null || !_encounterState.isActive) return false;
    if (e is CombatEntity && _playerState.hitpoints <= 0) return false;
    return e.count <= 0 &&
        _encounterSystem.waitsForRegen(_playerState, _worldState, e);
  }

  /// The entity in view's count and how far its next one is through
  /// growing back, brought up to now.
  /// Null for anything nodes don't fill — a dungeon member, a fishing spot.
  ({int count, double? progress})? regenStatus() {
    final e = getActiveEntity();
    return _encounterSystem.regenStatus(_playerState, _worldState, e);
  }

  /// The pool in view's count, cap and regen rate, brought up to now: what
  /// the count pill's details popup shows. Null for anything nodes don't
  /// fill.
  RegenDetails? regenDetails() {
    final e = getActiveEntity();
    return _encounterSystem.regenDetails(_playerState, _worldState, e);
  }

  // basic fight-or-gather conditions plus, for a tree or ore, the tool
  bool _encounterConditionsMet() {
    if (!_encounterService.encounterConditionsMet(
          _playerState,
          _encounterState,
        ) &&
        !_waitingOnRegen()) {
      return false;
    }
    return _encounterSystem.hasRequiredTool(
      _playerState,
      _encounterState.entity!.id,
    );
  }

  // function bound to action button in startEncounterAction.
  // This executes periodically.
  //
  void doEncounterAction(
    int count, {
    bool offline = false,
    DateTime? at,
    Duration? span,
  }) {
    // an action can only fire into a paused floor from outside the live
    // loop — a settle, a test driving it by hand. the pause is over then:
    // run on first, or the spent floor would book its clear a second time
    finishIntermission();
    latestActionResult = _encounterSystem.executePlayerAction(
      playerState: _playerState,
      encounter: _encounterState,
      worldState: _worldState,
      playerInventory: _inventoryState,
      instantRespawn: _dungeonService.runningEntity(_dungeonRun) != null,
      actionCount: count,
      offline: offline,
      at: at,
      span: span,
    );
    actionSequence++;
    _recordOfflineResult();
    _recordLapAction(offline: offline);

    // the fight killed the player while they were away. this sits above the
    // queue advance for the same reason the shell checks death first: a
    // death inside a dungeon card ends the run, it does not hand off to the
    // next card. from here it is the live death path - the loop stops, they
    // come back on 1 hp, and the shell unwinds the map and leaves the run.
    if (latestActionResult.playerDied) {
      _offlineProgressService.recordDeath(
        _offlineProgressData,
        killedBy: _encounterState.entity?.id,
        floor: _runningFloor(),
      );
      _actionTimingController.stop();
      _playerDataService.heal(1, _playerState);
      deathSequence++;
      notifyListeners();
      return;
    }

    // a dungeon card is a queue: a spent member hands off to the next one
    // before the conditions below get a chance to stop the loop
    if (_advanceDungeonQueue(offline: offline)) {
      notifyListeners();
      return;
    }

    // check action conditions are met before the action fires again
    if (!_encounterConditionsMet()) {
      // stop action timing
      _actionTimingController.stop();
      // todo reset encouter state
    }
    notifyListeners();
  }

  // ---- dungeon cards ----

  /// Called when a floor's queue changes under the dungeon list: its next
  /// member steps up, it laps and refills, or it is sent back to the top.
  /// A refill builds the floor afresh, so the list has to be told to read
  /// it again or it keeps drawing the spent members. Wired to the dungeon
  /// controller in GameSessionFactory; this controller can't see it.
  VoidCallback? onDungeonFloorChanged;

  /// The dungeon floor open on the encounter screen. Entering a floor opens
  /// it without starting it — the action button does that — so until then
  /// the screen shows the floor's lead member off this rather than off the
  /// running floor. [preview] stands in for the floor while the run is in
  /// another dungeon (or none); once the run is in this one, the live floor
  /// is read instead.
  ({DungeonId id, int index, EntityQueue preview})? _viewedFloor;

  /// Stands for the screen [_viewedFloor] was opened for. Separate from the
  /// view itself, which a dungeon loop moves on to the next floor while the
  /// same screen stays up.
  Object? _viewedFloorToken;

  /// The player has gone to look at a place in a zone — a firepit, a tree,
  /// a shop — while a floor may still be running. Looking costs nothing: the
  /// floor keeps looping, and only starting another action leaves it. But
  /// the screen on top is the zone's, so nothing here may resolve it to the
  /// dungeon's member. Cleared again by anything that puts a floor's own
  /// screen back in view.
  bool _viewingZoneEntity = false;

  /// The running floor's member, while its screen is the one in view; null
  /// while the player is looking at a zone place instead.
  EncounterEntity? get _runningMemberInView =>
      _viewingZoneEntity ? null : _dungeonService.runningEntity(_dungeonRun);

  /// The running floor's own screen is back in view — opened from the
  /// status row, or rebuilt on a relaunch.
  void viewRunningFloor() {
    if (!_viewingZoneEntity) return;
    _viewingZoneEntity = false;
    notifyListeners();
  }

  /// Opens floor [index] of [id] on the encounter screen without starting
  /// it. Returns a token for [closeDungeonFloor].
  Object viewDungeonFloor(DungeonId id, int index, EntityQueue preview) {
    _viewedFloor = (id: id, index: index, preview: preview);
    final token = _viewedFloorToken = Object();
    _viewingZoneEntity = false;
    final entity = preview.displayed;
    if (entity != null) _playerState.currentEntityViewId = entity.id;
    notifyListeners();
    return token;
  }

  /// Closes the floor opened by [viewDungeonFloor] — the screen it was
  /// opened for has gone. A later view is left alone.
  void closeDungeonFloor(Object token) {
    if (!identical(_viewedFloorToken, token)) return;
    _viewedFloor = null;
    _viewedFloorToken = null;
    notifyListeners();
  }

  /// The floor open on screen when it is not the one running: what the
  /// screen shows until the action button starts it. Null when no floor is
  /// open, or the open floor is already the running one.
  EntityQueue? get _idleFloor {
    final view = _viewedFloor;
    if (view == null) return null;
    if (_dungeonRun.active && _dungeonRun.dungeonId == view.id) {
      if (_dungeonRun.runningSlot == view.index) return null;
      return _dungeonService.slotAt(_dungeonRun, view.index);
    }
    return view.preview;
  }

  /// The floor open on screen that the action button would start, or null
  /// when none is open or it is already running — a press then carries on
  /// with the running floor rather than starting it over.
  ({DungeonId id, int index})? get floorToStart {
    final view = _viewedFloor;
    if (view == null || _idleFloor == null) return null;
    return (id: view.id, index: view.index);
  }

  /// Starts dungeon floor [index] — the encounter behind a floor tap. Only
  /// one floor runs at a time, so this drops whatever was running.
  bool startDungeonSlot(int index) {
    final entity = _dungeonService.slotAt(_dungeonRun, index)?.current;
    if (entity == null) return false;

    _actionTimingController.stop();
    // set before delegating: startEncounterActionFor reads the running card
    // to decide whether this start is leaving the dungeon
    _dungeonRun.runningSlot = index;
    _playerState.currentEntityViewId = entity.id;
    _viewingZoneEntity = false;
    _clearIntermission();

    return startEncounterActionFor(entity);
  }

  /// Adds this tick's drops to the running floor's lap. A lap any of whose
  /// actions settled with the app closed was not watched, and sets no best.
  void _recordLapAction({required bool offline}) {
    final running = _dungeonService.runningEntity(_dungeonRun);
    if (running == null || !identical(_encounterState.entity, running)) return;
    if (offline) _dungeonRun.lapWatched = false;
    _dungeonRun.addLapLoot(
      latestActionResult.items,
      equipment: latestActionResult.equipment,
      boss: running is CombatEntity && running.definition.isDungeonBoss,
    );
  }

  /// Adds this tick's result to the offline progress report. A no-op unless
  /// the timing system is settling time away, so normal play costs a call
  /// and a flag check.
  void _recordOfflineResult() {
    _offlineProgressService.record(
      _offlineProgressData,
      latestActionResult,
      floor: _runningFloor(),
    );
  }

  /// The dungeon floor the fight on screen belongs to, or null when the
  /// loop is not running one.
  int? _runningFloor() {
    final running = _dungeonService.runningEntity(_dungeonRun);
    if (running == null || !identical(_encounterState.entity, running)) {
      return null;
    }
    return _dungeonRun.runningSlot;
  }

  /// Hands the running floor off to whatever comes next, keeping the loop
  /// running. Returns true when it did — the caller then skips its own
  /// conditions check, which would otherwise see the spent member and stop.
  ///
  /// Next is the floor's next member, or — once the floor is spent — the
  /// floor the dungeon's loop mode picks: clearing books the lap, the run's
  /// unlock and any chest, then Loop floor refills the same floor and Loop
  /// dungeon runs on into the next one (back round to the first off the
  /// last). Only starting another action gets you out of it.
  ///
  /// That decision lives here rather than on the shell because this is the
  /// path that also runs with the app closed, where no widget is listening
  /// and no route is mounted.
  bool _advanceDungeonQueue({bool offline = false}) {
    final slot = _dungeonService.runningSlot(_dungeonRun);
    final current = slot?.current;
    if (current == null) return false;

    // only the member the loop is actually firing on can advance the queue
    if (!identical(_encounterState.entity, current)) return false;
    if (current.count > 0) return false;

    final index = _dungeonRun.runningSlot;

    final next = _dungeonService.advanceRunning(_dungeonRun);
    if (next != null) {
      onDungeonFloorChanged?.call();
      return _handOffTo(next);
    }

    final summary = _bookClear(index, current);

    // played live, the loop stands still on the floor's summary for a
    // moment before running on. the spent floor stays as it is until then:
    // where the loop goes next is the loop mode's call, and it can still be
    // changed from the summary
    if (!offline &&
        floorIntermission > Duration.zero &&
        _actionTimingController.isTicking) {
      _intermission = summary;
      _summaryShowing = summaryDelay <= Duration.zero;
      if (!_summaryShowing) {
        _summaryTimer = Timer(summaryDelay, () {
          _summaryTimer = null;
          if (_intermission == null) return;
          _summaryShowing = true;
          notifyListeners();
        });
      }
      _actionTimingController.hold(summaryDelay + floorIntermission);
      onDungeonFloorChanged?.call();
      return true;
    }

    return _runOnAfterClear(index, watched: !offline);
  }

  /// Books the clear of floor [index], whose last member was [last]: the
  /// lap count, the unlock, any chest, and — for a lap watched from its
  /// start — its time and damage against the floor's bests. Returns the
  /// summary the pause before the next floor shows.
  FloorClearSummary _bookClear(int index, EncounterEntity last) {
    final id = _dungeonRun.dungeonId;
    final watched = _dungeonRun.lapWatched;
    final bestTimeBefore = _dungeonProgress.bestTime(id, index);
    final leastDamageBefore = _dungeonProgress.leastDamageTaken(id, index);

    _dungeonSystem.recordFloorCleared(_dungeonProgress, _dungeonRun, index);
    if (watched) {
      _dungeonProgress.recordLap(
        id,
        index,
        _dungeonRun.lapTime,
        _dungeonRun.lapDamageTaken,
      );
    }

    final entries = id.isReal ? id.definition.entries : const <DungeonEntry>[];
    final floorEntry = index < entries.length ? entries[index] : null;
    return FloorClearSummary(
      dungeonId: id,
      floorIndex: index,
      floorName: floorEntry?.name ?? '',
      lastMemberId: last.id,
      lastMemberName: last.name,
      defeated:
          floorEntry?.entities.fold<int>(0, (sum, ref) => sum + ref.count) ?? 0,
      time: watched ? _dungeonRun.lapTime : null,
      damageTaken: watched ? _dungeonRun.lapDamageTaken : null,
      bestTimeBefore: bestTimeBefore,
      leastDamageBefore: leastDamageBefore,
      clears: _dungeonProgress.runsFor(id, index),
      sessionClears: _dungeonRun.sessionRuns[index] ?? 0,
      boss: last is CombatEntity && last.definition.isDungeonBoss,
      loot: List.of(_dungeonRun.lapLoot),
      bossLoot: List.of(_dungeonRun.lapBossLoot),
      equipment: List.of(_dungeonRun.lapEquipment),
      bossEquipment: List.of(_dungeonRun.lapBossEquipment),
      endsAt: DateTime.now().add(summaryDelay + floorIntermission),
    );
  }

  /// Carries the loop on from cleared floor [index] into whatever the loop
  /// mode picks: Loop floor refills the same floor, Loop dungeon runs on
  /// into the next one (back round to the first off the last).
  bool _runOnAfterClear(int index, {required bool watched}) {
    final nextIndex = _openNextFloor(index);
    _dungeonRun.beginLap(watched: watched);

    // a lap of the same floor is the same haul carrying on, so the
    // encounter panel's drop log stands across it
    final member = _dungeonService.runningEntity(_dungeonRun);
    onDungeonFloorChanged?.call();
    if (member != null && nextIndex >= 0) return _handOffTo(member);

    // a floor that refilled to nothing would clear again the instant it
    // started and loop at no cost, so the loop stops instead
    _actionTimingController.stop();
    return false;
  }

  /// Moves the run off cleared floor [index] onto the floor the loop mode
  /// picks, refilled. Returns its index, or -1 when it holds nothing.
  int _openNextFloor(int index) {
    final nextIndex = _dungeonSystem.nextFloorAfterClear(
      _dungeonProgress,
      _dungeonRun,
      index,
    );
    if (nextIndex != index) _moveRunningFloor(index, nextIndex);
    return _dungeonSystem.openSlot(_dungeonRun, nextIndex) == null
        ? -1
        : nextIndex;
  }

  /// Ends the pause on a cleared floor now and runs on into the next — the
  /// summary's Go now, and what the pause running out does on its own.
  /// After a Cancel the loop is stopped, so this starts it again on the
  /// floor the loop mode picks. Returns whether the loop is running.
  bool finishIntermission() {
    final summary = _intermission;
    if (summary == null) return _actionTimingController.isRunning;
    final stopped = _intermissionStopped;
    _clearIntermission();
    _actionTimingController.releaseHold();
    if (_dungeonRun.runningSlot == summary.floorIndex) {
      if (stopped && !_actionTimingController.isRunning) {
        _settleStoppedClear(summary.floorIndex, watched: true);
        final member = _dungeonService.runningEntity(_dungeonRun);
        if (member != null) startEncounterActionFor(member);
      } else {
        _runOnAfterClear(summary.floorIndex, watched: true);
      }
    }
    notifyListeners();
    return _actionTimingController.isRunning;
  }

  /// The summary's Cancel: stops the loop on the cleared floor, but keeps
  /// the summary up — without its countdown — so the player can read it.
  /// Go now (or playing the floor) then moves on to the floor the loop mode
  /// picks; walking off to anything else ends the pause there.
  void cancelIntermission() {
    if (_intermission == null || _intermissionStopped) return;
    _intermissionStopped = true;
    _summaryTimer?.cancel();
    _summaryTimer = null;
    _summaryShowing = true;
    _actionTimingController.stop();
    _actionTimingController.releaseHold();
    notifyListeners();
  }

  /// Moves a stopped run off cleared floor [index] onto the floor the loop
  /// mode picks, refilled, without starting it.
  void _settleStoppedClear(int index, {required bool watched}) {
    _openNextFloor(index);
    _dungeonRun.beginLap(watched: watched);
    final member = _dungeonService.runningEntity(_dungeonRun);
    if (member != null) {
      _encounterService.setEncounterEntity(_encounterState, member);
      if (!_viewingZoneEntity) _playerState.currentEntityViewId = member.id;
    }
    onDungeonFloorChanged?.call();
  }

  /// Hands the loop from floor [from] on to floor [to] — a dungeon loop
  /// moving down. The floor left behind goes back to the top, and a player
  /// watching it on the encounter screen is carried along to the new one,
  /// so the screen never shows the floor just left as one waiting to start.
  void _moveRunningFloor(int from, int to) {
    _dungeonSystem.resetSlot(_dungeonRun, from);
    _dungeonRun.runningSlot = to;
    _dungeonRun.sessionRuns.remove(to);
    final view = _viewedFloor;
    final slot = _dungeonService.slotAt(_dungeonRun, to);
    if (view != null &&
        view.id == _dungeonRun.dungeonId &&
        view.index == from &&
        slot != null) {
      _viewedFloor = (id: view.id, index: to, preview: slot);
    }
  }

  /// Points the running loop at [entity] and reports whether it can keep
  /// firing. A member the player cannot work stops the loop here rather
  /// than leaving it to the caller, whose own conditions check is the one
  /// for the action that just finished — not necessarily this member's.
  bool _handOffTo(EncounterEntity entity) {
    _startDungeonMember(entity);
    if (!_conditionsMetFor(entity)) {
      _actionTimingController.stop();
      return false;
    }
    // the batch that just fired stopped at this hand-off rather than
    // running the whole stretch it was given, so an offline settle has to
    // charge its segment the share it actually did
    _offlineProgressService.recordEarlyStop(_offlineProgressData);
    return true;
  }

  /// Whether [entity]'s own action could fire right now. Dispatches on the
  /// entity's type, because the members of one dungeon card need not share
  /// one. Reads the encounter state, so the entity has to be set on it
  /// first.
  bool _conditionsMetFor(EncounterEntity entity) {
    switch (entity.entityType) {
      case SkillId.FISHING:
        return _fishingConditionsMet();
      case SkillId.HERBALISM:
        return _herbalismConditionsMet();
      default:
        return _encounterConditionsMet();
    }
  }

  /// Swaps the live encounter onto [entity] without restarting the loop.
  ///
  /// The bound icon and action skill are captured by value when the action
  /// is bound, so they have to be re-bound to follow the new member — but
  /// in place: stop() would wipe the boost and momentum the player has
  /// built up mid-card, and start() is a no-op while already running.
  void _startDungeonMember(EncounterEntity entity) {
    _encounterService.setEncounterEntity(_encounterState, entity);
    // the view follows the floor only while its screen is the one up: a
    // hand-off while the player is at a firepit must not pull the firepit's
    // screen over to the new member
    if (!_viewingZoneEntity) _playerState.currentEntityViewId = entity.id;
    // the next member may not offer the stance the last one did
    _playerDataService.coerceStanceFor(entity, _playerState);

    _actionTimingController.bindOnFireFunction(
      _actionFor(entity),
      activityIconId: entity.id,
      activityCount: () => _encounterState.entity?.count ?? 0,
      actionSkill: entity.entityType,
      // the card, not the entity: a dungeon member is rebuilt from the run's
      // queue, which a zone lookup would never find
      boundAction: BoundAction.dungeonSlot(
        dungeonSlot: _dungeonRun.runningSlot,
      ),
    );

    // a fresh enemy starts a fresh swing timer
    _lastEntityAttackAt = null;
  }

  /// Walks away from the running floor: it goes back to the top, and the
  /// encounter screen stops resolving through the dungeon.
  ///
  /// Public because it is not only the encounter paths that leave a floor
  /// behind — exploring, crafting, enchanting and travelling all take the
  /// action loop too, and reach this through the bound-action hook wired in
  /// GameSessionFactory.
  void releaseDungeonFloor() {
    final index = _dungeonRun.runningSlot;
    if (index < 0) return;
    if (_intermission != null) {
      _clearIntermission();
      _actionTimingController.releaseHold();
    }
    _dungeonSystem.resetSlot(_dungeonRun, index);
    _dungeonService.clearRunningSlot(_dungeonRun);
    onDungeonFloorChanged?.call();
  }

  /// Stops the running floor of [id], if one is, and walks away from it —
  /// what Reset does before it sends the dungeon back to its first floor.
  /// A floor in another dungeon is left running.
  void stopDungeonFloor(DungeonId id) {
    if (!_dungeonRun.active ||
        _dungeonRun.dungeonId != id ||
        _dungeonRun.runningSlot < 0) {
      return;
    }
    _actionTimingController.stop();
    releaseDungeonFloor();
    notifyListeners();
  }

  /// The dungeon whose floor the loop is in, or NULL when no floor runs —
  /// what lights a dungeon entrance's tile in its zone.
  DungeonId get runningDungeonId =>
      _dungeonRun.active && _dungeonRun.runningSlot >= 0
      ? _dungeonRun.dungeonId
      : DungeonId.NULL;

  /// The dungeon floor the encounter screen is showing: the one entered but
  /// not yet started, else the running floor while its screen is in view.
  /// Null for an ordinary world encounter. Resolves the same way
  /// [_resolveViewedEntity] does, so the floor and the entity on screen
  /// always agree.
  ({DungeonId id, int index, EntityQueue floor})? floorInView() {
    final view = _viewedFloor;
    final idle = _idleFloor;
    if (view != null && idle != null) {
      return (id: view.id, index: view.index, floor: idle);
    }
    if (_viewingZoneEntity) return null;
    final running = _dungeonService.runningSlot(_dungeonRun);
    if (running == null) return null;
    return (
      id: _dungeonRun.dungeonId,
      index: _dungeonRun.runningSlot,
      floor: running,
    );
  }

  /// The members still queued behind the one on screen, in queue order.
  /// Empty for an ordinary world encounter.
  List<EncounterEntity> queueRemaining() =>
      _idleFloor?.remaining ??
      (_viewingZoneEntity
          ? null
          : _dungeonService.runningSlot(_dungeonRun)?.remaining) ??
      const [];

  // todo move this logic to the enoucnter system
  // fires a single time when action button is pressed
  // binds the entity's encounter action to the periodic loop
  void startEncounterAction() {
    // inside a dungeon floor the button re-starts THAT floor's member. the
    // zone lookup below can't see it — and with the same EntityId sitting
    // in the zone it would happily start the wrong fight. a zone place on
    // screen starts its own action, which leaves the floor
    final inCard = _runningMemberInView;
    if (inCard != null) {
      startEncounterActionFor(inCard);
      return;
    }

    // get the player view entity
    final entity = _explorationService.getSelectedEntity(
      _playerState,
      _worldState,
    );
    if (entity is! EncounterEntity) {
      return;
    }
    startEncounterActionFor(entity);
  }

  // the tick an entity's encounter runs on. fishing spots don't deplete or
  // fight back, and herbs are picked in one action with a level gate, so
  // each runs its own action with its own start conditions
  FutureOr<void> Function(int, {bool offline, DateTime? at, Duration? span})
  _actionFor(EncounterEntity entity) {
    switch (entity.entityType) {
      case SkillId.FISHING:
        return doFishingEncounterAction;
      case SkillId.HERBALISM:
        return doHerbalismEncounterAction;
      default:
        return doEncounterAction;
    }
  }

  // starts the encounter action on [entity] directly (used by the action
  // button via startEncounterAction and by the action queue). returns
  // true when the action is running when this returns
  bool startEncounterActionFor(EncounterEntity entity) {
    // starting anything that isn't the running floor's own member leaves
    // that floor behind, and resets it. every way of starting an encounter —
    // the action button, the action queue, a floor tap — comes through here
    if (!identical(entity, _dungeonService.runningEntity(_dungeonRun))) {
      releaseDungeonFloor();
    }

    final action = _actionFor(entity);

    final isNew = _encounterService.isNewEntity(_encounterState, entity);

    // same entity with its action already running: let it continue.
    // (a stopped action on the same entity falls through and restarts)
    if (!isNew && _actionTimingController.isRunningAction(action)) {
      return true;
    }

    // stop action timing
    _actionTimingController.stop();

    // a new entity starts a new encounter session: drops shown in the
    // encounter screen belong to the previous session and are cleared
    if (isNew) {
      _inventoryService.clearItems(_encounterState.itemDrops);
    }

    // set as active entity in encounter state.
    _encounterService.setEncounterEntity(_encounterState, entity);

    // entities that don't offer the current stance start fast
    _playerDataService.coerceStanceFor(entity, _playerState);

    // check action conditions are met
    if (!_conditionsMetFor(entity)) {
      return false;
    }

    // bind the encounter action to the action timing controller.
    // same icon + count the entity's card shows on the explore screen.
    _actionTimingController.bindOnFireFunction(
      action,
      activityIconId: entity.id,
      activityCount: () => _encounterState.entity?.count ?? 0,
      // the weapon in combat, the skill's tool when gathering, sets how
      // long each action takes
      actionSkill: entity.entityType,
      // the slot release above has already zeroed runningSlot for anything
      // that is not the running card's own member, so this still standing
      // means the fight belongs to the dungeon rather than the zone
      boundAction: _dungeonRun.runningSlot >= 0
          ? BoundAction.dungeonSlot(dungeonSlot: _dungeonRun.runningSlot)
          : BoundAction.encounter(
              zoneId: _playerState.currentZoneId,
              entityId: entity.id,
            ),
    );

    // fresh combat starts a fresh enemy swing timer
    _lastEntityAttackAt = null;

    // start action timing
    _actionTimingController.start();
    return true;
  }

  // called every frame of the action timing loop (wired in
  // GameSessionFactory). drives combat entity attacks on their own
  // attack interval while the player's combat action is running
  void onActionTimingFrame() {
    _tickLapClock();
    if (!_actionTimingController.isRunningAction(doEncounterAction) ||
        _actionTimingController.isHeld) {
      _lastEntityAttackAt = null;
      return;
    }
    final entity = _encounterState.entity;
    if (entity is! CombatEntity || _encounterState.respawning) {
      return;
    }
    // none standing: the fight waits on the pool regrowing, and nothing
    // swings. the next one to grow back starts a fresh swing timer
    if (entity.count <= 0) {
      _lastEntityAttackAt = null;
      return;
    }

    final now = DateTime.now();
    // first frame of combat starts the swing timer
    _lastEntityAttackAt ??= now;

    final interval = Duration(
      milliseconds: (entity.attackInterval * 1000).round(),
    );
    if (now.difference(_lastEntityAttackAt!) < interval) {
      return;
    }
    _lastEntityAttackAt = now;

    latestEntityDamage = _encounterSystem.executeEntityAttack(
      playerState: _playerState,
      encounter: _encounterState,
    );
    entityAttackSequence++;
    if (identical(entity, _dungeonService.runningEntity(_dungeonRun))) {
      _dungeonRun.lapDamageTaken += latestEntityDamage;
    }

    // a swing that takes the player to zero kills, before any food can be
    // reached for. checking this ahead of the eat is what makes a big max
    // hit dangerous: food tops the player up between hits, it does not pull
    // them back from a hit they could not survive.
    //
    // when the player dies the encounter ends and their hp is reset to 1.
    if (_playerState.hitpoints <= 0) {
      // reported the same way an offline death is - a no-op for the offline
      // report while live, but the activity log hears of it. before the
      // stop, so the death is charged to the action that was running
      _offlineProgressService.recordDeath(
        _offlineProgressData,
        killedBy: entity.id,
        floor: _runningFloor(),
      );
      _actionTimingController.stop();
      _playerDataService.heal(1, _playerState);
      deathSequence++;
      notifyListeners();
      return;
    }

    // heal between hits when hp runs low and food is equipped; this is why
    // queued/automated combat can sustain itself
    _encounterSystem.autoEat(
      playerState: _playerState,
      playerInventory: _inventoryState,
    );

    notifyListeners();
  }

  /// Moves the running floor's lap clock on by the time since the last
  /// frame, while the loop is running it and not paused. Frames further
  /// apart than a second are a gap — the app away — not fighting time.
  void _tickLapClock() {
    final running =
        _dungeonRun.runningSlot >= 0 &&
        _actionTimingController.runningAction?.kind ==
            BoundActionKind.DUNGEON_SLOT &&
        !_actionTimingController.isHeld;
    if (!running) {
      _lastLapFrameAt = null;
      return;
    }
    final now = DateTime.now();
    final last = _lastLapFrameAt;
    _lastLapFrameAt = now;
    if (last == null) return;
    final dt = now.difference(last);
    if (dt <= const Duration(seconds: 1)) _dungeonRun.lapTime += dt;
  }

  // how far the combat entity is through its attack windup, 0..1. sampled
  // by the ui every frame rather than pushed on notify, since the swing
  // timer runs on wall clock between the attacks that do notify
  double entityAttackProgress() {
    if (!isViewingActiveEncounter()) return 0.0;
    if (!_actionTimingController.isRunningAction(doEncounterAction)) return 0.0;

    final entity = _encounterState.entity;
    final lastAttack = _lastEntityAttackAt;
    if (entity is! CombatEntity ||
        entity.count <= 0 ||
        lastAttack == null ||
        entity.attackInterval <= 0 ||
        _encounterState.respawning) {
      return 0.0;
    }

    final elapsed = DateTime.now().difference(lastAttack).inMicroseconds / 1e6;
    return (elapsed / entity.attackInterval).clamp(0.0, 1.0);
  }

  /// True while the loop is running any of the encounter actions. Fishing
  /// and herbalism bind their own, so a check against [doEncounterAction]
  /// alone reads "not running" on exactly those two screens.
  /// Whether the player is in a fight right now: the loop is swinging at a
  /// creature, anywhere. What puts the hp bar on the status row, which is
  /// on every screen — so it reads the running encounter, not the viewed one.
  bool isInCombat() =>
      _encounterState.entity is CombatEntity &&
      _actionTimingController.isRunningAction(doEncounterAction);

  /// The running encounter's farm pool is out and waiting on its nodes to
  /// regrow: the action interval stands still until one is back. Brings the
  /// pool up to now, so the frame one regrows on is the frame it moves on.
  bool isWaitingOnRegen() {
    if (!_isRunningAnyEncounterAction()) return false;
    final e = _encounterState.entity;
    if (e == null) return false;
    final status = _encounterSystem.regenStatus(_playerState, _worldState, e);
    return status != null && status.count <= 0;
  }

  bool _isRunningAnyEncounterAction() {
    return _actionTimingController.isRunningAction(doEncounterAction) ||
        _actionTimingController.isRunningAction(doFishingEncounterAction) ||
        _actionTimingController.isRunningAction(doHerbalismEncounterAction);
  }

  /// True when the encounter actions are firing on the entity currently on
  /// screen — the one predicate behind every piece of per-action feedback
  /// this screen draws. Viewing a different entity while an action runs
  /// elsewhere is not acting here.
  bool _isActingOnViewedEntity() {
    return isViewingActiveEncounter() && _isRunningAnyEncounterAction();
  }

  /// Whether the entity on screen is the one being worked right now — what
  /// its action button reads to show the action as running.
  bool isActingOnViewedEntity() => _isActingOnViewedEntity();

  /// How far the player is through the action being performed on the entity
  /// in view, 0..1. Zero unless the action is firing on *this* entity, so a
  /// run against one target never draws progress on another's screen.
  double playerActionProgress() {
    if (!_isActingOnViewedEntity()) return 0.0;
    return _actionTimingController.actionProgress;
  }

  /// The interval the timer on this screen is filling over: the running
  /// action's live interval while this is the entity being worked, and what
  /// starting on it would cost otherwise.
  Duration playerActionInterval() {
    if (_isActingOnViewedEntity()) {
      return _actionTimingController.getCurrentActionDuration();
    }
    return _actionTimingController.idleActionDurationFor(
      _resolveViewedEntity()?.entityType,
    );
  }

  // function bound to eat button
  void eatSingleEquipedFood() {
    final ate = _encounterSystem.eatEquipedFood(
      playerState: _playerState,
      playerInventory: _inventoryState,
    );
    if (ate) {
      notifyListeners();
    }
  }

  /// Resolves the entity the player is viewing, as the object the zone
  /// actually holds.
  ///
  /// An EntityId is a *kind*, not an instance: the same Oak Tree id sits in
  /// several zones, each with its own count and hitpoints. So the zone's own
  /// instance is the answer, and the live encounter entity is only fallen
  /// back to when the zone no longer has one — a depleted node is removed
  /// from the zone, and its screen still has to show the encounter that just
  /// finished rather than going blank.
  EncounterEntity? _resolveViewedEntity() {
    // a floor open but not started shows its lead member, whatever else
    // the loop is doing
    final idle = _idleFloor;
    if (idle != null) return idle.displayed;

    // a dungeon card owns the entity being worked. the same EntityId can
    // sit in several cards of the same dungeon, so it resolves through the
    // running card rather than through currentEntityViewId — while its
    // screen is the one up
    final inCard = _runningMemberInView;
    if (inCard != null) return inCard;

    // keyed on zone as well as id, so a tree in one zone never resolves to
    // the identical-looking tree being worked in another
    final selected = _explorationService.getSelectedEntity(
      _playerState,
      _worldState,
    );
    if (selected is EncounterEntity) return selected;

    final active = _encounterState.entity;
    if (active != null && active.id == _playerState.currentEntityViewId) {
      return active;
    }
    return null;
  }

  // populates encounter hp bar percentage - needs to move to entity view controller
  double getHealthPercent() {
    final e = _resolveViewedEntity();
    if (e == null || e.maxHitPoints <= 0) return 0.0;
    return (e.hitpoints / e.maxHitPoints).clamp(0.0, 1.0);
  }

  // todo make this not return the mutable entity state. instead return
  // a snapshot or copy of the entity
  EncounterEntity getActiveEntity() {
    final viewed = _resolveViewedEntity();
    if (viewed != null) return viewed;

    // nothing selected: a zeroed stand-in, so the screen renders an empty
    // bar instead of the caller having to handle a null
    final none = EntityId.NULL_ENCOUNTER.build() as EncounterEntity;
    none.count = 0;
    return none;
  }

  // true only when the entity being viewed is the one respawning; the
  // respawn flag itself is global to the running encounter
  bool respawning() {
    return _encounterState.respawning && isViewingActiveEncounter();
  }

  // true when the screen is showing the entity the encounter actions are
  // firing on, so per-action feedback belongs on this screen
  bool isViewingActiveEncounter() {
    final active = _encounterState.entity;
    if (active == null) return false;

    // a floor that hasn't been started is never the one being worked, even
    // when its lead member is the same kind as the running fight
    if (_idleFloor != null) return false;

    // a zone place on screen is never the running floor's member
    if (_viewingZoneEntity &&
        _dungeonService.runningEntity(_dungeonRun) != null) {
      return false;
    }
    final inCard = _runningMemberInView;
    if (inCard != null) return identical(active, inCard);

    // identity, not id: two zones can each hold an Oak Tree, and working
    // one must not light up the other's progress bar and damage numbers
    return _encounterState.isActive &&
        identical(active, _resolveViewedEntity());
  }

  bool isCombatEntity() {
    return (_resolveViewedEntity() is CombatEntity);
  }

  // drops collected during the current encounter session. entities that
  // are not the session's entity show an empty list
  //
  //
  // the stackable half only; a charm off a boss is paid into this inventory
  // as an instance with its own quality, and [equipmentDrops] hands those
  // over as they are so the panel can frame each one in the rarity it rolled
  List<ObjectStack> itemDrops() {
    if (!isViewingActiveEncounter()) {
      return [];
    }
    return _inventoryService.getObjectStackList(_encounterState.itemDrops);
  }

  /// Takes [count] of [id] off this session's loot: a chest opened from the
  /// bag is spent, so the loot window stops offering it. Never below zero —
  /// chests from before the session are opened from the same stack.
  void consumeSessionDrop(ItemId id, int count) {
    final held = _encounterState.itemDrops.itemMap[id] ?? 0;
    if (held <= 0) return;
    _inventoryService.removeItems(
      _encounterState.itemDrops,
      id,
      count > held ? held : count,
    );
    notifyListeners();
  }

  // the equipment this session has dropped, one instance per quality
  // rolled, under the same session guard as [itemDrops]
  List<EquipmentItem> equipmentDrops() {
    if (!isViewingActiveEncounter()) {
      return const [];
    }
    return List.unmodifiable(_encounterState.itemDrops.equipment);
  }

  // called when the player navigates to view an entity. if no encounter
  // action is running the previous session is over, so its drops are
  // cleared; a still-running session keeps its drops
  void onEntityViewChanged() {
    // a zone place is on screen now. looking costs nothing — a running
    // floor keeps looping, and only starting another action leaves it —
    // so this only stops the screen resolving to the floor's member.
    // dungeon floors don't route through here
    _viewingZoneEntity = true;

    if (!_isRunningAnyEncounterAction()) {
      _inventoryService.clearItems(_encounterState.itemDrops);
      notifyListeners();
    }
  }

  // the level of its own skill the viewed entity needs; 0 when ungated
  int viewedRequiredLevel() {
    final e = _resolveViewedEntity();
    return e == null ? 0 : _encounterSystem.requiredLevelFor(e.id);
  }

  // true when the viewed entity can't be worked yet — an herb above the
  // player's level, a spot they can't fish yet, a tree with no axe in hand
  bool viewedLocked() {
    final e = _resolveViewedEntity();
    if (e == null) return false;
    return !_encounterSystem.canWork(_playerState, e.id);
  }

  // the gathering skill whose tool the viewed entity needs and the player
  // hasn't equipped; null when nothing is missing
  SkillId? viewedMissingTool() {
    final e = _resolveViewedEntity();
    if (e == null) return null;
    if (_encounterSystem.hasRequiredTool(_playerState, e.id)) return null;
    return _encounterSystem.requiredToolSkill(e.id);
  }

  ItemId getEquipedFoodItemId() {
    _encounterSystem.ensureFoodEquipped(_playerState, _inventoryState);
    return _playerState.equipmentData.equipedFood;
  }

  int getEquipedFoodItemCount() {
    _encounterSystem.ensureFoodEquipped(_playerState, _inventoryState);
    final id = _playerState.equipmentData.equipedFood;
    return _inventoryService.getItemCount(_inventoryState, id);
  }

  Map<SkillId, int> getPlayerStats() {
    return _playerDataService.getStatTotals(_playerState);
  }

  int getPlayerHp() {
    return _playerState.hitpoints;
  }
}
