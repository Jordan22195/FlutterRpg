import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/services/node_service.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/action_result.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'support/gathering_tools.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/map_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/theme/zone_palette.dart';
import 'package:rpg/widgets/action_dock.dart';
import 'package:rpg/widgets/art_header.dart';
import 'package:rpg/widgets/eat_food_button.dart';
import 'package:rpg/widgets/empty_state.dart';
import 'package:rpg/widgets/entity_info_dialog.dart';
import 'package:rpg/widgets/encounter_info_panel.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/stage_panel.dart';
import 'package:rpg/widgets/stance_button.dart';
import 'package:rpg/widgets/status_row.dart';

// The combat screen sits under its zone's art strip — always collapsed —
// with the creature on a stage, the two fighters' rows, the tabs, and the
// style switch riding in the dock with Stop, Start and Eat.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

/// The border the stage panel draws around the creature.
BorderSide stageBorder(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(StagePanel),
          matching: find.byType(Container),
        )
        .first,
  );
  return ((box.decoration! as BoxDecoration).border! as Border).top;
}

/// Boots the app and walks into a fight with a chicken in the starting
/// zone, the way a player would.
Future<({GameSession session, EncounterEntity chicken})> openChickenFight(
  WidgetTester tester,
) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
  );
  await settle(tester);

  // a chicken's node found in the starting zone: its farm pool is the
  // chicken the Farm section's card opens (design/EXPLORATION_NODES.md)
  const zoneId = ZoneId.TUTORIAL_FARM;
  final session = Provider.of<GameSession>(
    tester.element(find.byType(MapScreen)),
    listen: false,
  );
  final world = session.saveGameData.worldData;
  final zone = world.zones[zoneId]!;
  final nodes = NodeService();
  final coop = nodes
      .targets(zone, world, 999)
      .firstWhere((t) => t.entity == EntityId.CHICKEN);
  nodes.applyDamage(zone, world, coop, coop.maxHp, DateTime.now());
  // the find reveals the first entity; the rest of its bar the others
  for (var i = 1; i < NodeService.explorationsToFill(coop.node!); i++) {
    final s = nodes.nodeTarget(zone, coop.node!)!;
    nodes.applyDamage(zone, world, s, s.maxHp, DateTime.now());
  }
  final chicken = nodes.poolFor(zone, EntityId.CHICKEN)!;
  // a found node stands nothing on the spot: give the farm some standing
  chicken.count = 10;

  await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
  await settle(tester);
  await tester.tap(find.text('Enter'));
  await settle(tester);
  await tester.scrollUntilVisible(
    find.text(chicken.name),
    100,
    // the page's own scroll, not the horizontal chip row inside it
    scrollable: find
        .descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  // built isn't on screen: bring the row fully into the viewport
  await tester.ensureVisible(find.text(chicken.name));
  await settle(tester);
  await tester.tap(find.text(chicken.name));
  await settle(tester);
  return (session: session, chicken: chicken);
}

void main() {
  testWidgets('a farm pool\'s count is ringed by its next one regrowing', (
    tester,
  ) async {
    final (:session, :chicken) = await openChickenFight(tester);
    final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    final nodes = NodeService();

    // full: the count sits in its circle with no arc
    final ring = find.byKey(const ValueKey('stage-count-regen'));
    expect(ring, findsOneWidget);
    chicken.count = nodes.capOfType(zone, EntityId.CHICKEN);
    expect(
      session.encounterController.regenStatus()?.progress,
      isNull,
      reason: 'a pool at its cap has nothing regrowing',
    );

    // farm most of them: the next is regrowing, part way
    chicken.count = 8;
    final now = DateTime.now();
    nodes.settle(zone, now);
    final period = nodes.typePeriod(zone, EntityId.CHICKEN)!;
    zone.regenClocks[EntityId.CHICKEN] = now.subtract(period * 0.5);
    await tester.pump(const Duration(milliseconds: 300));
    final status = session.encounterController.regenStatus()!;
    expect(status.count, chicken.count);
    expect(status.progress, closeTo(0.5, 0.05));
    expect(
      find.descendant(of: ring, matching: find.text('${chicken.count}')),
      findsOneWidget,
    );
    expect(tester.getSemantics(ring).label, contains('percent grown'));
  });

  testWidgets('tapping the count ring opens the pool\'s regen details', (
    tester,
  ) async {
    final (:session, :chicken) = await openChickenFight(tester);
    final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
    final nodes = NodeService();
    chicken.count = 8;
    nodes.settle(zone, DateTime.now());

    await tester.tap(find.byKey(const ValueKey('stage-count-tap')));
    await settle(tester);
    expect(find.byKey(const ValueKey('regen-details-dialog')), findsOneWidget);

    final perMinute = nodes.typeRegenPerMinute(zone, EntityId.CHICKEN);
    final period = nodes.typePeriod(zone, EntityId.CHICKEN)!;
    final cap = nodes.capOfType(zone, EntityId.CHICKEN);
    String value(String label) =>
        tester.widget<Text>(find.byKey(ValueKey('regen-details-$label'))).data!;
    expect(
      value('Spawn rate'),
      '${perMinute >= 10 ? perMinute.toStringAsFixed(1) : perMinute.toStringAsFixed(2)} / min',
    );
    final secs = period.inMicroseconds / 1e6;
    expect(
      value('Spawn time'),
      secs >= 100 ? '${secs.round()}s' : '${secs.toStringAsFixed(1)}s',
    );
    expect(value('Entities'), '${chicken.count} / $cap');
  });

  testWidgets('the action interval stands still while none are alive', (
    tester,
  ) async {
    final (:session, :chicken) = await openChickenFight(tester);
    final world = session.saveGameData.worldData;
    final zone = world.zones[ZoneId.TUTORIAL_FARM]!;
    final nodes = NodeService();
    final timing = session.saveGameData.actionTimingData;
    expect(
      session.encounterController.startEncounterActionFor(chicken),
      isTrue,
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(timing.actionProgressPercentComplete, greaterThan(0));

    // none left, and the next a long way off
    final now = DateTime.now();
    chicken.count = 0;
    zone.regenClocks[EntityId.CHICKEN] = now;
    nodes.settle(zone, now);
    await tester.pump(const Duration(milliseconds: 16));
    final held = timing.actionProgressPercentComplete;
    final swings = session.encounterController.entityAttackSequence;
    final hp = session.saveGameData.playerData.hitpoints;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(timing.running, isTrue, reason: 'the fight waits, not stops');
    expect(timing.actionProgressPercentComplete, held);
    expect(session.encounterController.entityAttackSequence, swings);
    expect(session.saveGameData.playerData.hitpoints, hp);

    // one grows back: the interval moves on from where it stood
    zone.regenClocks[EntityId.CHICKEN] = now.subtract(
      nodes.typePeriod(zone, EntityId.CHICKEN)!,
    );
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(chicken.count, greaterThan(0));
    expect(timing.actionProgressPercentComplete, isNot(held));
    session.actionTimingController.stop();
  });

  testWidgets('a boosted stat is tinted part way up and held full', (
    tester,
  ) async {
    final (:session, chicken: _) = await openChickenFight(tester);
    expect(find.byType(EncounterScreen), findsOneWidget);

    Text chipText(SkillId skill) => tester.widget<Text>(
      find.descendant(
        of: find.byKey(ValueKey('playerStat-${skill.name}')),
        matching: find.byType(Text),
      ),
    );

    final player = session.saveGameData.playerData;
    session.playerDataController.debugSetSkillLevel(SkillId.STRENGTH, 40);
    session.playerDataController.setStance(Stance.offensive);
    await settle(tester);

    final palette = ZonePalette.meadow;
    final colors = GameColors.standard;

    // standing still with the bar empty: plain, like defence beside it
    expect(chipText(SkillId.ATTACK).style!.color, palette.text);
    expect(chipText(SkillId.DEFENCE).style!.color, palette.text);
    final resting = int.parse(chipText(SkillId.ATTACK).data!);

    // part way up the bar
    player.boostFill = 0.5;
    session.actionTimingController.notifyListeners();
    await tester.pump();
    expect(chipText(SkillId.ATTACK).style!.color, colors.boostPartial);
    expect(int.parse(chipText(SkillId.ATTACK).data!), greaterThan(resting));
    // defence is not what the offensive stance lends to
    expect(chipText(SkillId.DEFENCE).style!.color, palette.text);

    // held full
    player.boostFill = 1.0;
    session.actionTimingController.notifyListeners();
    await tester.pump();
    expect(chipText(SkillId.ATTACK).style!.color, colors.boostFull);

    // and plain again once the bar drains
    player.boostFill = 0.0;
    session.actionTimingController.notifyListeners();
    await tester.pump();
    expect(chipText(SkillId.ATTACK).style!.color, palette.text);
    expect(int.parse(chipText(SkillId.ATTACK).data!), resting);
  });

  testWidgets('a fight in the meadow wears the Hearth layout', (tester) async {
    const zoneId = ZoneId.TUTORIAL_FARM;
    final (:session, :chicken) = await openChickenFight(tester);

    expect(find.byType(EncounterScreen), findsOneWidget);

    // the shell's app bar steps aside for the collapsed art strip, which
    // carries the status row, the creature's name, its zone and its level
    expect(find.byType(AppBar), findsNothing);
    final header = tester.widget<ArtHeader>(find.byType(ArtHeader));
    expect(header.collapse, 1);
    expect(header.title, chicken.name);
    expect(header.subtitle, zoneId.definition.name);
    expect(header.backLabel, 'Back to ${zoneId.definition.name}');
    expect(
      find.descendant(
        of: find.byType(ArtHeader),
        matching: find.byType(StatusRow),
      ),
      findsOneWidget,
    );
    final level = (chicken as CombatEntity).level;
    expect(find.text('Lv $level'), findsOneWidget);

    // the creature stands on a combat-tinted stage, with how many are left
    // as a bare number in the corner
    final stage = tester.widget<StagePanel>(find.byType(StagePanel));
    // the tint is the palette's own card, in whatever palette the stage
    // is drawn in
    final stagePalette = Theme.of(
      tester.element(find.byType(StagePanel)),
    ).extension<ZonePalette>()!;
    expect(stage.tint, stagePalette.combatTint);
    expect(find.byType(StageCountPill), findsOneWidget);
    // a common creature keeps the tint's own 1px border
    expect(stage.outline, isNull);
    expect(stageBorder(tester).width, 1);
    // and nothing under its feet: no shadow disc drawn on the stage
    expect(
      find.descendant(
        of: find.byType(StagePanel),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Container &&
              w.decoration is BoxDecoration &&
              (w.decoration! as BoxDecoration).borderRadius ==
                  const BorderRadius.all(Radius.elliptical(75, 11)),
        ),
      ),
      findsNothing,
    );

    // both hp bars are the hp colour, on the track — the glass one, since
    // the screen's panels lie over the zone's art
    final hpBars = tester
        .widgetList<FillBar>(find.byType(FillBar))
        .where((bar) => bar.height == 22)
        .toList();
    expect(hpBars, hasLength(2));
    for (final bar in hpBars) {
      expect(bar.foregroundColor, GameColors.standard.hp);
      expect(bar.backgroundColor, ZonePalette.meadow.glass().track);
    }
    expect(find.text('Enemy'), findsOneWidget);
    expect(find.text('Player'), findsOneWidget);

    // the tabs, opening on an empty loot list. there is no buffs tab
    expect(find.text('Loot'), findsOneWidget);
    expect(find.text('Skills'), findsWidgets);
    expect(find.textContaining('Buffs'), findsNothing);
    expect(find.text('Info'), findsOneWidget);
    expect(
      find.widgetWithText(EmptyState, 'No loot this session'),
      findsOneWidget,
    );

    // the style switch rides in the dock, above Stop, Start and Eat
    final dock = find.byType(ActionDock);
    expect(
      find.descendant(of: dock, matching: find.byType(StanceButton)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dock, matching: find.byType(EatFoodButton)),
      findsOneWidget,
    );
    expect(
      tester.getSize(find.byType(EatFoodButton)).width,
      greaterThanOrEqualTo(92),
    );

    // an empty loot tab fits the screen with nothing under it, so a drag
    // springs back to rest rather than leaving the page scrolled. at this
    // height the page only just fits: padding left under the tabs would tip
    // it into scrolling
    tester.view.physicalSize = const Size(390, 780);
    await settle(tester);
    final page = tester
        .state<ScrollableState>(
          find
              .descendant(
                of: find.byType(EncounterScreen),
                matching: find.byType(Scrollable),
              )
              .first,
        )
        .position;
    expect(page.maxScrollExtent, 0);
    tester.view.physicalSize = const Size(390, 844);
    await settle(tester);

    // the entity's info page runs past the screen, so it keeps room under it for the
    // dock's fade to fall on
    final infoTab = find.descendant(
      of: find.byType(EncounterInfoPanel),
      matching: find.text('Info'),
    );
    await tester.ensureVisible(infoTab);
    await settle(tester);
    await tester.tap(infoTab);
    await settle(tester);
    expect(
      tester.getBottomLeft(find.byType(EncounterInfoPanel)).dy -
          tester.getBottomLeft(find.byType(EntityInfoBody)).dy,
      32,
    );

    // and back goes back to the zone, under its open art again
    await tester.tap(find.byTooltip('Back to ${zoneId.definition.name}'));
    await settle(tester);
    expect(find.byType(EncounterScreen), findsNothing);
    expect(find.byType(ArtHeader), findsOneWidget);
  });

  testWidgets('a rare creature stands on a stage outlined in its rarity', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    const zoneId = ZoneId.TUTORIAL_FARM;
    final session = Provider.of<GameSession>(
      tester.element(find.byType(MapScreen)),
      listen: false,
    );
    // the rare variant stands in no zone's table, so it has no node to be
    // found by: it is put in the zone and its screen opened directly
    final rare = EntityId.ROTWOOD_SCARECROW_1.build() as EncounterEntity;
    session.saveGameData.worldData.zones[zoneId]!.discoveredEntities.add(rare);

    await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
    await settle(tester);
    await tester.tap(find.text('Enter'));
    await settle(tester);
    session.worldController.navigateToEntity(
      EntityId.ROTWOOD_SCARECROW_1,
      tester.element(find.byType(ExploreScreen)),
    );
    await settle(tester);
    expect(find.byType(EncounterScreen), findsOneWidget);

    final rarity = entityBorderColor(
      EntityId.ROTWOOD_SCARECROW_1.definition.rarity,
    );
    expect(rarity, isNotNull);
    expect(tester.widget<StagePanel>(find.byType(StagePanel)).outline, rarity);
    final side = stageBorder(tester);
    expect(side.color, rarity);
    expect(side.width, 2);
  });

  testWidgets('a cast flashes its catches with the fish caught', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    const zoneId = ZoneId.TUTORIAL_FARM;
    final session = Provider.of<GameSession>(
      tester.element(find.byType(MapScreen)),
      listen: false,
    );
    equipGatheringTools(session.saveGameData);
    final pond =
        session.saveGameData.worldData.zones[zoneId]!.permanentEntities
                .firstWhere((e) => e.id == EntityId.TRANQUIL_POND)
            as EncounterEntity;

    await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
    await settle(tester);
    await tester.tap(find.text('Enter'));
    await settle(tester);
    await tester.scrollUntilVisible(
      find.text(pond.name),
      100,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.ensureVisible(find.text(pond.name));
    await settle(tester);
    await tester.tap(find.text(pond.name));
    await settle(tester);
    expect(find.byType(EncounterScreen), findsOneWidget);

    final controller = session.encounterController;
    expect(controller.startEncounterActionFor(pond), isTrue);

    void land(int catches, {required bool maxHit}) {
      controller.latestActionResult = EncounterActionResult()
        ..damageDone = catches * 10
        ..catches = catches
        ..maxHit = maxHit
        ..items.add(ObjectStack(id: ItemId.CARP, count: catches));
      controller.actionSequence++;
      controller.notifyListeners();
    }

    Finder chip() => find.byKey(const ValueKey('catch-chip'));
    Text count() => tester.widget<Text>(
      find.descendant(of: chip(), matching: find.byType(Text)),
    );

    land(2, maxHit: false);
    await tester.pump();
    expect(chip(), findsOneWidget);
    expect(count().data, '2');
    // the fish it caught, not the spot it came out of
    // generic over its id's enum, so matched by predicate, not by type
    final icon = tester.widget<IconRenderer>(
      find.descendant(
        of: chip(),
        matching: find.byWidgetPredicate((w) => w is IconRenderer),
      ),
    );
    expect(icon.id, ItemId.CARP);
    expect(count().style!.color, isNot(GameColors.standard.maxHit));

    land(3, maxHit: true);
    await tester.pump();
    expect(count().data, '3');
    expect(count().style!.color, GameColors.standard.maxHit);

    // it shows at full strength straight away, and only fades on the way
    // out
    double opacity() => tester
        .widget<FadeTransition>(
          find.descendant(of: chip(), matching: find.byType(FadeTransition)),
        )
        .opacity
        .value;
    const hold = CombatScreenState.catchChipHold;
    const step = Duration(milliseconds: 100);
    expect(opacity(), 1.0);
    // still full strength just short of the hold — past where a damage
    // number's whole fade would already be over
    await tester.pump(hold - step);
    expect(opacity(), 1.0);
    // past the hold, then through the fade
    await tester.pump(step * 2);
    await tester.pump(step * 3);
    expect(opacity(), inExclusiveRange(0.0, 1.0));
    await tester.pump(const Duration(seconds: 1));
    expect(opacity(), 0.0);

    // a cast that lands during the last one's hold shows at full strength
    // for a hold of its own, not the remainder of the last one's
    land(1, maxHit: false);
    await tester.pump();
    await tester.pump(hold - step * 2);
    land(2, maxHit: false);
    await tester.pump();
    await tester.pump(hold - step * 2);
    expect(count().data, '2');
    expect(opacity(), 1.0);
    await tester.pump(const Duration(seconds: 3));

    session.actionTimingController.stop();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('hits land clear of the hp bars: dealt beside the creature, '
      'taken under the player\'s label', (tester) async {
    final (:session, chicken: _) = await openChickenFight(tester);
    // feedback belongs to a fight that is running
    session.encounterController.startEncounterAction();
    await settle(tester);

    final hit = find.byKey(const ValueKey('hit-number'));
    final taken = find.byKey(const ValueKey('damage-taken'));
    // the hit you deal stands on the stage, beside the creature
    expect(
      find.descendant(of: find.byType(StagePanel), matching: hit),
      findsOneWidget,
    );
    expect(taken, findsOneWidget);

    // coloured by how the last swing rolled against its range
    final result = session.encounterController.latestActionResult;
    final shown = tester.widget<Text>(
      find.descendant(of: hit, matching: find.byType(Text)),
    );
    expect(shown.style!.color, switch (HitTier.of(
      result.damageDone,
      maxRoll: result.maxRoll,
      maxHit: result.maxHit,
    )) {
      HitTier.miss => GameColors.hitMiss,
      HitTier.low => GameColors.hitLow,
      HitTier.high => GameColors.hitHigh,
      HitTier.max => GameColors.hitMax,
    });

    // and neither sits on a bar: the hit is above both, the damage taken
    // is left of where every bar starts
    final bars = tester
        .widgetList<FillBar>(find.byType(FillBar))
        .where((bar) => bar.height == 22)
        .map((bar) => tester.getRect(find.byWidget(bar)))
        .toList();
    expect(bars, hasLength(2));
    for (final bar in bars) {
      expect(tester.getRect(hit).overlaps(bar), isFalse);
      expect(tester.getRect(taken).right, lessThanOrEqualTo(bar.left));
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
