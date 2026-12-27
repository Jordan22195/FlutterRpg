import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/dungeons/dungeon_id.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/offline_progress_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/skill_service.dart';
import 'package:rpg/systems/offline_progress_system.dart';
import 'package:rpg/systems/offline_report_probe.dart';
import 'package:rpg/systems/potion_system.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/offline_progress_dialog.dart';

import 'support/gathering_tools.dart';

// The redesigned offline dialog (design/OFFLINE_DIALOG_REDESIGN.md): what
// the settle now records - the boost's stretches and the stamina bar, why
// the loop stopped - what the probe reads off the game around it, how two
// reports merge, and the dialog that shows it all.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('boost and stamina', () {
    late PlayerDataService playerDataService;
    late ActionTimingService timingService;
    late ActionTimingSystem timingSystem;
    late OfflineProgressData data;
    late OfflineProgressSystem system;

    setUp(() {
      final buffService = BuffService();
      final skillService = SkillService();
      playerDataService = PlayerDataService(
        buffService: buffService,
        equpmentService: EquipmentService(),
        skillService: skillService,
      );
      timingService = ActionTimingService();
      timingSystem = ActionTimingSystem(
        actionTimingService: timingService,
        playerDataService: playerDataService,
        equipmentService: EquipmentService(),
      );
      data = OfflineProgressData();
      system = OfflineProgressSystem(
        actionTimingService: timingService,
        actionTimingSystem: timingSystem,
        playerDataService: playerDataService,
        skillService: skillService,
        buffService: buffService,
        offlineProgressService: OfflineProgressService(InventoryService()),
        offlineProgressData: data,
        potionSystem: PotionSystem(
          buffService: buffService,
          inventoryService: InventoryService(),
        ),
        inventoryData: InventoryData(itemMap: {}),
      );
    });

    PlayerData newPlayer() => GameSessionFactory()
        .newGame(GameSessionFactory().catalog1())
        .playerData;

    void setLevel(PlayerData player, SkillId skill, int level) {
      final s = player.skillData[skill]!;
      s.xp = s.xpTable[level];
    }

    ActionTimingData running() => ActionTimingData()
      ..running = true
      ..onFire = (count, {bool offline = false, DateTime? at, Duration? span}) {};

    DateTime away(PlayerData player, double seconds) {
      final now = DateTime.now();
      player.lastActionTime = now.subtract(
        Duration(microseconds: (seconds * 1e6).round()),
      );
      return now;
    }

    void lockSpeedBoost(PlayerData player, ActionTimingData state) {
      state.boostLocked = true;
      state.percentOfMaxBoost = 1.0;
      state.maxBoostMultiplier = timingService.maxSpeedBoostForStat(
        playerDataService.getStatTotals(player)[SkillId.SPEED] ?? 1,
      );
    }

    test('a speed boost that runs dry splits the gap into boosted and '
        'normal stretches', () {
      final player = newPlayer();
      setLevel(player, SkillId.SPEED, 20);
      setLevel(player, SkillId.STAMINA, 20);
      player.stamina = playerDataService.getMaxStamina(player);
      final start = player.stamina;
      final state = running();
      lockSpeedBoost(player, state);
      final multiplier = timingService.getCurrentSpeedMultiplier(state);

      system.settle(player, state, now: away(player, 3600));

      final r = data.pending!;
      expect(r.boostSkill, SkillId.SPEED);
      expect(r.boostMultiplier, closeTo(multiplier, 1e-9));
      expect(r.staminaEmptied, isTrue);
      expect(r.boostedSeconds, greaterThan(0));
      expect(r.normalSeconds, greaterThan(r.boostedSeconds));
      // the two stretches are the whole hour
      expect(
        r.boostedSeconds + r.normalSeconds + r.restingSeconds,
        closeTo(3600, 1e-3),
      );
      // the boost trained speed and stamina by the second it held
      expect(r.xp[SkillId.STAMINA], closeTo(r.boostedSeconds, 1e-3));
      expect(
        r.xp[SkillId.SPEED],
        closeTo(r.boostedSeconds * multiplier, 1e-3),
      );
      expect(r.staminaStart, start);
      expect(r.staminaEnd, player.stamina);
      expect(r.staminaMax, playerDataService.getMaxStamina(player));
    });

    test('a boost the pool outlasts is held the whole time', () {
      final player = newPlayer();
      setLevel(player, SkillId.SPEED, 20);
      setLevel(player, SkillId.STAMINA, 99);
      player.stamina = playerDataService.getMaxStamina(player);
      final state = running();
      lockSpeedBoost(player, state);

      // ten seconds: a full pool funds a couple of dozen at this boost
      system.settle(player, state, now: away(player, 10));

      final r = data.pending!;
      expect(r.boostSkill, SkillId.SPEED);
      expect(r.staminaEmptied, isFalse);
      expect(r.boostedSeconds, closeTo(10, 1e-3));
      expect(r.normalSeconds, 0);
      expect(r.staminaEnd, lessThan(r.staminaStart!));
    });

    test('no boost: one normal stretch, and the bar refills', () {
      final player = newPlayer();
      setLevel(player, SkillId.RECOVERY, 20);
      player.stamina = 0;

      system.settle(player, running(), now: away(player, 600));

      final r = data.pending!;
      expect(r.boostSkill, isNull);
      expect(r.boostedSeconds, 0);
      expect(r.normalSeconds, closeTo(600, 1e-3));
      expect(r.staminaStart, 0);
      expect(r.staminaEnd, greaterThan(0));
    });

    test('a loop that stops short says when, and rests the rest', () {
      final player = newPlayer();
      setLevel(player, SkillId.RECOVERY, 20);
      setLevel(player, SkillId.STAMINA, 99);
      player.stamina = 0;
      var fires = 0;
      final state = ActionTimingData()..running = true;
      state.onFire =
          (count, {bool offline = false, DateTime? at, Duration? span}) {
            if (++fires >= 2) timingService.stop(state);
          };

      system.settle(player, state, now: away(player, 3600));

      final r = data.pending!;
      expect(r.died, isFalse);
      expect(r.stoppedAfter, isNotNull);
      expect(r.stoppedAfter!, lessThan(const Duration(hours: 1)));
      expect(
        r.restingSeconds,
        closeTo(3600 - r.stoppedAfter!.inMicroseconds / 1e6, 1e-3),
      );
    });
  });

  group('merging', () {
    test('a second gap adds its counts and durations, keeps the first '
        'start and the second end', () {
      final service = OfflineProgressService(InventoryService());
      final data = OfflineProgressData();

      service.begin(data, const Duration(minutes: 10));
      data.report
        ..actionCount = 5
        ..headline = 'Ran Silt Warrens in Mudmouth'
        ..boostSkill = SkillId.SPEED
        ..boostMultiplier = 1.5
        ..boostedSeconds = 300
        ..normalSeconds = 300
        ..staminaStart = 400
        ..staminaEnd = 0
        ..staminaEmptied = true
        ..floorClears = {0: 2}
        ..floorDefeated = {
          0: {EntityId.CHICKEN: 4},
        }
        ..spent = {ItemId.COPPER_ORE: 10}
        ..newItems = {ItemId.LOGS}
        ..levelsFrom = {SkillId.ATTACK: 10};
      service.finish(data);

      service.begin(data, const Duration(hours: 2));
      data.report
        ..actionCount = 7
        ..boostMultiplier = 1
        ..normalSeconds = 7000
        ..restingSeconds = 200
        ..staminaStart = 0
        ..staminaEnd = 500
        ..stoppedAfter = const Duration(hours: 1)
        ..floorClears = {0: 1, 1: 3}
        ..floorDefeated = {
          0: {EntityId.CHICKEN: 2},
        }
        ..spent = {ItemId.COPPER_ORE: 5}
        ..newItems = {ItemId.OAK_LOGS}
        ..levelsFrom = {SkillId.ATTACK: 12};
      service.finish(data);

      final r = data.pending!;
      expect(r.actionCount, 12);
      expect(r.headline, 'Ran Silt Warrens in Mudmouth');
      expect(r.boostSkill, SkillId.SPEED);
      expect(r.boostMultiplier, 1.5);
      expect(r.boostedSeconds, 300);
      expect(r.normalSeconds, 7300);
      expect(r.restingSeconds, 200);
      expect(r.staminaStart, 400);
      expect(r.staminaEnd, 500);
      expect(r.staminaEmptied, isTrue);
      // the second gap's clock started where the first ended
      expect(r.stoppedAfter, const Duration(hours: 1, minutes: 10));
      expect(r.floorClears, {0: 3, 1: 3});
      expect(r.floorDefeated[0]![EntityId.CHICKEN], 6);
      expect(r.spent[ItemId.COPPER_ORE], 15);
      expect(r.newItems, {ItemId.LOGS, ItemId.OAK_LOGS});
      expect(r.levelsFrom[SkillId.ATTACK], 10);
    });
  });

  group('the probe', () {
    ({OfflineReportProbe probe, SaveGameData save}) build() {
      final factory = GameSessionFactory();
      final save = factory.newGame(factory.catalog1());
      final probe = OfflineReportProbe(
        inventory: save.inventoryData,
        buffs: () => save.playerData.buffData,
        dungeonRun: save.dungeonRun,
        dungeonProgress: save.dungeonProgress,
        currentZone: () => save.playerData.currentZoneId,
        levelOf: (skill) => 1,
        describe: () => (headline: 'Crafted Copper Bar', skill: SkillId.NULL),
        isExploring: () => false,
        zonePercent: (_) => 0,
        openablePaths: (_) => const [],
      );
      return (probe: probe, save: save);
    }

    test('what the bag lost, less what was eaten and drunk, is spent; '
        'what it never held is new', () {
      final (:probe, :save) = build();
      final bag = save.inventoryData.itemMap;
      bag[ItemId.COPPER_ORE] = 20;
      bag[ItemId.MINOR_SPEED_POTION] = 3;
      final before = probe.capture();

      final report = OfflineProgressReport()
        ..potionsUsed = {ItemId.MINOR_SPEED_POTION: 2}
        ..stoppedAfter = const Duration(hours: 1);
      InventoryService().addItems(report.items, [
        ObjectStack<ItemId>(id: ItemId.LOGS, count: 4),
      ]);
      // the settle ate all the ore and two potions, and banked the logs
      bag.remove(ItemId.COPPER_ORE);
      bag[ItemId.MINOR_SPEED_POTION] = 1;
      bag[ItemId.LOGS] = 4;

      probe.fill(before, report);

      expect(report.headline, 'Crafted Copper Bar');
      expect(report.spent, {ItemId.COPPER_ORE: 20});
      expect(report.newItems, contains(ItemId.LOGS));
      // the loop stopped and the ore is gone: that is why
      expect(report.outOf, ItemId.COPPER_ORE);
    });

    test('dungeon clears, chests and a first boss kill are read off the '
        'progress', () {
      final (:probe, :save) = build();
      // a dungeon with a boss closing one of its floors
      late DungeonId dungeon;
      late int bossFloor;
      found:
      for (final id in DungeonId.values) {
        if (!id.isReal) continue;
        final entries = id.definition.entries;
        for (var i = 0; i < entries.length; i++) {
          final members = entries[i].entities;
          if (members.isEmpty) continue;
          final def = members.last.entityId.definition;
          if (def is CombatEntityDefinition && def.isDungeonBoss) {
            dungeon = id;
            bossFloor = i;
            break found;
          }
        }
      }
      save.dungeonRun
        ..active = true
        ..dungeonId = dungeon;
      final before = probe.capture();

      final progress = save.dungeonProgress;
      progress.recordRun(dungeon, bossFloor);
      progress.recordRun(dungeon, bossFloor);
      progress.earnChest(dungeon);

      final report = OfflineProgressReport();
      probe.fill(before, report);

      expect(report.dungeonId, dungeon);
      expect(report.floorClears[bossFloor], 2);
      expect(report.chestsEarned, 1);
      expect(
        report.firstBossKills,
        [dungeon.definition.entries[bossFloor].entities.last.entityId],
      );
    });
  });

  group('the dialog', () {
    Future<GameSession> pumpBody(
      WidgetTester tester,
      OfflineProgressReport report,
      OfflineRollout rollout,
    ) async {
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final session = factory.create(
        save: withGatheringTools(factory.newGame(catalogs)),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      registerCatalogIconResolvers();
      EnumImageProviderLookup.register<SkillId>(
        SkillController.imageProviderFor,
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<GameSession>.value(value: session),
            ChangeNotifierProvider<InventoryController>.value(
              value: session.inventoryController,
            ),
            ChangeNotifierProvider<BuffController>.value(
              value: session.buffController,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: OfflineProgressBody(report: report, rollout: rollout),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return session;
    }

    testWidgets('shows what happened, section by section', (tester) async {
      final dungeon = DungeonId.values.firstWhere(
        (id) => id.isReal && id.definition.entries.length >= 2,
      );
      final entries = dungeon.definition.entries;
      final boss = entries[1].entities.last.entityId;
      final report = OfflineProgressReport()
        ..timeAway = const Duration(hours: 6, minutes: 12)
        ..actionCount = 1240
        ..headline = 'Ran ${dungeon.definition.name}'
        ..activitySkill = SkillId.ATTACK
        ..died = true
        ..killedBy = EntityId.CHICKEN
        ..diedAfter = const Duration(hours: 5, minutes: 48)
        ..dungeonId = dungeon
        ..chestsEarned = 2
        ..firstBossKills = [boss]
        ..floorClears = {0: 3, 1: 2}
        ..floorDefeated = {
          0: {EntityId.CHICKEN: 180},
          1: {boss: 2},
        }
        ..diedOnFloor = 1
        ..damageDealt = 1920000
        ..boostSkill = SkillId.SPEED
        ..boostMultiplier = 1.8
        ..boostedSeconds = 72 * 60
        ..normalSeconds = 276 * 60
        ..staminaStart = 420
        ..staminaEnd = 500
        ..staminaMax = 500
        ..staminaEmptied = true
        ..foodEaten = {ItemId.LOGS: 86}
        ..spent = {ItemId.COPPER_ORE: 12};
      final rollout = OfflineRollout();
      final session = await pumpBody(tester, report, rollout);

      expect(find.text('Ran ${dungeon.definition.name}'), findsOneWidget);
      expect(find.textContaining('6h 12m away'), findsOneWidget);
      expect(
        find.text('Died to a Chicken after 5h 48m. The loop stopped.'),
        findsOneWidget,
      );
      expect(find.text('HIGHLIGHTS'), findsOneWidget);
      expect(find.text('First ${boss.definition.name} kill'), findsOneWidget);
      expect(find.text('2 chests ready'), findsOneWidget);
      expect(find.text('BOOST AND STAMINA'), findsOneWidget);
      expect(find.text('Speed boost ×1.8'), findsOneWidget);
      expect(find.text('Then normal speed for 4h 36m'), findsOneWidget);
      expect(find.text('Ran dry, then refilled'), findsOneWidget);
      expect(find.text('SPENT'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
      expect(find.text('Materials'), findsOneWidget);
      expect(find.text('ACTIVITY'), findsOneWidget);
      expect(find.text(entries[0].name), findsOneWidget);
      expect(find.text('Cleared ×3'), findsOneWidget);
      expect(find.text('Died on run 3'), findsOneWidget);
      expect(find.text('Damage dealt'), findsOneWidget);

      // the rollout plays, then Skip jumps to the end
      expect(rollout.finished, isFalse);
      rollout.skip();
      await tester.pump();
      expect(rollout.finished, isTrue);
      expect(find.text('500 / 500'), findsOneWidget);
      expect(find.textContaining('1,240 actions'), findsOneWidget);

      session.dispose();
    });

    testWidgets('a gained item wears its rarity, new or not', (tester) async {
      final report = OfflineProgressReport()
        ..timeAway = const Duration(hours: 1);
      final gear = {
        for (final (id, rarity) in [
          (ItemId.COPPER_DAGGER, Rarity.UNCOMMON),
          (ItemId.ROUGH_LEATHER_CLOAK, Rarity.RARE),
          (ItemId.CHICKEN_CHARM, Rarity.EPIC),
        ])
          id: rarity,
      };
      for (final MapEntry(key: id, value: rarity) in gear.entries) {
        InventoryService().addEquipment(
          report.items,
          id.build() as EquipmentItem..quality = rarity,
        );
      }
      // new must not hide the rarity
      report.newItems = {...gear.keys};
      final rollout = OfflineRollout();
      final session = await pumpBody(tester, report, rollout);
      rollout.skip();
      await tester.pump();

      for (final MapEntry(key: id, value: rarity) in gear.entries) {
        final tile = tester.widget<ItemStackTile<ItemId>>(
          find.byWidgetPredicate(
            (w) => w is ItemStackTile<ItemId> && w.id == id,
          ),
        );
        expect(tile.borderColor, rarityBorderColor(rarity), reason: id.name);
      }

      session.dispose();
    });

    testWidgets('gained stops at three rows, new and rare first, and opens '
        'out', (tester) async {
      final report = OfflineProgressReport()
        ..timeAway = const Duration(hours: 1);
      final ids = [
        for (final id in ItemId.values)
          if (id != ItemId.NULL && id.definition is! EquipmentItemDefinition)
            id,
      ].take(20).toList();
      InventoryService().addItems(report.items, [
        for (final id in ids) ObjectStack<ItemId>(id: id, count: 2),
      ]);
      report.newItems = {ids.last};
      final rollout = OfflineRollout();
      final session = await pumpBody(tester, report, rollout);
      rollout.skip();
      await tester.pump();

      expect(find.text('+6'), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('offline-more')));
      await tester.pump();
      expect(find.text('+6'), findsNothing);
      expect(find.byType(ItemStackTile<ItemId>), findsNWidgets(20));

      session.dispose();
    });
  });
}
