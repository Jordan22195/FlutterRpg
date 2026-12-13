import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/screens/entity_opener.dart';
import 'package:rpg/data/ui_state.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/main.dart';
import 'package:rpg/screens/dungeon_screen.dart';
import 'package:rpg/screens/encounter_screen.dart';
import 'package:rpg/screens/map_screen.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/art_header.dart';
import 'package:rpg/widgets/boss_arena.dart';
import 'package:rpg/widgets/chest_loot_dialog.dart';
import 'package:rpg/widgets/encounter_info_panel.dart';
import 'package:rpg/widgets/floor_clear_panel.dart';
import 'package:rpg/widgets/place_tile.dart';
import 'package:rpg/widgets/primary_button.dart';
import 'package:rpg/widgets/discovery_tile.dart';
import 'package:rpg/widgets/dungeon_floor_card.dart';
import 'package:rpg/widgets/dungeon_floor_track.dart';
import 'package:rpg/widgets/eat_food_button.dart';
import 'package:rpg/widgets/stance_button.dart';
import 'package:rpg/widgets/stage_panel.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/widgets/fill_bar.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/sprite_frame.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/theme/zone_palette.dart';

// Fixed pumps (the app has periodic timers that never settle).
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

GameSession sessionOf(WidgetTester tester, {Finder? at}) =>
    Provider.of<GameSession>(
      tester.element(at ?? find.byType(MapScreen, skipOffstage: false)),
      listen: false,
    );

void makeStrong(GameSession session) {
  for (final id in [SkillId.ATTACK, SkillId.DEFENCE, SkillId.HITPOINTS]) {
    final s = session.saveGameData.playerData.skillData[id]!;
    s.xp = s.xpTable[99];
  }
  session.saveGameData.playerData.hitpoints = session.playerDataService
      .getStatTotals(session.saveGameData.playerData)[SkillId.HITPOINTS]!;
}

// the floor list is taller than the test surface
Future<void> scrollList(WidgetTester tester, double dy) async {
  await tester.drag(find.byType(CustomScrollView).last, Offset(0, dy));
  await settle(tester);
}

// a floor's card, found by its name
Finder floorCard(String name) =>
    find.ancestor(of: find.text(name), matching: find.byType(DungeonFloorCard));

// a floor other than the current one is a row until it is tapped open
Future<void> openFloor(WidgetTester tester, String name) async {
  await tester.ensureVisible(find.text(name));
  await settle(tester);
  await tester.tap(find.text(name));
  await settle(tester);
}

// the open floor's big button is what enters it
Future<void> tapFloorButton(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await settle(tester);
  await tester.tap(find.text(label));
  await settle(tester);
}

// as tall as the default surface is wide, plus its old height
void tallSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 800 + 600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

// boots the app straight onto a dungeon's floor list, which is the only
// cheap way to reach the zone dungeons — their entrances are found by
// exploring
Future<void> openDungeonFromSave(WidgetTester tester, DungeonId id) async {
  final factory = GameSessionFactory();
  final save = factory.newGame(factory.catalog1());
  save.uiState.tab = ShellTab.action;
  save.uiState.actionTarget = 'dungeon:${id.name}';
  // the open header is the art's square, as tall as the screen is wide:
  // a tall surface leaves the floors as much room as a phone does
  tallSurface(tester);

  await tester.pumpWidget(
    MyApp(
      rawSave: jsonDecode(jsonEncode(save.toJson())) as Map<String, dynamic>,
      fileManagerService: FileManagerService(),
    ),
  );
  await settle(tester);
}

// the lair is off the map for now, so it is opened on the Action tab as
// the map's detail pane's Enter would
Future<void> openLair(WidgetTester tester) async {
  tallSurface(tester);
  tester
      .element(find.byType(MapScreen, skipOffstage: false))
      .read<EntityOpener>()
      .openDungeon(DungeonId.GOBLIN_QUEEN_LAIR);
  await settle(tester);
}

void main() {
  testWidgets('a dungeon with art opens on it', (tester) async {
    final art = DungeonId.WOLF_DEN.iconAsset;
    // the art is real io, so it loads outside the fake clock — and before
    // the screen mounts, so the header finds it ready
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () =>
          precacheImage(AssetImage(art), tester.element(find.byType(SizedBox))),
    );

    await openDungeonFromSave(tester, DungeonId.WOLF_DEN);

    final header = find.byType(ArtHeader);
    expect(tester.widget<ArtHeader>(header).artAsset, art);
    // open, the header is the art's whole square, the screen's full width
    expect(
      tester.getSize(header).height,
      tester.getSize(find.byType(DungeonScreen)).width,
    );
    // the art stands behind the list as the zone screen's backdrop
    expect(find.byKey(const ValueKey('zone-backdrop')), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a floor\'s boss gets the boss row, and only the boss', (
    tester,
  ) async {
    await openDungeonFromSave(tester, DungeonId.WOLF_DEN);

    // nothing cleared yet, so the first floor is the open one
    final card = floorCard('Cave Entrance');
    expect(tester.widget<DungeonFloorCard>(card).expanded, isTrue);
    final bosses = find.descendant(of: card, matching: find.byType(BossRow));
    expect(bosses, findsOneWidget);
    expect(tester.widget<BossRow>(bosses).entity.id, EntityId.CAVE_BEAR);
    expect(
      find.descendant(of: bosses, matching: find.text('BOSS')),
      findsOneWidget,
    );
    // marked by a gold frame and a gold label, not the red pill
    expect(
      find.descendant(of: bosses, matching: find.byType(BossRibbon)),
      findsNothing,
    );
    final frame = find.descendant(
      of: bosses,
      matching: find.byType(SpriteFrame),
    );
    expect(tester.widget<SpriteFrame>(frame).isBoss, isTrue);
    final gold =
        tester
                .widget<Container>(
                  find
                      .descendant(of: frame, matching: find.byType(Container))
                      .first,
                )
                .decoration!
            as BoxDecoration;
    expect((gold.border! as Border).top.color, GameColors.bossFrame);
    expect((gold.border! as Border).top.width, 2);
    expect(
      tester
          .widget<Text>(
            find.descendant(of: bosses, matching: find.text('BOSS')),
          )
          .style!
          .color,
      GameColors.bossLabel,
    );
    expect(
      tester.getSemantics(bosses),
      containsSemantics(
        label:
            'Cave Bear, boss, level ${(EntityId.CAVE_BEAR.build() as CombatEntity).level}',
        isButton: true,
        hasTapAction: true,
      ),
    );

    // the queue in front of it draws as ordinary tiles in the grid
    final tiles = tester
        .widgetList<DiscoveryTile>(
          find.descendant(of: card, matching: find.byType(DiscoveryTile)),
        )
        .toList();
    expect(tiles.map((t) => t.entity.id), [
      EntityId.GOBLIN_UNCOMMON,
      EntityId.GOBLIN_RARE,
    ]);
    expect(tiles.map((t) => t.boss), [false, false]);
    expect(find.text('FLOOR 1 · 2 + BOSS'), findsOneWidget);
    expect(find.text('Enter Floor 1'), findsOneWidget);

    // the floors behind it are rows until they are opened
    final second = floorCard('Deep Lair');
    expect(tester.widget<DungeonFloorCard>(second).expanded, isFalse);
    expect(
      find.descendant(of: second, matching: find.byType(DiscoveryTile)),
      findsNothing,
    );
    await openFloor(tester, 'Deep Lair');
    expect(tester.widget<DungeonFloorCard>(second).expanded, isTrue);
    expect(
      find.descendant(of: second, matching: find.byType(DiscoveryTile)),
      findsWidgets,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the loop selector switches the dungeon\'s loop mode', (
    tester,
  ) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    final progress = session.saveGameData.dungeonProgress;

    expect(find.text('Loop floor'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(progress.loopsDungeon(DungeonId.SPIDER_DEN), isFalse);

    await tester.tap(find.text('Loop dungeon'));
    await settle(tester);
    expect(progress.loopsDungeon(DungeonId.SPIDER_DEN), isTrue);

    await tester.tap(find.text('Loop floor'));
    await settle(tester);
    expect(progress.loopsDungeon(DungeonId.SPIDER_DEN), isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('reset asks first, then relocks the floors below the first', (
    tester,
  ) async {
    const id = DungeonId.SPIDER_DEN;
    await openDungeonFromSave(tester, id);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    final progress = session.saveGameData.dungeonProgress;

    // nothing to lose yet: no question asked
    await tester.tap(find.text('Reset'));
    await settle(tester);
    expect(find.text('Reset to Floor 1?'), findsNothing);

    progress.recordRun(id, 0);
    session.dungeonController.refresh();
    await settle(tester);
    expect(find.text('Floor 2 of 3'), findsOneWidget);

    // cancelling keeps the run
    await tester.tap(find.text('Reset'));
    await settle(tester);
    expect(find.text('Reset to Floor 1?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(progress.hasCleared(id, 0), isTrue);

    await tester.tap(find.text('Reset'));
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await settle(tester);
    expect(progress.hasCleared(id, 0), isFalse);
    expect(progress.runsFor(id, 0), 1);
    expect(find.text('Floor 1 of 3'), findsOneWidget);
    expect(find.text('Complete Webbed Thicket to unlock'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the chest card counts the run and claims what waits', (
    tester,
  ) async {
    const id = DungeonId.SPIDER_DEN;
    await openDungeonFromSave(tester, id);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    final progress = session.saveGameData.dungeonProgress;

    await tester.ensureVisible(find.text('Spider Den Chest'));
    await settle(tester);
    expect(find.text('0 / 3'), findsOneWidget);
    expect(find.text('Clear all 3 floors in one run'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Claim ')), findsNothing);

    progress.recordRun(id, 0);
    session.dungeonController.refresh();
    await settle(tester);
    expect(find.text('1 / 3'), findsOneWidget);

    // two runs' chests waiting
    progress.earnChest(id);
    progress.resetRun(id);
    progress.earnChest(id);
    session.dungeonController.refresh();
    await settle(tester);
    expect(find.text('×2'), findsOneWidget);

    await tapFloorButton(tester, 'Claim 2 chests');
    // the dialog waits for a choice; nothing is opened yet
    expect(find.text('2 unopened'), findsOneWidget);
    expect(find.text('Open 1 chest'), findsOneWidget);
    expect(progress.chestsWaiting(id), 2);

    await tester.tap(find.text('Open 1 chest'));
    await tester.pump();
    expect(progress.chestsWaiting(id), 1);
    expect(find.text('Opening 1 chest'), findsOneWidget);
    await tester.pump(ChestLootDialog.openingTime + const Duration(seconds: 1));
    expect(find.text('1 CHEST OPENED'), findsOneWidget);
    // each item names its rarity, and its count has run up to the total
    expect(
      find.textContaining(RegExp(r'^(COMMON|UNCOMMON|RARE|EPIC|LEGENDARY)$')),
      findsWidgets,
    );
    await tester.pump(const Duration(seconds: 4));
    expect(find.textContaining(RegExp(r'^×\d')), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byWidgetPredicate((w) => w is ItemStackTile),
      ),
      findsWidgets,
    );

    // Skip jumps the animation to the results
    await tester.tap(find.text('Open more'));
    await tester.pump();
    await tester.tap(find.text('Open 1 chest'));
    await tester.pump();
    await tester.tap(find.text('Skip'));
    await tester.pump(const Duration(seconds: 1));
    expect(progress.chestsWaiting(id), 0);
    expect(find.text('Open more'), findsNothing);
    await tester.tap(find.text('Done'));
    await settle(tester);

    // open all in one go
    progress.resetRun(id);
    progress.earnChest(id);
    progress.resetRun(id);
    progress.earnChest(id);
    session.dungeonController.refresh();
    await settle(tester);
    await tapFloorButton(tester, 'Claim 2 chests');
    await tester.tap(find.text('Open all'));
    await tester.pump();
    expect(find.text('Open 2 chests'), findsOneWidget);
    await tester.tap(find.text('Open 2 chests'));
    await tester.pump();
    await tester.pump(ChestLootDialog.openingTime + const Duration(seconds: 1));
    expect(progress.chestsWaiting(id), 0);
    expect(find.text('2 CHESTS OPENED'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);

    // this run's chest is taken: another needs a reset
    expect(find.textContaining(RegExp(r'^Claim ')), findsNothing);
    expect(find.text('Claimed · Reset to earn it again'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('landmark lists its floors top to bottom, key gates the first', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    await openLair(tester);

    // no lobby: the list is the dungeon
    expect(find.text('Enter'), findsNothing);
    expect(find.text('Enter (uses key)'), findsNothing);
    expect(find.text('Boss rewards'), findsNothing);

    // first floor at the top, gated by the key: its pill and the badge over
    // its blurred grid both say so
    expect(find.text('Warren Entrance'), findsOneWidget);
    expect(find.text('Requires Goblin Queen Key'), findsNWidgets(2));
    expect(find.text('Floor 1 of 3'), findsOneWidget);

    await scrollList(tester, -400);
    expect(find.text('Complete Warren Entrance to unlock'), findsOneWidget);
    expect(find.text('Complete Deep Warren to unlock'), findsOneWidget);
    expect(find.text("Queen's Chamber"), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the first floor shows the key, and the spend is confirmed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    final session = sessionOf(tester);
    await openLair(tester);

    // no key yet: the floor says so and can't be started
    expect(find.text('No key'), findsOneWidget);

    // and its grid is plain to read, with the lock and the reason above it
    final firstFloor = floorCard('Warren Entrance');
    Finder inFloor(Finder f) => find.descendant(of: firstFloor, matching: f);
    expect(inFloor(find.byType(ImageFiltered)), findsNothing);
    expect(inFloor(find.byIcon(Icons.lock)), findsWidgets);
    expect(inFloor(find.text('Enter Floor 1')), findsNothing);
    final reason = tester.getCenter(
      inFloor(find.text('Requires Goblin Queen Key')).last,
    );
    final grid = tester.getRect(inFloor(find.byType(PlaceGrid)));
    expect(reason.dy, lessThan(grid.top));

    session.inventoryService.setItemCount(
      session.saveGameData.inventoryData,
      ItemId.GOBLIN_QUEEN_KEY,
      1,
    );
    makeStrong(session);
    // the inventory write doesn't notify the dungeon controller
    session.dungeonController.refresh();
    await settle(tester);
    expect(find.text('Key ready'), findsOneWidget);

    // open now, so nothing is hidden, and a tile opens its details
    expect(inFloor(find.byType(ImageFiltered)), findsNothing);
    expect(inFloor(find.byIcon(Icons.lock)), findsNothing);
    await tester.ensureVisible(inFloor(find.byType(DiscoveryTile)).first);
    await settle(tester);
    await tester.tap(inFloor(find.byType(DiscoveryTile)).first);
    await settle(tester);
    expect(find.byTooltip('Close'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);

    // cancelling the confirm leaves the key in the bag
    await tapFloorButton(tester, 'Enter Floor 1');
    expect(find.text('Spend 1 Goblin Queen Key?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);

    expect(
      session.inventoryService.getItemCount(
        session.saveGameData.inventoryData,
        ItemId.GOBLIN_QUEEN_KEY,
      ),
      1,
    );
    expect(session.saveGameData.dungeonRun.runningSlot, -1);

    // accepting charges it, and the card says so afterwards
    await tapFloorButton(tester, 'Enter Floor 1');
    await tester.tap(find.widgetWithText(FilledButton, 'Spend key'));
    await settle(tester);

    expect(
      session.inventoryService.getItemCount(
        session.saveGameData.inventoryData,
        ItemId.GOBLIN_QUEEN_KEY,
      ),
      0,
    );
    expect(find.byType(EncounterScreen), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a floor card counts its runs once it has been cleared', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    final session = sessionOf(tester);
    makeStrong(session);
    session.inventoryService.setItemCount(
      session.saveGameData.inventoryData,
      ItemId.GOBLIN_QUEEN_KEY,
      1,
    );

    await openLair(tester);

    // nothing run yet, so the card has no tally to show
    expect(find.textContaining('this session'), findsNothing);

    // drive a floor's worth of kills straight through the controller
    const id = DungeonId.GOBLIN_QUEEN_LAIR;
    final progress = session.saveGameData.dungeonProgress;
    session.dungeonController.startSlot(id, 0);
    var ticks = 0;
    while (progress.runsFor(id, 0) == 0 && ticks < 20000) {
      session.encounterController.doEncounterAction(1);
      ticks++;
    }
    // the floor never stops itself, so hand the loop over to something else
    session.dungeonController.resetRunningFloor();
    await settle(tester);

    expect(progress.runsFor(id, 0), 1);
    // the cleared floor folds to a row and the next one opens
    expect(
      tester.widget<DungeonFloorCard>(floorCard('Deep Warren')).expanded,
      isTrue,
    );
    expect(find.text('Floor 2 of 3'), findsOneWidget);
    expect(find.text('Cleared'), findsOneWidget);

    // the lap count went with the reset; the lifetime tally stands
    await openFloor(tester, 'Warren Entrance');
    expect(find.text('1 run'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a locked floor still shows its entities', (tester) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    await openLair(tester);
    await scrollList(tester, -400);

    // the boss floor is locked: a dashed row until it is opened
    expect(find.text('Complete Deep Warren to unlock'), findsOneWidget);
    final bossCard = floorCard("Queen's Chamber");
    expect(tester.widget<DungeonFloorCard>(bossCard).expanded, isFalse);
    await openFloor(tester, "Queen's Chamber");

    // open, its creatures are there, unblurred, with the reason above them
    expect(
      find.descendant(of: bossCard, matching: find.byType(DiscoveryTile)),
      findsWidgets,
    );
    final bossTile = find.descendant(
      of: bossCard,
      matching: find.byType(BossRow),
    );
    expect(tester.widget<BossRow>(bossTile).entity.id, EntityId.GOBLIN_QUEEN);
    expect(
      find.ancestor(of: bossTile, matching: find.byType(ImageFiltered)),
      findsNothing,
    );
    expect(
      find.descendant(
        of: bossCard,
        matching: find.text('Complete Deep Warren to unlock'),
      ),
      findsWidgets,
    );
    await tester.ensureVisible(bossTile);
    await settle(tester);

    // and tapping one reads it
    await tester.tap(bossTile);
    await settle(tester);
    expect(find.byTooltip('Close'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('there are no floor-behaviour toggles left', (tester) async {
    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    await openLair(tester);

    // you always loop the floor you are in, so neither choice exists
    expect(find.text('Continue to next floor'), findsNothing);
    expect(find.text('Repeat this floor'), findsNothing);
    expect(find.byType(Switch), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a dungeon and its floors wear its own palette; leaving hands '
      'the zone\'s back', (tester) async {
    Color accentAt(Finder f) =>
        Theme.of(tester.element(f)).extension<ZonePalette>()!.accent;

    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    final own = DungeonId.SPIDER_DEN.definition.palette!;
    final zone = session.worldController.viewedZoneId.definition.palette;
    expect(own.accent, isNot(zone.accent));

    expect(accentAt(find.byType(DungeonScreen)), own.accent);

    // a floor pushed over the list is still inside the dungeon
    await tapFloorButton(tester, 'Enter Floor 1');
    expect(find.byType(EncounterScreen), findsOneWidget);
    expect(accentAt(find.byType(EncounterScreen)), own.accent);
    // the floor's stage sits in the dungeon's own colours, not the
    // meadow's fixed brown
    final stage = tester.widget<StagePanel>(find.byType(StagePanel));
    final stagePalette = Theme.of(
      tester.element(find.byType(StagePanel)),
    ).extension<ZonePalette>()!;
    expect(stage.tint, stagePalette.combatTint);
    expect(stage.tint.fill.b, greaterThan(stage.tint.fill.r));

    // all the way back out, the app is the zone's again
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back).last);
    await settle(tester);
    expect(find.byType(DungeonScreen), findsNothing);
    expect(
      session.worldController.themePalette.accent,
      session.worldController.themeZoneId.definition.palette.accent,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the chest card sits on the dungeon\'s own ground', (
    tester,
  ) async {
    await openDungeonFromSave(tester, DungeonId.HOARFROST_HOLLOW);
    await tester.ensureVisible(find.byType(DungeonChestCard));
    await settle(tester);

    final palette = Theme.of(
      tester.element(find.byType(DungeonChestCard)),
    ).extension<ZonePalette>()!;
    final fills = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(DungeonChestCard),
            matching: find.byType(Container),
          ),
        )
        .map((c) => (c.decoration as BoxDecoration?)?.color)
        .toSet();
    expect(fills, contains(palette.chestFill));
    // an ice cave's chest sits on blue, not the meadow's brown
    expect(palette.chestFill.b, greaterThan(palette.chestFill.r));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  test('the dungeon grounds follow the palette, the marks stay fixed', () {
    const ice = ZonePalette.hoarfrostHollow;
    const meadow = ZonePalette.meadow;
    for (final (name, of) in <(String, Color Function(ZonePalette))>[
      ('chestFill', (p) => p.chestFill),
      ('chestBoxFill', (p) => p.chestBoxFill),
      ('bossArenaFill', (p) => p.bossArenaFill),
      ('bossTileFill', (p) => p.bossTileFill),
      ('bossBarTrack', (p) => p.bossBarTrack),
      ('clearedFill', (p) => p.clearedFill),
    ]) {
      // in the ice cave each ground leans blue next to the meadow's
      expect(
        of(ice).b - of(ice).r,
        greaterThan(of(meadow).b - of(meadow).r),
        reason: name,
      );
    }
  });

  test('every dungeon with its own art has a palette drawn from it', () {
    for (final id in DungeonId.values) {
      final art = id.definition.iconAsset;
      if (!art.startsWith('assets/images/dungeons/')) continue;
      // art not yet drawn keeps the zone's palette until it is
      if (id == DungeonId.REDWALL_EYRIE || id == DungeonId.GAUNT_TOR) continue;
      expect(id.definition.palette, isNotNull, reason: id.name);
    }
  });

  testWidgets('backing out of a dungeon asks nothing and keeps the floor '
      'running', (tester) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);

    // restored onto the floor list, the map screen underneath it is not
    // built, so the session comes off the dungeon screen itself
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    session.dungeonController.startSlot(DungeonId.SPIDER_DEN, 0);
    await settle(tester);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    final live = session.saveGameData.dungeonRun.slots[0];

    await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_back));
    await settle(tester);

    // no confirm, and nothing was given up: the floor is still swinging
    expect(find.text('Leave dungeon?'), findsNothing);
    expect(find.byType(DungeonScreen), findsNothing);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    expect(identical(session.saveGameData.dungeonRun.slots[0], live), isTrue);
    expect(session.actionTimingController.isRunning, isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('entering a floor opens it without fighting; the action '
      'button starts it', (tester) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    final floor = session.dungeonController.slotsFor(DungeonId.SPIDER_DEN)[0];
    final card = floorCard(floor.name);
    // the card offers to fight the floor; tapping it enters, nothing more
    expect(
      find.descendant(of: card, matching: find.text('Enter Floor 1')),
      findsOneWidget,
    );

    await tapFloorButton(tester, 'Enter Floor 1');

    // on the floor's screen, facing its first member, and nothing running.
    // the header is the floor's; the member's name stands on the stage
    // under the floor's track
    expect(find.byType(EncounterScreen), findsOneWidget);
    final header = tester.widget<ArtHeader>(find.byType(ArtHeader));
    expect(header.title, floor.name);
    expect(header.subtitle, 'Spider Den · Floor 1 of 3');
    expect(find.byType(DungeonFloorTrack), findsOneWidget);
    expect(find.text(floor.displayed!.name), findsOneWidget);
    expect(session.saveGameData.dungeonRun.runningSlot, -1);
    expect(session.actionTimingController.isRunning, isFalse);
    Finder buttonIcon(IconData icon) => find.descendant(
      of: find.byType(MomentumPrimaryButton),
      matching: find.byIcon(icon),
    );
    expect(buttonIcon(Icons.play_arrow), findsOneWidget);

    // the action button is what starts it
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    expect(session.actionTimingController.isRunning, isTrue);
    expect(buttonIcon(Icons.fast_forward), findsOneWidget);

    // and once it runs, a press carries on with it rather than starting it
    // over: there is no floor left waiting to start
    expect(session.encounterController.floorToStart, isNull);
    final live = session.saveGameData.dungeonRun.slots[0];
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(identical(session.saveGameData.dungeonRun.slots[0], live), isTrue);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the dungeon dock runs the selected floor without entering '
      'it', (tester) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    // the combat screen's dock: style switch, Stop, play and Eat
    expect(tester.widget<StanceButton>(find.byType(StanceButton)).stances, [
      Stance.offensive,
      Stance.defensive,
      Stance.fast,
    ]);
    expect(find.byType(StopPrimaryButton), findsOneWidget);
    expect(find.byType(EatFoodButton), findsOneWidget);

    // play starts the floor in hand, right here on the list
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(find.byType(DungeonScreen), findsOneWidget);
    expect(find.byType(EncounterScreen), findsNothing);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    expect(session.actionTimingController.isRunning, isTrue);

    // a second press carries on with it rather than sending it to the top
    final live = session.saveGameData.dungeonRun.slots[0];
    final fought = live.index;
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(identical(session.saveGameData.dungeonRun.slots[0], live), isTrue);
    expect(live.index, greaterThanOrEqualTo(fought));
    expect(session.saveGameData.dungeonRun.runningSlot, 0);

    // and a pause resumes in place
    session.actionTimingController.stop();
    await settle(tester);
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);
    expect(session.actionTimingController.isRunning, isTrue);
    expect(identical(session.saveGameData.dungeonRun.slots[0], live), isTrue);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('tapping an open floor selects it for the dock; a sealed one '
      'only opens', (tester) async {
    await openDungeonFromSave(tester, DungeonId.DEV_TRANSIENT_DUNGEON);

    List<Stance> dockStances() =>
        tester.widget<StanceButton>(find.byType(StanceButton)).stances;
    bool expanded(String name) =>
        tester.widget<DungeonFloorCard>(floorCard(name)).expanded;

    // the first floor fights, so the dock offers combat styles and food
    expect(expanded('Test Queue'), isTrue);
    expect(dockStances(), [Stance.offensive, Stance.defensive, Stance.fast]);
    expect(find.byType(EatFoodButton), findsOneWidget);

    // the side ore floor is open without clearing anything: a tap picks it,
    // and the dock turns to mining's styles with nothing to eat
    await openFloor(tester, 'Test Skippable Ore');
    expect(expanded('Test Skippable Ore'), isTrue);
    expect(expanded('Test Queue'), isFalse);
    expect(dockStances(), [Stance.strong, Stance.fast]);
    expect(find.byType(EatFoodButton), findsNothing);

    // a sealed floor opens to look at but is never picked
    await openFloor(tester, 'Test Duplicate');
    expect(expanded('Test Duplicate'), isTrue);
    expect(dockStances(), [Stance.strong, Stance.fast]);

    await openFloor(tester, 'Test Queue');
    expect(expanded('Test Queue'), isTrue);
    expect(dockStances(), [Stance.offensive, Stance.defensive, Stance.fast]);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the creature being fought carries the progress bar, and only '
      'while it runs', (tester) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    final bar = find.byKey(const ValueKey('place-tile-progress'));
    expect(bar, findsNothing);

    session.dungeonController.startSlot(DungeonId.SPIDER_DEN, 0);
    await settle(tester);

    // the running floor's card is ringed in the accent, but the bar rides
    // the tile of the member being fought — not the card's foot
    final floor = session.dungeonController.slotsFor(DungeonId.SPIDER_DEN)[0];
    final card = floorCard(floor.name);
    expect(tester.widget<DungeonFloorCard>(card).active, isTrue);
    expect(find.byKey(const ValueKey('queue-card-progress')), findsNothing);
    expect(bar, findsOneWidget);
    final fighting = find.ancestor(
      of: bar,
      matching: find.byType(DiscoveryTile),
    );
    expect(find.descendant(of: card, matching: fighting), findsOneWidget);
    expect(tester.widget<DiscoveryTile>(fighting).entity, same(floor.current));
    expect(
      find.descendant(of: card, matching: find.textContaining('Fighting · ')),
      findsOneWidget,
    );

    // the bar fills with the action in hand
    await tester.pump(const Duration(milliseconds: 300));
    final fill = tester.widget<FillBar>(
      find.descendant(of: bar, matching: find.byType(FillBar)),
    );
    expect(
      fill.value,
      closeTo(session.actionTimingController.actionProgress, 1e-9),
    );

    // a paused loop is fighting nothing
    session.actionTimingController.stop();
    await settle(tester);
    expect(bar, findsNothing);
    expect(tester.widget<DungeonFloorCard>(card).active, isFalse);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a boss being fought carries the bar on its row, its level '
      'large', (tester) async {
    await openDungeonFromSave(tester, DungeonId.WOLF_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);
    final encounter = session.encounterController;
    encounter.floorIntermission = const Duration(minutes: 5);

    final rowBar = find.byKey(const ValueKey('boss-row-progress'));
    session.dungeonController.startSlot(DungeonId.WOLF_DEN, 0);
    await settle(tester);
    expect(rowBar, findsNothing);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('boss-row-level')))
          .style!
          .fontSize,
      greaterThanOrEqualTo(20),
    );

    final floor = session.saveGameData.dungeonRun.slots[0];
    var ticks = 0;
    while (!DungeonFloorTrack.isBoss(floor.current!) && ticks < 40000) {
      encounter.doEncounterAction(1);
      ticks++;
    }
    await settle(tester);

    expect(rowBar, findsOneWidget);
    expect(find.byKey(const ValueKey('place-tile-progress')), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('the header shows the dungeon\'s combat level range', (
    tester,
  ) async {
    const id = DungeonId.WOLF_DEN;
    await openDungeonFromSave(tester, id);
    final range = DungeonScreen.combatLevelRange(id.definition)!;
    expect(range.min, lessThan(range.max));
    final chip = find.byKey(const ValueKey('dungeon-level-range'));
    expect(chip, findsOneWidget);
    expect(
      find.descendant(
        of: chip,
        matching: find.text('${range.min}–${range.max}'),
      ),
      findsOneWidget,
    );

    // the range is every fight on every floor, the boss included
    final levels = [
      for (final entry in id.definition.entries)
        for (final ref in entry.entities)
          if (ref.entityId.definition case final CombatEntityDefinition c)
            c.level,
    ];
    expect(range.min, levels.reduce((a, b) => a < b ? a : b));
    expect(range.max, levels.reduce((a, b) => a > b ? a : b));

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a floor that laps shows its refilled counts', (tester) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    const id = DungeonId.SPIDER_DEN;
    final progress = session.saveGameData.dungeonProgress;
    session.dungeonController.startSlot(id, 0);
    await settle(tester);

    // a full lap straight through the controller, with nothing else poking
    // the list: the lap alone has to tell it the floor was rebuilt
    var ticks = 0;
    while (progress.runsFor(id, 0) == 0 && ticks < 20000) {
      session.encounterController.doEncounterAction(1);
      ticks++;
    }
    expect(progress.runsFor(id, 0), 1);
    // played live, the cleared floor waits on its summary, and refills as
    // the pause ends
    session.encounterController.finishIntermission();
    await tester.pump();

    // the card draws the refilled floor, every member back at full count
    final live = session.saveGameData.dungeonRun.slots[0];
    final card = floorCard(live.name);
    final shown = tester
        .widgetList<DiscoveryTile>(
          find.descendant(of: card, matching: find.byType(DiscoveryTile)),
        )
        .map((t) => t.entity)
        .toList();
    expect(shown, isNotEmpty);
    for (final entity in shown) {
      expect(
        live.members.any((m) => identical(m, entity)),
        isTrue,
        reason: '${entity.name} is from the spent floor',
      );
    }
    // the first member may have taken a hit since the refill; the rest are
    // untouched, at the counts the floor is defined with
    final def = id.definition.entries[0].entities;
    for (int i = 1; i < shown.length && i < def.length; i++) {
      expect(shown[i].count, def[i].count, reason: shown[i].name);
    }
    expect(shown.first.count, greaterThan(0));

    // and the tally line moved with it
    expect(find.text('1 run · 1 this session'), findsOneWidget);

    session.actionTimingController.stop();
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a floor keeps looping while the player looks at a firepit', (
    tester,
  ) async {
    await openDungeonFromSave(tester, DungeonId.SPIDER_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);

    const id = DungeonId.SPIDER_DEN;
    final progress = session.saveGameData.dungeonProgress;
    final player = session.saveGameData.playerData;
    session.dungeonController.startSlot(id, 0);
    await settle(tester);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);

    // what opening a place in the zone does: the firepit is the entity in
    // view, and the controllers hear the view changed
    player.currentEntityViewId = EntityId.FIREPIT;
    session.encounterController.onEntityViewChanged();
    session.craftingController.onEntityViewChanged();

    // the floor is still the running action, and the screen on top is the
    // firepit's rather than the floor's member
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    expect(session.encounterController.isViewingActiveEncounter(), isFalse);
    expect(session.encounterController.queueRemaining(), isEmpty);

    // a whole lap goes by: members hand on, the floor refills, and the loop
    // keeps swinging
    var ticks = 0;
    while (progress.runsFor(id, 0) == 0 && ticks < 20000) {
      session.encounterController.doEncounterAction(1);
      ticks++;
    }
    expect(progress.runsFor(id, 0), 1);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    expect(session.actionTimingController.isRunning, isTrue);
    // and the hand-offs never pulled the view off the firepit
    expect(player.currentEntityViewId, EntityId.FIREPIT);

    // back on the floor's own screen, it reads as the running fight again
    session.encounterController.viewRunningFloor();
    expect(session.encounterController.isViewingActiveEncounter(), isTrue);

    session.actionTimingController.stop();
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('a floor\'s boss fight gets the arena; its clear, the '
      'summary and the countdown', (tester) async {
    await openDungeonFromSave(tester, DungeonId.WOLF_DEN);
    final session = sessionOf(tester, at: find.byType(DungeonScreen));
    makeStrong(session);
    final encounter = session.encounterController;
    // long enough that the wall clock never ends it under the test
    encounter.floorIntermission = const Duration(minutes: 5);

    await tapFloorButton(tester, 'Enter Floor 1');
    // the mockups' phone, so the whole fight is on screen
    tester.view.physicalSize = const Size(390 * 3, 844 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.tap(find.byType(MomentumPrimaryButton));
    await settle(tester);

    // fight the members in front of the boss
    final floor = session.saveGameData.dungeonRun.slots[0];
    var ticks = 0;
    while (!DungeonFloorTrack.isBoss(floor.current!) && ticks < 40000) {
      encounter.doEncounterAction(1);
      ticks++;
    }
    await settle(tester);

    // the boss has the screen: the track folds into one line over its arena
    expect(find.byType(DungeonFloorTrack), findsNothing);
    expect(find.text('FINAL ENCOUNTER'), findsOneWidget);
    expect(
      find.text('All ${floor.members.length - 1} cleared'),
      findsOneWidget,
    );
    expect(find.byType(BossArena), findsOneWidget);
    expect(find.text('BOSS · FLOOR 1'), findsOneWidget);
    expect(find.text('Cave Bear'), findsOneWidget);
    // the boss's level reads large in its corner
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('boss-arena-level')))
          .style!
          .fontSize,
      greaterThanOrEqualTo(20),
    );
    // the hit you deal floats beside the boss, not on its bar
    expect(
      find.descendant(
        of: find.byType(BossArena),
        matching: find.byKey(const ValueKey('hit-number')),
      ),
      findsOneWidget,
    );
    // and the tabs any fight has, under the player's row
    final panel = find.byType(EncounterInfoPanel);
    expect(panel, findsOneWidget);
    for (final tab in ['Loot', 'Skills', 'Info']) {
      expect(
        find.descendant(of: panel, matching: find.text(tab)),
        findsOneWidget,
        reason: tab,
      );
    }
    expect(find.byType(MomentumPrimaryButton), findsOneWidget);

    ticks = 0;
    while (encounter.intermission == null && ticks < 40000) {
      encounter.doEncounterAction(1);
      ticks++;
    }
    await settle(tester);

    // cleared: the summary takes the arena's place, and the dock counts down
    expect(find.byType(BossArena), findsNothing);
    expect(find.byType(FloorClearPanel), findsOneWidget);
    expect(find.text('FLOOR COMPLETE'), findsOneWidget);
    expect(find.text('FLOOR 1 CLEARED'), findsOneWidget);
    expect(find.text('Cave Bear defeated'), findsOneWidget);
    expect(find.text('CLEARS'), findsOneWidget);
    expect(find.byType(FloorCountdownRow), findsOneWidget);
    expect(find.textContaining('Floor 1 again in'), findsOneWidget);
    expect(find.byType(MomentumPrimaryButton), findsNothing);

    // Next turns the loop on to the next floor, from right here
    await tester.tap(find.text('Next'));
    await settle(tester);
    expect(session.dungeonController.loopsDungeon(DungeonId.WOLF_DEN), isTrue);
    expect(find.textContaining('Floor 2 starts in'), findsOneWidget);

    // Cancel stops the loop but keeps the summary up, with no countdown
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(encounter.intermission, isNotNull);
    expect(find.byType(FloorClearPanel), findsOneWidget);
    expect(find.text('FLOOR 1 CLEARED'), findsOneWidget);
    expect(session.actionTimingController.isRunning, isFalse);
    expect(
      find.byKey(const ValueKey('floor-countdown-stopped')),
      findsOneWidget,
    );
    expect(find.text('Stopped · Floor 2 next'), findsOneWidget);
    expect(session.saveGameData.dungeonRun.runningSlot, 0);
    // pressed again, it stays put
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.byType(FloorClearPanel), findsOneWidget);

    await tester.tap(find.text('Go now'));
    await settle(tester);

    expect(encounter.intermission, isNull);
    expect(find.byType(FloorClearPanel), findsNothing);
    expect(session.saveGameData.dungeonRun.runningSlot, 1);
    expect(session.actionTimingController.isRunning, isTrue);
    expect(find.byType(DungeonFloorTrack), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });
}
