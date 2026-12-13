import 'package:flutter/foundation.dart';

import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import '../controllers/action_timing_controller.dart';
import '../data/action_result.dart';
import '../data/activity_history_data.dart';
import '../data/bound_action.dart';
import '../data/dungeon_run.dart';
import '../data/offline_progress_data.dart';
import '../data/player_data.dart';
import '../data/skill_data.dart';
import '../services/activity_history_service.dart';
import '../services/offline_progress_service.dart';

/// Keeps the save's activity log: one entry per run of an action, fed by
/// the same results the offline progress report is built from.
///
/// Results reach it through [OfflineProgressService], which every action
/// already reports into live and offline alike; time comes from the stats
/// clock while the app is open and from the offline settle for time away;
/// potions from [PotionSystem.onDrink]. Each is charged to the action bound
/// to the loop at that moment, and a different action starts a new entry.
class ActivityHistorySystem implements ActionResultObserver {
  final ActivityHistoryService _service;
  final ActivityHistoryData _data;
  final PlayerData _player;
  final ActionTimingData _timing;
  final DungeonRun _dungeonRun;
  final OfflineProgressData _offline;
  final DateTime Function() _clock;

  /// Fired after anything is added, for the controller to redraw.
  VoidCallback? onChanged;

  ActivityHistorySystem({
    required ActivityHistoryService service,
    required ActivityHistoryData data,
    required PlayerData player,
    required ActionTimingData timing,
    required DungeonRun dungeonRun,
    required OfflineProgressData offlineProgressData,
    DateTime Function()? clock,
  }) : _service = service,
       _data = data,
       _player = player,
       _timing = timing,
       _dungeonRun = dungeonRun,
       _offline = offlineProgressData,
       _clock = clock ?? DateTime.now;

  ActivityHistoryData get data => _data;

  /// The action the loop is running, as a log key; null with nothing bound.
  ActivityKey? currentKey() {
    final bound = _timing.boundAction;
    if (bound == null) return null;
    final zone = bound.zoneId != ZoneId.NULL
        ? bound.zoneId
        : _player.currentZoneId;
    final skill = _timing.actionSkill ?? SkillId.NULL;
    switch (bound.kind) {
      case BoundActionKind.DUNGEON_SLOT:
        // one activity across every floor and member of the dungeon
        return ActivityKey(
          kind: bound.kind,
          zoneId: zone,
          dungeonId: _dungeonRun.dungeonId,
          skill: skill,
        );
      case BoundActionKind.ENCHANT:
        return ActivityKey(
          kind: bound.kind,
          zoneId: zone,
          recipeId: bound.recipeId,
          skill: skill,
        );
      default:
        return ActivityKey(
          kind: bound.kind,
          zoneId: zone,
          entityId: bound.entityId,
          recipeId: bound.recipeId,
          skill: skill,
        );
    }
  }

  bool get _settling => _offline.processing;

  // a settle replays the gap at the instants it is paying for, which it
  // keeps on lastActionTime; live, it is now
  DateTime get _now => _settling ? _player.lastActionTime : _clock();

  /// [micros] of the loop running. [key] is the action it was running,
  /// read before the stretch could change it; defaults to the one bound now.
  /// [at] is when the stretch ended.
  void recordActiveTime(int micros, {ActivityKey? key, DateTime? at}) {
    final k = key ?? currentKey();
    if (k == null || micros <= 0) return;
    _service.addTime(_data, k, micros, at ?? _now, offline: _settling);
    onChanged?.call();
  }

  @override
  void onEncounterResult(EncounterActionResult result) {
    final key = currentKey();
    if (key == null) return;
    _service.addEncounterResult(_data, key, result, _now, offline: _settling);
    onChanged?.call();
  }

  @override
  void onExploreResult(ExploreResult result) {
    final key = currentKey();
    if (key == null) return;
    _service.addExploreResult(_data, key, result, _now, offline: _settling);
    onChanged?.call();
  }

  @override
  void onDeath(EntityId? killedBy) {
    final key = currentKey();
    if (key == null) return;
    _service.addDeath(_data, key, killedBy, _now, offline: _settling);
    onChanged?.call();
  }

  /// [count] of [food] were eaten. Like a potion, only counted against an
  /// action that is running.
  void onFoodEaten(ItemId food, int count) {
    if (!_timing.running) return;
    final key = currentKey();
    if (key == null) return;
    _service.addFood(_data, key, food, count, _now, offline: _settling);
    onChanged?.call();
  }

  /// A potion was drunk. Only counted against an action that is running:
  /// one drunk on the map belongs to no activity.
  void onPotionDrunk(ItemId potion) {
    if (!_timing.running) return;
    final key = currentKey();
    if (key == null) return;
    _service.addPotion(_data, key, potion, _now, offline: _settling);
    onChanged?.call();
  }
}
