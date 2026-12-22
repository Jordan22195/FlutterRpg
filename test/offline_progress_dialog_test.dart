import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/data/offline_progress_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/offline_progress_dialog.dart';
import 'support/gathering_tools.dart';

// Coming back to a running action: the first frame settles the time away and
// the shell reports it, whichever screen the app was closed on.
//
// Fixed pumps instead of pumpAndSettle, as everywhere else in the widget
// tests: BuffController's periodic timer never settles.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

// the rollout runs for several seconds: Skip jumps it to the end, after
// which the button reads Continue
Future<void> finishRollout(WidgetTester tester) async {
  final skip = find.widgetWithText(FilledButton, 'Skip');
  if (skip.evaluate().isNotEmpty) {
    await tester.tap(skip);
    await tester.pump();
  }
}

String withCommas(int n) {
  final s = n.toString();
  final out = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) out.write(',');
    out.write(s[i]);
  }
  return out.toString();
}

Map<String, dynamic> toRawSave(SaveGameData save) {
  return jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>;
}

// a save force-closed mid-explore, [away] ago
Map<String, dynamic> savedMidExplore(Duration away) {
  final factory = GameSessionFactory();
  final catalogs = factory.catalog1();
  final save = withGatheringTools(factory.newGame(catalogs));
  final session = factory.create(
    save: save,
    catalogs: catalogs,
    vsync: const TestVSync(),
  );

  session.worldController.startExplore();
  // starting stamps the clock, so the gap is opened after it
  save.playerData.lastActionTime = DateTime.now().subtract(away);

  final raw = toRawSave(save);
  session.actionTimingController.stop();
  session.dispose();
  return raw;
}

// a save force-closed mid-fight, [away] ago: a tree in the starting zone
// with the woodcutting encounter bound to it
Map<String, dynamic> savedMidEncounter(Duration away) {
  final factory = GameSessionFactory();
  final catalogs = factory.catalog1();
  final save = withGatheringTools(factory.newGame(catalogs));
  final session = factory.create(
    save: save,
    catalogs: catalogs,
    vsync: const TestVSync(),
  );

  final tree = EntityId.TREE.build() as EncounterEntity;
  save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities.add(
    tree,
  );
  session.encounterController.startEncounterActionFor(tree);
  save.playerData.lastActionTime = DateTime.now().subtract(away);

  final raw = toRawSave(save);
  session.actionTimingController.stop();
  session.dispose();
  return raw;
}

// a save force-closed mid-fight against something that fights back, [away]
// ago: a flock of chickens, and no food to see the player through them
Map<String, dynamic> savedMidCombat(Duration away) {
  final factory = GameSessionFactory();
  final catalogs = factory.catalog1();
  final save = withGatheringTools(factory.newGame(catalogs));
  final session = factory.create(
    save: save,
    catalogs: catalogs,
    vsync: const TestVSync(),
  );

  final chicken = EntityId.CHICKEN.build() as EncounterEntity;
  chicken.count = 1000;
  save.worldData.zones[save.playerData.currentZoneId]!.discoveredEntities.add(
    chicken,
  );
  session.encounterController.startEncounterActionFor(chicken);
  save.playerData.lastActionTime = DateTime.now().subtract(away);

  final raw = toRawSave(save);
  session.actionTimingController.stop();
  session.dispose();
  return raw;
}

void main() {
  testWidgets('coming back to a running explore reports what it earned', (
    tester,
  ) async {
    final raw = savedMidExplore(const Duration(minutes: 5));

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.text('While you were away'), findsOneWidget);
    // five minutes at the interval a fresh player explores at - the bench
    // default, divided by the fast stance's speed curve
    final service = ActionTimingService();
    final interval = service.getCurrentActionDuration(
      ActionTimingData()
        ..maxInterval = service.maxIntervalFor(
          equippedInterval: null,
          speedStance: true,
          speedStat: 1,
        ),
    );
    final explores =
        const Duration(minutes: 5).inMicroseconds ~/ interval.inMicroseconds;
    // the clock keeps running while the app loads, so the settle can see a
    // little more than five minutes: one explore over, at most
    await finishRollout(tester);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            ((w.data ?? '').contains(' $explores actions') ||
                (w.data ?? '').contains(' ${explores + 1} actions')),
      ),
      findsOneWidget,
    );
    expect(find.text('Exploration'), findsOneWidget);
    // what the walk turned up: the meadow's entities, counted
    expect(find.text('ACTIVITY'), findsOneWidget);
    expect(find.text('Found'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('coming back to a running encounter reports its kills', (
    tester,
  ) async {
    final raw = savedMidEncounter(const Duration(minutes: 5));

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    expect(find.text('While you were away'), findsOneWidget);
    // what it felled: tiles of its own under Activity
    expect(find.text('ACTIVITY'), findsOneWidget);
    expect(find.text('Defeated'), findsOneWidget);
    expect(find.text('Woodcutting'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('dying while away is reported once, not twice', (tester) async {
    final raw = savedMidCombat(const Duration(hours: 1));

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    // one modal, and it says what happened
    expect(find.text('While you were away'), findsOneWidget);
    expect(find.textContaining('Died to a Chicken'), findsOneWidget);
    // the shell's own bare death dialog stands down for it
    expect(find.text('You died'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the report is dismissed for good', (tester) async {
    final raw = savedMidExplore(const Duration(minutes: 5));

    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);
    expect(find.text('While you were away'), findsOneWidget);

    // the button skips the rollout first, then closes
    await finishRollout(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await settle(tester);

    expect(find.text('While you were away'), findsNothing);

    // the loop is still running, and its frames must not raise it again
    await settle(tester);
    await settle(tester);
    expect(find.text('While you were away'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('going away again with the report up adds to it', (tester) async {
    // back after a minute: the report goes up
    final raw = savedMidExplore(const Duration(minutes: 1));
    await tester.pumpWidget(
      MyApp(rawSave: raw, fileManagerService: FileManagerService()),
    );
    await settle(tester);
    expect(find.text('While you were away'), findsOneWidget);
    expect(find.textContaining('1m away'), findsOneWidget);

    // and away again for two hours without reading it: the app is suspended
    // with the dialog up, and the first frame back sees the gap
    final session = Provider.of<GameSession>(
      tester.element(find.text('While you were away')),
      listen: false,
    );
    final timing = session.actionTimingController;
    final first = timing.pendingOfflineReport!;
    final firstActions = first.actionCount;
    session.saveGameData.playerData.lastActionTime = DateTime.now().subtract(
      const Duration(hours: 2),
    );
    await settle(tester);

    // one dialog, saying both: the minute and the two hours after it
    expect(find.text('While you were away'), findsOneWidget);
    expect(identical(timing.pendingOfflineReport, first), isTrue);
    expect(first.timeAway, greaterThan(const Duration(hours: 2)));
    expect(first.actionCount, greaterThan(firstActions));
    expect(find.textContaining('2h 1m away'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^1m away')), findsNothing);
    await finishRollout(tester);
    expect(
      find.textContaining('${withCommas(first.actionCount)} actions'),
      findsOneWidget,
    );

    // closing it closes the lot: nothing left behind to raise again
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await settle(tester);
    expect(find.text('While you were away'), findsNothing);
    expect(timing.pendingOfflineReport, isNull);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('potions drunk while away are listed under Spent', (tester) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: withGatheringTools(factory.newGame(catalogs)),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    final report = OfflineProgressReport()
      ..timeAway = const Duration(minutes: 5)
      ..potionsUsed = {ItemId.MINOR_SPEED_POTION: 3};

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
              child: OfflineProgressBody(report: report),
            ),
          ),
        ),
      ),
    );
    await settle(tester);

    expect(find.text('SPENT'), findsOneWidget);
    expect(find.text('Potions'), findsOneWidget);
    expect(find.text('−3'), findsOneWidget);
    session.dispose();
  });

  testWidgets('xp gained plays back on the skill ring, levelling it up', (
    tester,
  ) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: withGatheringTools(factory.newGame(catalogs)),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    // the settle pays the xp in before the dialog opens: two levels' worth
    final player = session.playerDataController;
    final startLevel = player.getSkillLevel(SkillId.WOODCUTTING);
    final startXp = player.getSkillXp(SkillId.WOODCUTTING);
    player.debugSetSkillLevel(SkillId.WOODCUTTING, startLevel + 2);
    final gained = player.getSkillXp(SkillId.WOODCUTTING) - startXp;

    final report = OfflineProgressReport()
      ..timeAway = const Duration(minutes: 5)
      ..xp = {SkillId.WOODCUTTING: gained};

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
              child: OfflineProgressBody(report: report),
            ),
          ),
        ),
      ),
    );

    // the ring opens where the skill stood before the player left
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('$startLevel'), findsOneWidget);
    expect(find.text('Level up!'), findsNothing);
    expect(find.text('+2 levels'), findsNothing);

    // then fills by the xp, ticking the level over as it goes
    await settle(tester);
    await settle(tester);
    await settle(tester);
    await settle(tester);
    expect(find.text('+${gained.round()} xp'), findsOneWidget);
    expect(find.text('${startLevel + 2}'), findsOneWidget);
    expect(find.text('+2 levels'), findsOneWidget);

    session.dispose();
  });
}
