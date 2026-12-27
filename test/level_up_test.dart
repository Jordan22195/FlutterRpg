import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/controllers/level_up_controller.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/skill_unlocks.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/main_shell.dart';
import 'package:rpg/screens/skill_detail_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/level_up_ribbon.dart';
import 'package:rpg/widgets/skil_tile.dart';
import 'package:rpg/widgets/skill_grid_tile.dart';

// Level-ups: every level pops the skill's rings and taps the phone; a level
// that unlocks something drops a ribbon naming it and marks it NEW until it
// is seen. Levels an offline settle brings are left to the offline dialog.

const _skill = SkillId.FIREMAKING;

/// The level [skill]'s first unlock past level 1 sits at, and the unlocks
/// there.
({int level, List<SkillUnlock> unlocks}) _firstUnlock(
  SkillId skill,
  GameSession session,
) {
  final all = unlocksForSkill(skill, session.catalogBundle);
  final level = all
      .map((u) => u.levelRequirement)
      .where((l) => l > 1)
      .reduce((a, b) => a < b ? a : b);
  return (
    level: level,
    unlocks: [
      for (final u in all)
        if (u.levelRequirement == level) u,
    ],
  );
}

/// The lowest level above 1 at which [skill] unlocks nothing.
int _emptyLevel(SkillId skill, GameSession session) {
  final levels = {
    for (final u in unlocksForSkill(skill, session.catalogBundle))
      u.levelRequirement,
  };
  var l = 2;
  while (levels.contains(l)) {
    l++;
  }
  return l;
}

void _setLevel(GameSession session, SkillId skill, int level) {
  session.skillService.setLevel(
    level,
    session.saveGameData.playerData.skillData[skill]!,
  );
}

void main() {
  group('the controller', () {
    final factory = GameSessionFactory();

    ({GameSession session, LevelUpController levelUps, List<int> taps})
    setUp() {
      final catalogs = factory.catalog1();
      final session = factory.create(
        save: factory.newGame(catalogs),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      final taps = <int>[];
      final levelUps = LevelUpController(
        playerData: session.playerDataController,
        unlocksFor: (s) => unlocksForSkill(s, catalogs),
        marks: session.saveGameData.playerData.newUnlocks,
        haptic: () => taps.add(1),
      );
      return (session: session, levelUps: levelUps, taps: taps);
    }

    test('a level that unlocks something pops, taps, queues a ribbon and '
        'marks its unlocks new', () {
      final (:session, :levelUps, :taps) = setUp();
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();

      _setLevel(session, _skill, first.level);
      levelUps.check();

      expect(levelUps.popSerial(_skill), 1);
      expect(taps, hasLength(1));
      final ribbon = levelUps.ribbon!;
      expect(ribbon.skill, _skill);
      expect(ribbon.to, first.level);
      expect(
        ribbon.unlocks.map((u) => u.name),
        unorderedEquals(first.unlocks.map((u) => u.name)),
      );
      for (final u in first.unlocks) {
        expect(levelUps.isNew(LevelUpController.unlockKey(_skill, u)), isTrue);
      }
      expect(levelUps.hasNewFor(_skill), isTrue);

      levelUps.markSkillSeen(_skill);
      expect(levelUps.hasNewFor(_skill), isFalse);
      expect(levelUps.hasAnyNew, isFalse);

      levelUps.dispose();
      session.dispose();
    });

    test('a level with nothing to unlock pops and taps, but brings no '
        'ribbon', () {
      final (:session, :levelUps, :taps) = setUp();
      final level = _emptyLevel(_skill, session);
      _setLevel(session, _skill, level - 1);
      levelUps.rebaseline();

      _setLevel(session, _skill, level);
      levelUps.check();

      expect(levelUps.popSerial(_skill), 1);
      expect(taps, hasLength(1));
      expect(levelUps.ribbon, isNull);
      expect(levelUps.hasAnyNew, isFalse);

      levelUps.dispose();
      session.dispose();
    });

    test('the same skill climbing again while its ribbon is up makes one '
        'ribbon for the whole climb', () {
      final (:session, :levelUps, taps: _) = setUp();
      final all = unlocksForSkill(_skill, session.catalogBundle);
      final levels = {
        for (final u in all)
          if (u.levelRequirement > 1) u.levelRequirement,
      }.toList()..sort();
      _setLevel(session, _skill, levels[0] - 1);
      levelUps.rebaseline();

      _setLevel(session, _skill, levels[0]);
      levelUps.check();
      final firstSerial = levelUps.ribbon!.serial;
      _setLevel(session, _skill, levels[1]);
      levelUps.check();

      final ribbon = levelUps.ribbon!;
      expect(ribbon.from, levels[0] - 1);
      expect(ribbon.to, levels[1]);
      expect(ribbon.serial, greaterThan(firstSerial));
      expect(
        ribbon.unlocks.map((u) => u.levelRequirement).toSet(),
        containsAll([levels[0], levels[1]]),
      );
      levelUps.dismissRibbon();
      expect(levelUps.ribbon, isNull);

      levelUps.dispose();
      session.dispose();
    });

    test('NEW marks survive a save and reload; ones the catalog no longer '
        'has are dropped', () {
      final (:session, :levelUps, taps: _) = setUp();
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();
      _setLevel(session, _skill, first.level);
      levelUps.check();
      final key = LevelUpController.unlockKey(_skill, first.unlocks.first);
      // the marks are the save's own set, written through
      expect(session.saveGameData.playerData.newUnlocks, contains(key));

      // plus one for an unlock since renamed out of the catalog
      const stale = 'FIREMAKING|Recipe|A Recipe That Is Gone';
      session.saveGameData.playerData.newUnlocks.add(stale);

      final json = jsonDecode(jsonEncode(session.saveGameData.toJson()));
      final restored = SaveGameData.fromJson(json as Map<String, dynamic>);
      expect(restored.playerData.newUnlocks, containsAll([key, stale]));

      // loading goes through create(), which builds the controller on them
      final reloaded = factory.create(
        save: restored,
        catalogs: session.catalogBundle,
        vsync: const TestVSync(),
      );
      final marks = reloaded.levelUpController;
      expect(marks.isNew(key), isTrue);
      expect(marks.hasNewFor(_skill), isTrue);
      expect(marks.isNew(stale), isFalse);
      expect(
        reloaded.saveGameData.playerData.newUnlocks,
        isNot(contains(stale)),
      );

      // and seeing them clears them from the save
      marks.markSkillSeen(_skill);
      expect(reloaded.saveGameData.playerData.newUnlocks, isEmpty);

      levelUps.dispose();
      reloaded.dispose();
      session.dispose();
    });

    test('seen marks clear even once the session is gone', () {
      // the skill screen marks its unlocks seen just after it unmounts,
      // and switching saves tears the session down in the same breath
      final (:session, :levelUps, taps: _) = setUp();
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level);
      levelUps.check();
      expect(levelUps.hasNewFor(_skill), isTrue);

      levelUps.dispose();
      levelUps.markSkillSeen(_skill);
      expect(levelUps.hasNewFor(_skill), isFalse);
      session.dispose();
    });

    test('a save from before the marks were kept loads with none', () {
      final (:session, :levelUps, taps: _) = setUp();
      final json =
          jsonDecode(jsonEncode(session.saveGameData.toJson()))
              as Map<String, dynamic>;
      (json['playerData'] as Map<String, dynamic>).remove('newUnlocks');
      expect(SaveGameData.fromJson(json).playerData.newUnlocks, isEmpty);
      levelUps.dispose();
      session.dispose();
    });

    test('levels brought by an offline settle are not celebrated', () {
      final (:session, levelUps: mine, taps: _) = setUp();
      mine.dispose();
      // the session's own controller, which the loop's settle is wired to
      final levelUps = session.levelUpController;
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();

      _setLevel(session, _skill, first.level);
      // as the loop does after settling a gap
      session.actionTimingController.onOfflineSettled?.call();
      levelUps.check();

      expect(levelUps.popSerial(_skill), 0);
      expect(levelUps.ribbon, isNull);
      // but what the levels unlocked is still marked NEW
      for (final u in first.unlocks) {
        expect(
          levelUps.isNew(LevelUpController.unlockKey(_skill, u)),
          isTrue,
          reason: u.name,
        );
      }

      session.dispose();
    });
  });

  group('in the app', () {
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 100));
    }

    GameSession sessionOf(WidgetTester tester) => Provider.of<GameSession>(
      tester.element(find.byType(MainShell)),
      listen: false,
    );

    Future<void> boot(WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
      );
      await settle(tester);
    }

    Future<void> unmount(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }

    testWidgets('the ribbon names the unlock, badges Skills, and a tap '
        'opens the skill with the unlock marked NEW until left', (
      tester,
    ) async {
      await boot(tester);
      final session = sessionOf(tester);
      final levelUps = session.levelUpController;
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();
      final badgesBefore = find
          .byKey(const ValueKey('nav-badge'))
          .evaluate()
          .length;

      _setLevel(session, _skill, first.level);
      session.playerDataController.refresh();
      await settle(tester);

      final ribbon = find.byKey(const ValueKey('level-up-ribbon'));
      expect(ribbon, findsOneWidget);
      expect(
        find.descendant(
          of: ribbon,
          matching: find.text(first.unlocks.first.name),
        ),
        findsOneWidget,
      );
      // the Skills button wears the new-thing dot
      expect(
        find.byKey(const ValueKey('nav-badge')).evaluate().length,
        badgesBefore + 1,
      );

      await tester.tap(ribbon);
      await settle(tester);
      expect(find.byType(SkillDetailScreen), findsOneWidget);
      expect(
        find.byKey(ValueKey('unlock-new-${first.unlocks.first.name}')),
        findsOneWidget,
      );
      // the ribbon left with the tap
      expect(find.byKey(const ValueKey('level-up-ribbon')), findsNothing);

      Navigator.of(tester.element(find.byType(SkillDetailScreen))).pop();
      await settle(tester);
      expect(levelUps.hasNewFor(_skill), isFalse);

      await unmount(tester);
    });

    testWidgets('an untouched ribbon leaves on its own', (tester) async {
      await boot(tester);
      final session = sessionOf(tester);
      final levelUps = session.levelUpController;
      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();
      _setLevel(session, _skill, first.level);
      session.playerDataController.refresh();
      await settle(tester);
      expect(find.byKey(const ValueKey('level-up-ribbon')), findsOneWidget);

      await tester.pump(LevelUpRibbon.showFor);
      await settle(tester);
      expect(find.byKey(const ValueKey('level-up-ribbon')), findsNothing);
      expect(levelUps.ribbon, isNull);
      // leaving on its own is not looking: the marks stay
      expect(levelUps.hasNewFor(_skill), isTrue);

      await unmount(tester);
    });
  });

  group('the ring', () {
    testWidgets('pops on its skill\'s level-up, settles back, and carries '
        'the new dot', (tester) async {
      registerCatalogIconResolvers();
      EnumImageProviderLookup.register<SkillId>(
        SkillController.imageProviderFor,
      );
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final session = factory.create(
        save: factory.newGame(catalogs),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      final levelUps = session.levelUpController;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<GameSession>.value(value: session),
            ChangeNotifierProvider<PlayerDataController>.value(
              value: session.playerDataController,
            ),
            ChangeNotifierProvider<LevelUpController>.value(value: levelUps),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(child: SkillTile(id: _skill)),
            ),
          ),
        ),
      );
      await tester.pump();

      final sparks = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is LevelUpSparkPainter,
      );
      expect(sparks, findsNothing);
      expect(find.byKey(const ValueKey('skill-new-dot')), findsNothing);

      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();
      _setLevel(session, _skill, first.level);
      session.playerDataController.refresh();
      // the frame that sees the new level, the one the pop starts on (its
      // first tick reads 0), then one into it
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 100));

      expect(sparks, findsOneWidget);
      expect(find.byKey(const ValueKey('skill-new-dot')), findsOneWidget);

      await tester.pump(SkillTile.popDuration);
      expect(sparks, findsNothing);
      // the dot stays until the unlocks are looked at
      expect(find.byKey(const ValueKey('skill-new-dot')), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      session.dispose();
    });

    testWidgets('the Skills screen\'s grid ring carries the new dot too, '
        'until the unlocks are seen', (tester) async {
      registerCatalogIconResolvers();
      EnumImageProviderLookup.register<SkillId>(
        SkillController.imageProviderFor,
      );
      final factory = GameSessionFactory();
      final catalogs = factory.catalog1();
      final session = factory.create(
        save: factory.newGame(catalogs),
        catalogs: catalogs,
        vsync: const TestVSync(),
      );
      final levelUps = session.levelUpController;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<GameSession>.value(value: session),
            ChangeNotifierProvider<PlayerDataController>.value(
              value: session.playerDataController,
            ),
            ChangeNotifierProvider<LevelUpController>.value(value: levelUps),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: Center(child: SkillGridTile(id: _skill)),
            ),
          ),
        ),
      );
      await tester.pump();
      final dot = find.byKey(const ValueKey('skill-new-dot'));
      expect(dot, findsNothing);

      final first = _firstUnlock(_skill, session);
      _setLevel(session, _skill, first.level - 1);
      levelUps.rebaseline();
      _setLevel(session, _skill, first.level);
      session.playerDataController.refresh();
      await tester.pump();
      expect(dot, findsOneWidget);

      levelUps.markSkillSeen(_skill);
      await tester.pump();
      expect(dot, findsNothing);

      await tester.pumpWidget(const SizedBox());
      session.dispose();
    });
  });
}
