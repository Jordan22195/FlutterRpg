import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/data/bound_action.dart';
import 'package:rpg/data/inventory_data.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/time_stats_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/buff_service.dart';
import 'package:rpg/services/equipment_service.dart';
import 'package:rpg/services/inventory_service.dart';
import 'package:rpg/services/offline_progress_service.dart';
import 'package:rpg/services/player_data_service.dart';
import 'package:rpg/services/skill_service.dart';
import 'package:rpg/services/time_stats_service.dart';
import 'package:rpg/systems/offline_progress_system.dart';
import 'package:rpg/systems/potion_system.dart';
import 'package:rpg/systems/time_stats_system.dart';
import 'package:rpg/widgets/time_stats_section.dart';

// The save's stats clock: where its time went, open and shut, active and
// idle, and what the active time was spent on.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final t0 = DateTime(2026, 11, 27, 12);
  DateTime at(double seconds) =>
      t0.add(Duration(microseconds: (seconds * 1e6).round()));
  const s = 1000000;

  PlayerData newPlayer() =>
      GameSessionFactory().newGame(GameSessionFactory().catalog1()).playerData;

  ({
    TimeStatsSystem system,
    TimeStatsData data,
    PlayerData player,
    ActionTimingData timing,
  })
  clock() {
    final data = TimeStatsData.fresh(t0);
    final player = newPlayer();
    final timing = ActionTimingData();
    final system = TimeStatsSystem(
      service: TimeStatsService(),
      data: data,
      player: player,
      timing: timing,
    );
    system.open(now: t0);
    return (system: system, data: data, player: player, timing: timing);
  }

  group('save', () {
    test('round trips every figure', () {
      final data = TimeStatsData.fresh(t0)
        ..onlineActiveMicros = 5
        ..onlineIdleMicros = 6
        ..offlineTotalMicros = 9
        ..offlineActiveMicros = 4
        ..boostingMicros = 2
        ..sessionCount = 3
        ..longestSessionMicros = 7
        ..longestAwayMicros = 8
        ..byActivity = {BoundActionKind.CRAFT: 11}
        ..byStance = {Stance.strong: 12}
        ..bySkill = {SkillId.MINING: 13}
        ..byZone = {ZoneId.TUTORIAL_FARM: 14};
      final back = TimeStatsData.tryFromJson(
        jsonDecode(jsonEncode(data.toJson())),
      )!;
      expect(back.toJson(), data.toJson());
    });

    test('a save without time stats starts a fresh clock, as a new save', () {
      final factory = GameSessionFactory();
      final raw =
          jsonDecode(jsonEncode(factory.newGame(factory.catalog1()).toJson()))
              as Map<String, dynamic>;
      raw.remove('timeStats');
      final before = DateTime.now();
      final loaded = SaveGameData.fromJson(raw);
      expect(loaded.timeStats.startedAt.isBefore(before), isFalse);
      expect(loaded.timeStats.totalActive, Duration.zero);
      expect(loaded.timeStats.offlineTotal, Duration.zero);
      expect(loaded.timeStats.sessionCount, 0);
    });

    test('an unreadable block starts a fresh clock too', () {
      expect(TimeStatsData.tryFromJson('nonsense'), isNull);
      expect(TimeStatsData.tryFromJson({'onlineIdle': 5}), isNull);
    });
  });

  group('online clock', () {
    test('idle with nothing running', () {
      final c = clock();
      c.system.account(now: at(3));
      expect(c.data.onlineIdleMicros, 3 * s);
      expect(c.data.onlineActiveMicros, 0);
      expect(c.data.byStance, isEmpty);
    });

    test('active time is broken down by activity, stance, skill, zone', () {
      final c = clock();
      c.timing
        ..running = true
        ..actionSkill = SkillId.MINING
        ..boundAction = const BoundAction.encounter(
          zoneId: ZoneId.TUTORIAL_FARM,
          entityId: EntityId.NULL,
        );
      c.player.stance = Stance.strong;
      c.system.account(now: at(2));
      c.timing.boostLocked = true;
      c.system.account(now: at(3));

      expect(c.data.onlineActiveMicros, 3 * s);
      expect(c.data.byActivity, {BoundActionKind.ENCOUNTER: 3 * s});
      expect(c.data.byStance, {Stance.strong: 3 * s});
      expect(c.data.bySkill, {SkillId.MINING: 3 * s});
      expect(c.data.byZone, {c.player.currentZoneId: 3 * s});
      expect(c.data.boostingMicros, 1 * s);
      expect(c.data.longestSessionMicros, 3 * s);
    });

    test('a long gap between ticks is time away and a new session', () {
      final c = clock();
      c.system.account(now: at(1));
      c.system.account(now: at(61));
      expect(c.data.onlineIdleMicros, 1 * s);
      expect(c.data.offlineTotalMicros, 60 * s);
      expect(c.data.longestAwayMicros, 60 * s);
      expect(c.data.sessionCount, 2);
      expect(c.data.currentSessionMicros, 0);
      expect(c.data.longestSessionMicros, 1 * s);
    });

    test('paused, the clock stands still; resumed, the pause is time away', () {
      final c = clock();
      c.system.pause(now: at(2));
      c.system.account(now: at(5));
      expect(c.data.onlineIdleMicros, 2 * s);
      c.system.resume(now: at(7));
      expect(c.data.offlineTotalMicros, 5 * s);
      c.system.account(now: at(8));
      expect(c.data.onlineIdleMicros, 3 * s);
    });

    test('zone time counts idle, active and away alike', () {
      final c = clock();
      final zone = c.player.currentZoneId;
      c.system.account(now: at(2)); // idle
      c.timing.running = true;
      c.system.account(now: at(5)); // active
      c.system.pause(now: at(5));
      c.system.resume(now: at(65)); // away
      expect(c.data.byZone, {zone: 65 * s});
      // the active breakdowns only saw the active stretch
      expect(c.data.byStance.values.single, 3 * s);
    });

    test('the current session, the average one and the boosted share', () {
      final c = clock();
      c.timing
        ..running = true
        ..buttonHeld = true;
      c.system.account(now: at(4));
      c.timing.buttonHeld = false;
      c.system.account(now: at(8));
      expect(c.data.currentSession, const Duration(seconds: 8));
      expect(c.data.boostingShare, closeTo(0.5, 1e-9));

      c.system.pause(now: at(8));
      c.system.resume(now: at(100));
      c.system.account(now: at(102));
      expect(c.data.sessionCount, 2);
      expect(c.data.currentSession, const Duration(seconds: 2));
      expect(c.data.longestSession, const Duration(seconds: 8));
      // ten seconds in the app over two sessions
      expect(c.data.averageSession, const Duration(seconds: 5));
    });

    test('opening a save charges the time since it last accounted', () {
      final data = TimeStatsData.fresh(t0);
      final system = TimeStatsSystem(
        service: TimeStatsService(),
        data: data,
        player: newPlayer(),
        timing: ActionTimingData(),
      );
      system.open(now: at(3600));
      expect(data.offlineTotal, const Duration(hours: 1));
      expect(data.offlineIdle, const Duration(hours: 1));
      expect(data.sessionCount, 1);
    });
  });

  group('offline settle', () {
    late OfflineProgressSystem settle;
    late TimeStatsData data;

    setUp(() {
      final buffService = BuffService();
      final skillService = SkillService();
      final playerDataService = PlayerDataService(
        buffService: buffService,
        equpmentService: EquipmentService(),
        skillService: skillService,
      );
      final timingService = ActionTimingService();
      data = TimeStatsData.fresh(t0);
      settle = OfflineProgressSystem(
        actionTimingService: timingService,
        actionTimingSystem: ActionTimingSystem(
          actionTimingService: timingService,
          playerDataService: playerDataService,
          equipmentService: EquipmentService(),
        ),
        playerDataService: playerDataService,
        skillService: skillService,
        buffService: buffService,
        offlineProgressService: OfflineProgressService(InventoryService()),
        offlineProgressData: OfflineProgressData(),
        potionSystem: PotionSystem(
          buffService: buffService,
          inventoryService: InventoryService(),
        ),
        inventoryData: InventoryData(itemMap: {}),
        timeStatsService: TimeStatsService(),
        timeStatsData: data,
      );
    });

    test('a gap the loop ran through is all active offline', () {
      final player = newPlayer()..stance = Stance.fast;
      final timing = ActionTimingData()
        ..running = true
        ..actionSkill = SkillId.WOODCUTTING
        ..boundAction = const BoundAction.explore(zoneId: ZoneId.TUTORIAL_FARM)
        ..onFire = (_, {bool offline = false, DateTime? at, Duration? span}) {};
      player.lastActionTime = t0;
      settle.settle(player, timing, now: at(600));
      // the stats clock saw the whole gap away
      TimeStatsService().recordAway(data, 600 * s, zone: ZoneId.NULL);

      expect(data.offlineActive.inSeconds, closeTo(600, 1));
      expect(data.offlineIdle.inSeconds, closeTo(0, 1));
      expect(data.byActivity[BoundActionKind.EXPLORE]! ~/ s, closeTo(600, 1));
      expect(data.bySkill[SkillId.WOODCUTTING]! ~/ s, closeTo(600, 1));
      expect(data.byStance[Stance.fast]! ~/ s, closeTo(600, 1));
      // zone time comes from the away gap, not the settle, so it is not
      // counted twice
      expect(data.byZone, isEmpty);
    });

    test('a loop that stops early leaves the rest of the gap idle', () {
      final player = newPlayer();
      late ActionTimingData timing;
      timing = ActionTimingData()
        ..running = true
        ..onFire = (_, {bool offline = false, DateTime? at, Duration? span}) {
          timing.running = false;
        };
      player.lastActionTime = t0;
      settle.settle(player, timing, now: at(600));
      TimeStatsService().recordAway(data, 600 * s, zone: ZoneId.NULL);

      expect(data.offlineActive.inSeconds, lessThan(10));
      expect(data.offlineIdle.inSeconds, greaterThan(590));
    });
  });

  test('play time reads in its two largest units', () {
    expect(formatPlayTime(const Duration(seconds: 12)), '12s');
    expect(formatPlayTime(const Duration(minutes: 4, seconds: 10)), '4m 10s');
    expect(formatPlayTime(const Duration(hours: 2, minutes: 5)), '2h 05m');
    expect(formatPlayTime(const Duration(days: 3, hours: 4)), '3d 4h');
  });
}
