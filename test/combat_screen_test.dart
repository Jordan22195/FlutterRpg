import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/screens/explore_screen.dart';
import 'package:rpg/services/node_service.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/data/ObjectStack.dart';
import 'package:rpg/data/regen_details.dart';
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
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/stage_buff_icons.dart';
import 'package:rpg/widgets/stage_panel.dart';
import 'package:rpg/widgets/stance_button.dart';
import 'package:rpg/widgets/status_row.dart';
import 'support/explore_nodes.dart';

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
  // at its full rate, so the pool's cap sits well above a few chickens
  exploreNodeOf(
    zone,
    world,
    EntityId.CHICKEN,
    nodes: nodes,
    times: NodeService.discoveriesToFullRate.round(),
  );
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
  group('the empty-pool hint', () {
    RegenDetails d({int count = 0, Duration? period, double? progress}) =>
        RegenDetails(
          count: count,
          cap: 215,
          perMinute: 1,
          period: period,
          progress: progress,
        );

    test('says nothing while anything stands', () {
      expect(
        EmptyPoolHint.message(
          d(count: 1, period: const Duration(minutes: 1)),
          acting: false,
        ),
        isNull,
      );
    });

    test('waiting and idle read differently, both with the clock', () {
      final read = d(period: const Duration(minutes: 1), progress: 0.5);
      expect(
        EmptyPoolHint.message(read, acting: true),
        'Out of enemies. Waiting for the next, in 00:30.',
      );
      expect(
        EmptyPoolHint.message(read, acting: false),
        contains('Press Action to wait'),
      );
    });

    test('nothing feeding the pool points at travel or explore', () {
      expect(
        EmptyPoolHint.message(d(), acting: false),
        contains('Travel or explore'),
      );
      expect(EmptyPoolHint.regrowing(d()), isFalse);
      expect(
        EmptyPoolHint.regrowing(d(period: const Duration(minutes: 1))),
        isTrue,
      );
    });
  });

  group('the stage\'s count pill', () {
    final pill = find.byKey(const ValueKey('stage-count-regen'));
    String text(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(ValueKey(key))).data!;
    double barFill(WidgetTester tester) => tester
        .widget<FractionallySizedBox>(
          find.byKey(const ValueKey('stage-count-regen-bar')),
        )
        .widthFactor!;

    testWidgets('full: the count of its cap, and Full', (tester) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final cap = NodeService().capOfType(zone, EntityId.CHICKEN);
      chicken.count = cap;
      await tester.pump(const Duration(milliseconds: 300));

      expect(pill, findsOneWidget);
      expect(text(tester, 'stage-count-regen-count'), '$cap/$cap left');
      expect(text(tester, 'stage-count-regen-status'), 'Full');
      expect(barFill(tester), 1.0, reason: 'the bar stands filled while full');
      expect(tester.getSemantics(pill).label, '$cap of $cap left, full');
    });

    testWidgets('regrowing: the count of its cap, and when the next is due', (
      tester,
    ) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final nodes = NodeService();
      final cap = nodes.capOfType(zone, EntityId.CHICKEN);
      chicken.count = 8;
      final now = DateTime.now();
      nodes.settle(zone, now);
      final period = nodes.typePeriod(zone, EntityId.CHICKEN)!;
      zone.regenClocks[EntityId.CHICKEN] = now.subtract(period * 0.5);
      await tester.pump(const Duration(milliseconds: 300));

      expect(text(tester, 'stage-count-regen-count'), '8/$cap left');
      final status = text(tester, 'stage-count-regen-status');
      expect(status, startsWith('+1 in '));
      // half the period left, give or take the ticks since
      final left = (period * 0.5).inSeconds;
      final clock = status.substring('+1 in '.length).split(':');
      final shown = int.parse(clock[0]) * 60 + int.parse(clock[1]);
      expect(shown, inInclusiveRange(left - 1, left + 1));
      expect(barFill(tester), closeTo(0.5, 0.05));
      expect(
        tester.getSemantics(pill).label,
        startsWith('8 of $cap left, next one +1 in '),
      );
    });

    testWidgets('none standing: 0 of its cap, counting down to the next', (
      tester,
    ) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final nodes = NodeService();
      final cap = nodes.capOfType(zone, EntityId.CHICKEN);
      final now = DateTime.now();
      chicken.count = 0;
      zone.regenClocks[EntityId.CHICKEN] = now;
      nodes.settle(zone, now);
      await tester.pump(const Duration(milliseconds: 300));

      expect(text(tester, 'stage-count-regen-count'), '0/$cap left');
      expect(text(tester, 'stage-count-regen-status'), startsWith('+1 in '));
      expect(
        find.byKey(const ValueKey('encounter-regrowing')),
        findsNothing,
        reason: 'the wait lives on the pill, not in a row above the fight',
      );
    });

    testWidgets('none standing: a hint says when the next grows back', (
      tester,
    ) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final nodes = NodeService();
      final now = DateTime.now();
      chicken.count = 0;
      zone.regenClocks[EntityId.CHICKEN] = now;
      nodes.settle(zone, now);
      await tester.pump(const Duration(milliseconds: 300));

      final hint = find.byKey(const ValueKey('empty-pool-hint'));
      expect(hint, findsOneWidget);
      expect(tester.widget<Text>(hint).data, contains('Out of enemies'));
      expect(tester.widget<Text>(hint).data, contains('grows back in'));
    });

    testWidgets('none standing: Action stays live and starts the wait', (
      tester,
    ) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final now = DateTime.now();
      chicken.count = 0;
      zone.regenClocks[EntityId.CHICKEN] = now;
      NodeService().settle(zone, now);
      tester
          .element(find.byType(EncounterScreen))
          .read<ActionTimingController>()
          .stop();
      await tester.pump(const Duration(milliseconds: 300));

      final button = tester.widget<MomentumPrimaryButton>(
        find.byType(MomentumPrimaryButton).first,
      );
      expect(button.enabled, isTrue);
      button.startActionFunction();
      await tester.pump(const Duration(milliseconds: 300));
      expect(session.encounterController.isActingOnViewedEntity(), isTrue);
    });

    testWidgets('with stock the hint is gone', (tester) async {
      final (:session, :chicken) = await openChickenFight(tester);
      chicken.count = 3;
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('empty-pool-hint')), findsNothing);
    });

    testWidgets('sits inside the stage, clear of the sprite and the buffs', (
      tester,
    ) async {
      final (:session, :chicken) = await openChickenFight(tester);
      final zone = session.saveGameData.worldData.zones[ZoneId.TUTORIAL_FARM]!;
      final nodes = NodeService();
      // the widest it reads: a three-digit count and a running clock
      chicken.count = 8;
      final now = DateTime.now();
      nodes.settle(zone, now);
      zone.regenClocks[EntityId.CHICKEN] = now;
      session.playerDataController.setStance(Stance.offensive);
      await tester.pump(const Duration(milliseconds: 300));

      final stage = tester.getRect(find.byType(StagePanel));
      final box = tester.getRect(pill);
      expect(stage.contains(box.topLeft), isTrue);
      expect(stage.contains(box.bottomRight), isTrue);
      final sprite = tester.getRect(
        find
            .descendant(
              of: find.byType(StagePanel),
              // the creature's sprite, the stage's biggest icon
              matching: find.byWidgetPredicate(
                (w) => w is IconRenderer && w.size == 124,
              ),
            )
            .first,
      );
      expect(
        box.overlaps(sprite),
        isFalse,
        reason: 'pill $box, sprite $sprite',
      );
      final buffs = find.descendant(
        of: find.byType(StagePanel),
        matching: find.byType(StageBuffIcons),
      );
      if (buffs.evaluate().isNotEmpty) {
        expect(box.overlaps(tester.getRect(buffs)), isFalse);
      }
      expect(
        find.descendant(
          of: pill,
          matching: find.byIcon(Icons.info_outline_rounded),
        ),
        findsOneWidget,
        reason: 'the pill opens its details, and says so',
      );
    });
  });

  testWidgets('tapping the count pill opens the pool\'s regen details', (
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
    // the one lever the player holds over regen: exploring more
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('regen-details-tip')),
        matching: find.textContaining('Explore this zone'),
      ),
      findsOneWidget,
    );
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
    // (the panel is slivers on this screen; its body is what has a box)
    expect(
      tester
              .getBottomLeft(find.byKey(const ValueKey('encounter-info-body')))
              .dy -
          tester.getBottomLeft(find.byType(EntityInfoBody)).dy,
      32,
    );

    // and back goes back to the zone, under its open art again
    await tester.tap(find.byTooltip('Back to ${zoneId.definition.name}'));
    await settle(tester);
    expect(find.byType(EncounterScreen), findsNothing);
    expect(find.byType(ArtHeader), findsOneWidget);
  });

  testWidgets('the Loot/Skills/Info tabs pin to the top as the page scrolls', (
    tester,
  ) async {
    await openChickenFight(tester);
    expect(find.byType(EncounterScreen), findsOneWidget);

    final tabs = find.byKey(const ValueKey('encounter-info-tabs'));
    final scroll = find.byKey(const ValueKey('encounter-scroll'));
    expect(tabs, findsOneWidget);

    // the info page runs well past the screen: open it so there is a page
    // to scroll
    final infoTab = find.descendant(of: tabs, matching: find.text('Info'));
    await tester.ensureVisible(infoTab);
    await settle(tester);
    await tester.tap(infoTab);
    await settle(tester);

    // at rest the bar sits under the fight, not frosted
    // read fresh each time: a rebuild can hand the page a new scroll
    // position (keeping its offset)
    ScrollPosition pageOf() => tester
        .state<ScrollableState>(
          find.descendant(of: scroll, matching: find.byType(Scrollable)).first,
        )
        .position;
    pageOf().jumpTo(0);
    await settle(tester);
    final viewportTop = tester.getTopLeft(scroll).dy;
    final restingTop = tester.getTopLeft(tabs).dy;
    expect(restingTop, greaterThan(viewportTop + 100));
    expect(
      find.byKey(const ValueKey('encounter-info-tabs-pinned')),
      findsNothing,
    );
    expect(
      pageOf().maxScrollExtent,
      greaterThan(restingTop - viewportTop + 100),
      reason: 'the page must scroll well past the tabs for this to test them',
    );

    // scrolled all the way down, past where the bar sat
    final page = pageOf();
    page.jumpTo(page.maxScrollExtent);
    await settle(tester);
    expect(pageOf().pixels, greaterThan(restingTop - viewportTop + 100));

    // the bar still stands, pinned at the top of the scroll, frosted
    expect(tabs, findsOneWidget);
    expect(tester.getTopLeft(tabs).dy, moreOrLessEquals(viewportTop));
    expect(
      find.byKey(const ValueKey('encounter-info-tabs-pinned')),
      findsOneWidget,
    );
    for (final label in ['Loot', 'Skills', 'Info']) {
      expect(
        find.descendant(of: tabs, matching: find.text(label)).hitTestable(),
        findsOneWidget,
        reason: '$label is hidden',
      );
    }

    // and it still works from up there: Loot swaps the page back
    await tester.tap(find.descendant(of: tabs, matching: find.text('Loot')));
    await settle(tester);
    expect(find.byType(EntityInfoBody), findsNothing);
    expect(
      find.widgetWithText(EmptyState, 'No loot this session'),
      findsOneWidget,
    );
  });

  testWidgets('a monster, always common, stands on an unoutlined stage', (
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
    // the variant (once uncommon) stands in no zone's table, so it has no
    // node to be found by: it is put in the zone and its screen opened
    // directly
    final variant = EntityId.ROTWOOD_SCARECROW_1.build() as EncounterEntity;
    session.saveGameData.worldData.zones[zoneId]!.discoveredEntities.add(
      variant,
    );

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

    // monsters carry no rarity, so the stage gets no rarity outline
    expect(EntityId.ROTWOOD_SCARECROW_1.definition.rarity, Rarity.COMMON);
    expect(
      entityBorderColor(EntityId.ROTWOOD_SCARECROW_1.definition.rarity),
      isNull,
    );
    expect(tester.widget<StagePanel>(find.byType(StagePanel)).outline, isNull);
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
