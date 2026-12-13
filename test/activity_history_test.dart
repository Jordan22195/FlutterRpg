import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/data/activity_history_data.dart';
import 'package:rpg/data/bound_action.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/time_stats_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/activity_history_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/services/activity_history_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/offline_progress_service.dart';
import 'package:rpg/services/time_stats_service.dart';
import 'package:rpg/systems/activity_history_system.dart';
import 'package:rpg/systems/time_stats_system.dart';

import 'support/gathering_tools.dart';
import 'support/memory_save_store.dart';

// The save's activity log: one entry per run of an action, fed live and by
// the offline settle, saved with the game.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final factory = GameSessionFactory();
  final service = ActivityHistoryService();
  final t0 = DateTime(2026, 12, 1, 12);

  const tree = ActivityKey(
    kind: BoundActionKind.ENCOUNTER,
    zoneId: ZoneId.TUTORIAL_FARM,
    entityId: EntityId.TREE,
    skill: SkillId.WOODCUTTING,
  );
  const explore = ActivityKey(
    kind: BoundActionKind.EXPLORE,
    zoneId: ZoneId.TUTORIAL_FARM,
    skill: SkillId.EXPLORATION,
  );

  EncounterActionResult chop({int kills = 1}) => EncounterActionResult()
    ..actionsPerformed = kills
    ..xp = {SkillId.WOODCUTTING: 10.0 * kills}
    ..items = [ObjectStack(id: ItemId.LOGS, count: kills)]
    ..entitiesDefeated = [ObjectStack(id: EntityId.TREE, count: kills)];

  group('entries', () {
    test('the same action carries on in one entry', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, chop(), t0);
      service.addTime(data, tree, 5000000, t0.add(const Duration(seconds: 5)));
      service.addEncounterResult(
        data,
        tree,
        chop(kills: 2),
        t0.add(const Duration(seconds: 10)),
      );

      expect(data.entries, hasLength(1));
      final entry = data.entries.single;
      expect(entry.actionCount, 3);
      expect(entry.entitiesDefeated[EntityId.TREE], 3);
      expect(entry.items[ItemId.LOGS], 3);
      expect(entry.xp[SkillId.WOODCUTTING], 30);
      expect(entry.activeTime, const Duration(seconds: 5));
      expect(entry.endedAt, t0.add(const Duration(seconds: 10)));
    });

    test('a different action starts a new entry', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, chop(), t0);
      service.addTime(
        data,
        explore,
        1000000,
        t0.add(const Duration(seconds: 1)),
      );
      service.addEncounterResult(
        data,
        tree,
        chop(),
        t0.add(const Duration(seconds: 2)),
      );

      expect(data.entries.map((e) => e.key.kind), [
        BoundActionKind.ENCOUNTER,
        BoundActionKind.EXPLORE,
        BoundActionKind.ENCOUNTER,
      ]);
    });

    test('a live stretch long after the last starts a new run of it, '
        'an offline one does not', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, chop(), t0);
      final later = t0.add(
        ActivityHistoryService.idleSplit + const Duration(minutes: 1),
      );
      service.addEncounterResult(data, tree, chop(), later, offline: true);
      expect(data.entries, hasLength(1));

      service.addEncounterResult(
        data,
        tree,
        chop(),
        later.add(ActivityHistoryService.idleSplit * 2),
      );
      expect(data.entries, hasLength(2));
    });

    test('offline time is kept apart from the whole', () {
      final data = ActivityHistoryData();
      service.addTime(data, tree, 2000000, t0);
      service.addTime(data, tree, 3000000, t0, offline: true);
      final entry = data.entries.single;
      expect(entry.activeTime, const Duration(seconds: 5));
      expect(entry.offlineTime, const Duration(seconds: 3));
    });

    test('a result that did nothing starts no entry', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, EncounterActionResult(), t0);
      expect(data.entries, isEmpty);
    });

    test('the log keeps only the newest entries', () {
      final data = ActivityHistoryData();
      for (var i = 0; i < ActivityHistoryData.maxEntries + 5; i++) {
        // alternating keys, so every call is a new entry
        service.addTime(
          data,
          i.isEven ? tree : explore,
          1000000 + i,
          t0.add(Duration(seconds: i)),
        );
      }
      expect(data.entries, hasLength(ActivityHistoryData.maxEntries));
      expect(data.entries.last.activeMicros, 1000000 + 204);
      expect(data.entries.first.activeMicros, 1000000 + 5);
    });

    test('headline and summary read the entry back', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, chop(kills: 50), t0);
      service.addPotion(data, tree, ItemId.MINOR_SPEED_POTION, t0);
      service.addFood(data, tree, ItemId.COOKED_CHICKEN, 12, t0);
      final entry = data.entries.single;

      expect(
        service.headline(entry),
        'Chopped ${EntityId.TREE.definition.name} in '
        '${ZoneId.TUTORIAL_FARM.definition.name}',
      );
      expect(
        service.summary(entry),
        'defeated 50, gained 50 items, 500 xp, used 1 potion, ate 12 food',
      );
    });
  });

  group('serialization', () {
    test('an entry round-trips through json', () {
      final data = ActivityHistoryData();
      service.addEncounterResult(data, tree, chop(kills: 4), t0);
      service.addTime(data, tree, 7000000, t0, offline: true);
      service.addPotion(data, tree, ItemId.MINOR_SPEED_POTION, t0);
      service.addDeath(data, tree, EntityId.TREE, t0);
      service.addFood(data, tree, ItemId.COOKED_CHICKEN, 12, t0);
      service.addTime(data, explore, 1000000, t0);
      data.entries.last.entitiesFound[EntityId.TREE] = 2;

      final back = ActivityHistoryData.fromJson(
        jsonDecode(jsonEncode(data.toJson())),
      );

      expect(back.entries, hasLength(2));
      final a = back.entries.first;
      final b = data.entries.first;
      expect(a.key.sameActivity(b.key), isTrue);
      expect(a.key.skill, SkillId.WOODCUTTING);
      expect(a.startedAt, b.startedAt);
      expect(a.endedAt, b.endedAt);
      expect(a.activeMicros, 7000000);
      expect(a.offlineMicros, 7000000);
      expect(a.actionCount, 4);
      expect(a.xp, b.xp);
      expect(a.items, b.items);
      expect(a.entitiesDefeated, b.entitiesDefeated);
      expect(a.potionsUsed, {ItemId.MINOR_SPEED_POTION: 1});
      expect(a.foodEaten, {ItemId.COOKED_CHICKEN: 12});
      expect(a.deaths, 1);
      expect(a.killedBy, EntityId.TREE);
      expect(back.entries.last.entitiesFound, {EntityId.TREE: 2});
    });

    test('unreadable entries and ids are dropped, not fatal', () {
      final back = ActivityHistoryData.fromJson([
        {'kind': 'NOT_A_KIND', 'start': t0.toIso8601String()},
        {'kind': 'EXPLORE'}, // no start
        'garbage',
        {
          'kind': 'ENCOUNTER',
          'start': t0.toIso8601String(),
          'entity': 'GONE_ENTITY',
          'items': {'LOGS': 3, 'GONE_ITEM': 9},
        },
      ]);
      expect(back.entries, hasLength(1));
      expect(back.entries.single.key.entityId, EntityId.NULL);
      expect(back.entries.single.items, {ItemId.LOGS: 3});
      // written before food was logged: nothing eaten
      expect(back.entries.single.foodEaten, isEmpty);

      expect(ActivityHistoryData.fromJson(null).entries, isEmpty);
      expect(ActivityHistoryData.fromJson({'x': 1}).entries, isEmpty);
    });

    test('the log is saved with the game and comes back through create()', () {
      final catalogs = factory.catalog1();
      final save = factory.newGame(catalogs);
      service.addEncounterResult(save.activityHistory, tree, chop(), t0);

      final json = jsonDecode(jsonEncode(save.toJson()));
      final session = factory.create(
        save: SaveGameData.fromJson(json),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      final entries = session.activityHistoryController.entries;
      expect(entries, hasLength(1));
      expect(entries.single.entitiesDefeated, {EntityId.TREE: 1});
      session.dispose();
    });

    test('a save from before the log loads with an empty one', () {
      final catalogs = factory.catalog1();
      final json =
          jsonDecode(jsonEncode(factory.newGame(catalogs).toJson()))
              as Map<String, dynamic>;
      json.remove('activityHistory');

      final session = factory.create(
        save: SaveGameData.fromJson(json),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      expect(session.activityHistoryController.entries, isEmpty);
      session.dispose();
    });
  });

  group('recording from a session', () {
    GameSession newSession() {
      final catalogs = factory.catalog1();
      return factory.create(
        save: withGatheringTools(factory.newGame(catalogs)),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
    }

    const gap = Duration(minutes: 10);

    void settle(GameSession session) {
      final save = session.saveGameData;
      final now = DateTime.now();
      save.playerData.lastActionTime = now.subtract(gap);
      session.offlineProgressSystem.settle(
        save.playerData,
        save.actionTimingData,
        now: now,
      );
    }

    test('an offline settle writes an entry matching its report', () {
      final session = newSession();
      final save = session.saveGameData;
      final tree = EntityId.TREE.build() as EncounterEntity;
      save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities
          .add(tree);
      expect(session.encounterController.startEncounterActionFor(tree), isTrue);

      settle(session);

      final report = session.actionTimingController.pendingOfflineReport!;
      final entry = session.activityHistoryController.entries.single;
      expect(entry.key.kind, BoundActionKind.ENCOUNTER);
      expect(entry.key.entityId, EntityId.TREE);
      expect(entry.key.zoneId, save.playerData.currentZoneId);
      expect(entry.actionCount, report.actionCount);
      expect(entry.entitiesDefeated, report.entitiesDefeated);
      expect(entry.xp[SkillId.WOODCUTTING], report.xp[SkillId.WOODCUTTING]);
      expect(entry.items[ItemId.LOGS], report.items.itemMap[ItemId.LOGS]);
      // all of it offline, and exactly the share of the gap the settle
      // charged as active - the tree runs out before the gap does
      expect(entry.offlineMicros, entry.activeMicros);
      expect(entry.activeMicros, greaterThan(0));
      expect(entry.activeMicros, save.timeStats.offlineActiveMicros);
      expect(
        session.activityHistoryController.headline(entry),
        startsWith('Chopped'),
      );

      session.actionTimingController.stop();
      session.dispose();
    });

    test('changing action starts a new entry; live results land too', () {
      final session = newSession();
      session.worldController.startExplore();
      settle(session);

      // live: one explore straight through the controller
      session.worldController.doExplore(1);
      expect(session.activityHistoryController.entries, hasLength(1));

      final save = session.saveGameData;
      final tree = EntityId.TREE.build() as EncounterEntity;
      save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities
          .add(tree);
      session.encounterController.startEncounterActionFor(tree);
      settle(session);

      final entries = session.activityHistoryController.entries;
      expect(entries.map((e) => e.key.kind), [
        BoundActionKind.ENCOUNTER, // newest first
        BoundActionKind.EXPLORE,
      ]);
      final explored = entries.last;
      expect(explored.offlineMicros, lessThanOrEqualTo(explored.activeMicros));
      expect(explored.xp[SkillId.EXPLORATION], greaterThan(0));

      session.actionTimingController.stop();
      session.dispose();
    });

    test('a potion drunk while an action runs is counted against it', () {
      final session = newSession();
      final save = session.saveGameData;
      save.inventoryData.itemMap[ItemId.MINOR_SPEED_POTION] = 2;
      session.worldController.startExplore();

      session.potionSystem.drink(
        ItemId.MINOR_SPEED_POTION,
        save.inventoryData,
        save.playerData.buffData,
      );

      final entry = session.activityHistoryController.entries.single;
      expect(entry.potionsUsed, {ItemId.MINOR_SPEED_POTION: 1});
      session.actionTimingController.stop();

      // stopped: a potion on the map belongs to no activity
      session.potionSystem.drink(
        ItemId.MINOR_SPEED_POTION,
        save.inventoryData,
        save.playerData.buffData,
      );
      expect(entry.potionsUsed, {ItemId.MINOR_SPEED_POTION: 1});
      session.dispose();
    });

    // a scarecrow: lots of hitpoints behind a soft punch, so a fed player
    // eats through a fight rather than dying in it (see
    // offline_encounter_damage_test)
    CombatEntity scarecrow(GameSession session) {
      final save = session.saveGameData;
      final entity = EntityId.ROTWOOD_SCARECROW.build() as CombatEntity;
      entity.count = 1000;
      save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities
          .add(entity);
      return entity;
    }

    void equipFood(GameSession session, int count) {
      final save = session.saveGameData;
      session.inventoryService.setItemCount(
        save.inventoryData,
        ItemId.COOKED_CHICKEN,
        count,
      );
      save.playerData.equipmentData.equipedFood = ItemId.COOKED_CHICKEN;
    }

    test('food eaten live, by hand or by the auto-eater, is counted', () {
      final session = newSession();
      final save = session.saveGameData;
      equipFood(session, 10);
      expect(
        session.encounterController.startEncounterActionFor(scarecrow(session)),
        isTrue,
      );

      // the eat button
      save.playerData.hitpoints = 1;
      session.encounterController.eatSingleEquipedFood();
      // the auto-eater between swings
      save.playerData.hitpoints = 1;
      expect(
        session.encounterSystem.autoEat(
          playerState: save.playerData,
          playerInventory: save.inventoryData,
        ),
        isTrue,
      );

      final entry = session.activityHistoryController.entries.single;
      expect(entry.foodEaten, {ItemId.COOKED_CHICKEN: 2});
      expect(
        session.activityHistoryController.summary(entry),
        contains('ate 2 food'),
      );

      // stopped: food eaten on the map belongs to no activity
      session.actionTimingController.stop();
      save.playerData.hitpoints = 1;
      session.encounterController.eatSingleEquipedFood();
      expect(entry.foodEaten, {ItemId.COOKED_CHICKEN: 2});
      session.dispose();
    });

    test('food the offline auto-eater gets through is counted', () {
      final session = newSession();
      final save = session.saveGameData;
      equipFood(session, 500);
      final defence = save.playerData.skillData[SkillId.DEFENCE]!;
      defence.xp = defence.xpTable[12];
      expect(
        session.encounterController.startEncounterActionFor(scarecrow(session)),
        isTrue,
      );

      settle(session);

      final eaten =
          500 -
          session.inventoryService.getItemCount(
            save.inventoryData,
            ItemId.COOKED_CHICKEN,
          );
      expect(eaten, greaterThan(0));
      final entry = session.activityHistoryController.entries.single;
      expect(entry.foodEaten, {ItemId.COOKED_CHICKEN: eaten});
      expect(entry.offlineMicros, greaterThan(0));

      session.actionTimingController.stop();
      session.dispose();
    });

    test('a live death is logged with what did it', () async {
      final session = newSession();
      final encounter = session.encounterController;
      // an enemy a starting player cannot survive (encounter_death_test)
      expect(
        encounter.startEncounterActionFor(EntityId.IMP.build() as CombatEntity),
        isTrue,
      );

      // the enemy's swing timer runs off the wall clock
      final clock = Stopwatch()..start();
      while (encounter.deathSequence == 0 &&
          clock.elapsed < const Duration(seconds: 10)) {
        encounter.onActionTimingFrame();
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(encounter.deathSequence, 1);

      final entry = session.activityHistoryController.entries.single;
      expect(entry.key.entityId, EntityId.IMP);
      expect(entry.deaths, 1);
      expect(entry.killedBy, EntityId.IMP);
      expect(entry.offlineMicros, 0);
      session.dispose();
    });

    test('the stats clock charges online active time to the entry', () {
      final session = newSession();
      final save = session.saveGameData;
      session.worldController.startExplore();

      final system = ActivityHistorySystem(
        service: service,
        data: ActivityHistoryData(),
        player: save.playerData,
        timing: save.actionTimingData,
        dungeonRun: save.dungeonRun,
        offlineProgressData: OfflineProgressData(),
      );
      final clock = TimeStatsSystem(
        service: TimeStatsService(),
        data: TimeStatsData.fresh(t0),
        player: save.playerData,
        timing: save.actionTimingData,
        activityHistory: system,
      );
      clock.open(now: t0);
      clock.account(now: t0.add(const Duration(seconds: 3)));

      final entry = system.data.entries.single;
      expect(entry.key.kind, BoundActionKind.EXPLORE);
      expect(entry.activeTime, const Duration(seconds: 3));
      expect(entry.offlineMicros, 0);
      expect(entry.startedAt, t0);

      session.actionTimingController.stop();
      session.dispose();
    });
  });

  test('the observer sees results whether or not a settle is open', () {
    final seen = <EncounterActionResult>[];
    final offline = OfflineProgressService(InventoryService())
      ..observer = _Recorder(seen);
    final data = OfflineProgressData();
    offline.record(data, chop());
    expect(seen, hasLength(1));
    // and the report only takes it while settling
    expect(data.report.isEmpty, isTrue);
  });

  testWidgets('settings opens the activity history, newest entry first', (
    tester,
  ) async {
    final files = FileManagerService(store: MemorySaveStore());
    final save = factory.newGame(factory.catalog1());
    service.addTime(save.activityHistory, explore, 60000000, t0);
    service.addEncounterResult(save.activityHistory, tree, chop(kills: 50), t0);
    final index = await files.loadIndex();
    await files.saveSlot(index.activeSlotId, save.toJson());
    await tester.pumpWidget(
      MyApp(
        rawSave: await files.loadSlot(index.activeSlotId),
        fileManagerService: files,
        saveSlots: index,
      ),
    );
    Future<void> pump() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await pump();
    await tester.tap(find.bySemanticsLabel('Settings'));
    await pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('settings-activity-history')),
      200,
    );
    await tester.tap(find.byKey(const ValueKey('settings-activity-history')));
    await pump();

    expect(find.byType(ActivityHistoryScreen), findsOneWidget);
    final newest = find.byKey(const ValueKey('activity-entry-0'));
    expect(
      find.descendant(of: newest, matching: find.textContaining('Chopped')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: newest,
        matching: find.text('defeated 50, gained 50 items, 500 xp'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('activity-entry-1')),
        matching: find.textContaining('Explored'),
      ),
      findsOneWidget,
    );
  });
}

class _Recorder implements ActionResultObserver {
  final List<EncounterActionResult> seen;
  _Recorder(this.seen);

  @override
  void onEncounterResult(EncounterActionResult result) => seen.add(result);

  @override
  void onExploreResult(ExploreResult result) {}

  @override
  void onDeath(EntityId? killedBy) {}
}
