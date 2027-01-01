import 'package:rpg/widgets/info_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/controllers/potion_controller.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/controllers/action_timing_controller.dart';
import 'package:rpg/controllers/buff_controller.dart';
import 'package:rpg/controllers/crafting_controller.dart';
import 'package:rpg/controllers/equipment_controller.dart';
import 'package:rpg/controllers/inventory_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/entity_details.dart';
import 'package:rpg/data/player_data.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/xp_tuning.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/services/encounter_service.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/catalogs/drop_tables.dart';
import 'package:rpg/widgets/entity_info_dialog.dart';
import 'package:rpg/widgets/equipment_info_dialog.dart';
import 'package:rpg/widgets/explore_card.dart';
import 'package:rpg/widgets/info_section.dart';
import 'package:rpg/widgets/item_stack_tile.dart';
import 'package:rpg/widgets/stat_chip.dart';

/// What the encounter screen's info tab reports about the player's own side
/// of the fight — in particular the damage rate, which is the number the
/// incoming section's rate is read against.
void main() {
  late GameSession session;
  late SaveGameData save;

  setUp(() {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    save = factory.newGame(catalogs);
    session = factory.create(
      save: save,
      catalogs: catalogs,
      vsync: const TestVSync(),
    );

    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);
  });

  tearDown(() => session.dispose());

  void setLevel(SkillId skill, int level) {
    final data = save.playerData.skillData[skill]!;
    data.xp = data.xpTable[level];
  }

  EntityDetails detailsFor(EntityId id) =>
      session.worldController.entityDetails(id.build() as EncounterEntity);

  group('the player damage rate', () {
    test('is the average damage over one action interval', () {
      final details = detailsFor(EntityId.GOBLIN);

      expect(details.playerActionInterval, greaterThan(0));
      expect(
        details.playerDamagePerSecond,
        closeTo(
          details.playerAverageDamage / details.playerActionInterval,
          1e-9,
        ),
      );
    });

    test('reads against the interval the idle timer would show', () {
      final goblin = EntityId.GOBLIN.build() as EncounterEntity;
      final expected =
          session.actionTimingController
              .idleActionDurationFor(goblin.entityType)
              .inMicroseconds /
          1e6;

      expect(detailsFor(EntityId.GOBLIN).playerActionInterval, expected);
    });

    test('rises with the level that drives the damage roll', () {
      setLevel(SkillId.ATTACK, 1);
      final low = detailsFor(EntityId.GOBLIN).playerDamagePerSecond;
      setLevel(SkillId.ATTACK, 60);
      final high = detailsFor(EntityId.GOBLIN).playerDamagePerSecond;

      expect(low, greaterThan(0));
      expect(high, greaterThan(low));
    });

    test('rises with the momentum the held button is holding', () {
      // the fast stance is the one that spends the boost on the interval,
      // which is what the rate is divided by
      save.playerData.stance = Stance.fast;
      final resting = detailsFor(EntityId.GOBLIN).playerDamagePerSecond;

      save.actionTimingData.boostingSpeed = true;
      save.actionTimingData.maxBoostMultiplier = 2.0;
      save.actionTimingData.percentOfMaxBoost = 1.0;

      // twice the swing rate for the same damage roll is twice the dps: the
      // bug this guards read the idle interval, so a full bar moved nothing
      expect(
        detailsFor(EntityId.GOBLIN).playerDamagePerSecond,
        closeTo(resting * 2, 1e-6),
      );
    });

    test('rises with what a strength stance lends', () {
      // a strength boost lends flat attack and multiplies the max hit rather
      // than shortening the interval, so it reaches the rate through both
      setLevel(SkillId.ATTACK, 30);
      setLevel(SkillId.STRENGTH, 40);
      save.playerData.stance = Stance.strong;
      save.playerData.skillBoost = SkillId.ATTACK;

      save.playerData.boostFill = 0.0;
      final resting = detailsFor(EntityId.GOBLIN);
      save.playerData.boostFill = 1.0;
      final boosted = detailsFor(EntityId.GOBLIN);

      expect(boosted.playerSkillLevel, greaterThan(resting.playerSkillLevel));
      expect(boosted.playerMaxHit, greaterThan(resting.playerMaxHit));
      expect(
        boosted.playerDamagePerSecond,
        greaterThan(resting.playerDamagePerSecond),
      );
      // the max hit is the swing off the lent attack, times the stance's
      // multiplier - the same number the roll uses
      expect(
        boosted.playerMaxHit,
        EncounterService().weaponMaxHit(
          damage: boosted.playerSwingDamage,
          attack: boosted.playerSkillLevel,
          defense: boosted.entity.defence,
          multiplier: session.playerDataService.strengthDamageMultiplier(
            save.playerData,
          ),
        ),
      );
    });

    test('is zero where actions do not roll damage', () {
      // a fishing spot never depletes and a herb is picked in one action,
      // so neither has a damage rate to report
      expect(detailsFor(EntityId.TRANQUIL_POND).playerDamagePerSecond, 0);
    });
  });

  group('the info tab', () {
    Future<void> pumpInfo(
      WidgetTester tester,
      EntityId id, {
      bool showImage = true,
    }) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<GameSession>.value(value: session),
            ChangeNotifierProvider<WorldController>.value(
              value: session.worldController,
            ),
            // the drop rows are real item tiles, and tapping one opens the
            // item dialog off these two
            ChangeNotifierProvider<InventoryController>.value(
              value: session.inventoryController,
            ),
            ChangeNotifierProvider<BuffController>.value(
              value: session.buffController,
            ),
            // the body watches this one so the rates track the boost
            ChangeNotifierProvider<ActionTimingController>.value(
              value: session.actionTimingController,
            ),
            // and this one, with the two above, so they track a potion
            ChangeNotifierProvider<PotionController>.value(
              value: session.potionController,
            ),
            // the drop sections tag a material with the skills that craft
            // with it, and measure gear against what is worn
            ChangeNotifierProvider<CraftingController>.value(
              value: session.craftingController,
            ),
            ChangeNotifierProvider<EquipmentController>.value(
              value: session.equipmentController,
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: EntityInfoBody(
                  entity: id.build() as EncounterEntity,
                  showImage: showImage,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    testWidgets('the header reads the level of what it shows', (
      tester,
    ) async {
      Finder chip(String value) => find.descendant(
        of: find.byType(StatChip),
        matching: find.text(value),
      );

      // a goblin: its combat level, beside its stats rather than in the
      // old header chip
      final goblin = EntityId.GOBLIN.build() as CombatEntity;
      await pumpInfo(tester, EntityId.GOBLIN);
      expect(chip('${goblin.level}'), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('combat-level-chip')),
          matching: find.text('Lv ${goblin.level}'),
        ),
        findsOneWidget,
      );

      // an herb: the level it asks for, not the defence its picks roll
      // against, which stands above it
      final tarromin = EntityId.TARROMIN.build() as EncounterEntity;
      await pumpInfo(tester, EntityId.TARROMIN);
      final gate = (EntityId.TARROMIN.definition as EncounterEntityDefinition)
          .requiredLevel;
      expect(tarromin.defence, isNot(gate));
      expect(chip('$gate'), findsOneWidget);
      expect(chip('${tarromin.defence}'), findsNothing);
      expect(find.textContaining('Requires Lv $gate'), findsOneWidget);
    });

    testWidgets('the popup shows the entity; the info tab leaves it out', (
      tester,
    ) async {
      Finder picture() => find.byWidgetPredicate(
        (w) => w is ItemStackTile && w.id == EntityId.GOBLIN,
      );

      await pumpInfo(tester, EntityId.GOBLIN);
      expect(picture(), findsOneWidget);

      // the encounter screen's tab: the goblin already stands on the stage
      await pumpInfo(tester, EntityId.GOBLIN, showImage: false);
      expect(picture(), findsNothing);
      // the details are all still there
      expect(find.text('MONSTER STATS'), findsOneWidget);
    });

    testWidgets('a fight reads as the monster, then both sides of the roll', (
      tester,
    ) async {
      setLevel(SkillId.ATTACK, 40);
      await pumpInfo(tester, EntityId.GOBLIN);

      final goblin = EntityId.GOBLIN.build() as CombatEntity;
      final details = detailsFor(EntityId.GOBLIN);

      // the monster's own numbers lead, under its heading
      expect(find.text('MONSTER STATS'), findsOneWidget);
      expect(find.text('YOU VS. THIS MONSTER'), findsOneWidget);
      for (final (label, value) in [
        ('HP', '${goblin.maxHitPoints}'),
        ('Attack', '${goblin.attack}'),
        ('Defence', '${goblin.defence}'),
        ('Speed', '${goblin.attackInterval.toStringAsFixed(1)}s'),
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
        expect(find.text(value), findsWidgets, reason: label);
      }

      /// The card titled [title], and that its lines read in [rows] order,
      /// each value on its label's line.
      void expectCard(String title, Map<String, String> rows) {
        final card = find.ancestor(
          of: find.text(title),
          matching: find.byType(Container),
        );
        double? lastY;
        for (final entry in rows.entries) {
          final label = find.descendant(
            of: card.first,
            matching: find.text(entry.key),
          );
          expect(label, findsOneWidget, reason: entry.key);
          final y = tester.getCenter(label).dy;
          if (lastY != null) expect(y, greaterThan(lastY), reason: entry.key);
          lastY = y;
          final value = find.descendant(
            of: card.first,
            matching: find.text(entry.value),
          );
          expect(
            value.evaluate().any(
              (e) =>
                  ((e.renderObject! as RenderBox)
                              .localToGlobal(Offset.zero)
                              .dy -
                          tester.getTopLeft(label).dy)
                      .abs() <
                  4,
            ),
            isTrue,
            reason: '${entry.key} value on its line',
          );
        }
      }

      expectCard('YOUR ATTACK', {
        'Hit chance': formatPercent(details.playerHitChance),
        'Max hit': '${details.playerMaxHit}',
        'DPS': formatDecimal(details.playerDamagePerSecond),
        'Actions to kill': details.actionsToKill.toStringAsFixed(2),
      });
      expectCard('YOUR DEFENCE', {
        'Block chance': formatPercent(details.blockChance),
        'Max take': '${details.entityMaxHit}',
      });

      // side by side, not stacked
      expect(
        tester.getTopLeft(find.text('YOUR DEFENCE')).dx,
        greaterThan(tester.getTopLeft(find.text('YOUR ATTACK')).dx),
      );
      expect(
        tester.getTopLeft(find.text('YOUR DEFENCE')).dy,
        closeTo(tester.getTopLeft(find.text('YOUR ATTACK')).dy, 1),
      );

      // the kill count keeps its fraction
      expect(
        details.actionsToKill.toStringAsFixed(2),
        matches(RegExp(r'^\d+\.\d\d$')),
      );

      // the rows the cards replaced are gone
      expect(find.text('Miss chance'), findsNothing);
      expect(find.text('Avg damage'), findsNothing);
      expect(find.text('Damage per second'), findsNothing);
    });

    testWidgets('a fight and a node quote their hourly clear rate and xp', (
      tester,
    ) async {
      setLevel(SkillId.ATTACK, 40);
      await pumpInfo(tester, EntityId.GOBLIN);

      final details = detailsFor(EntityId.GOBLIN);
      expect(details.killsPerHour, greaterThan(0));
      expect(
        details.killsPerHour,
        closeTo(
          3600 / (details.actionsToKill * details.playerActionInterval),
          1e-9,
        ),
      );
      expect(
        details.clearXpPerHour,
        closeTo(details.killsPerHour * details.xpPerUnit, 1e-9),
      );
      expect(find.text('Kills / hour'), findsOneWidget);
      expect(find.text('Xp / hour'), findsOneWidget);
      expect(find.text(details.killsPerHour.toStringAsFixed(0)), findsWidgets);
    });

    testWidgets('a fight names its combat type beside its stats', (
      tester,
    ) async {
      await pumpInfo(tester, EntityId.GOBLIN);

      final def = EntityId.GOBLIN.definition as CombatEntityDefinition;
      final chip = find.byKey(const ValueKey('combat-type-chip'));
      expect(chip, findsOneWidget);
      expect(
        find.descendant(of: chip, matching: find.text(def.combatType.label)),
        findsOneWidget,
      );
      // on the heading's line
      expect(
        tester.getCenter(chip).dy,
        closeTo(tester.getCenter(find.text('MONSTER STATS')).dy, 2),
      );
    });

    testWidgets('a gathering node has no combat debug', (tester) async {
      await pumpInfo(tester, EntityId.TRANQUIL_POND);
      expect(find.byKey(const ValueKey('combat-type-chip')), findsNothing);
      expect(find.text('MONSTER STATS'), findsNothing);
    });

    testWidgets('a fishing spot reads in catches, not damage', (tester) async {
      // well past the pond, so a cast can run a pool over
      setLevel(SkillId.FISHING, 60);
      await pumpInfo(tester, EntityId.TRANQUIL_POND);

      final details = detailsFor(EntityId.TRANQUIL_POND);
      expect(details.playerMaxCatch, greaterThan(1));
      expect(
        details.playerMaxCatch,
        EncounterService().catchesFor(
          details.playerMaxHit,
          details.entity.maxHitPoints,
        ),
      );

      final catchChance = find.text('Catch chance');
      final maxCatch = find.text('Max catch');
      expect(catchChance, findsOneWidget);
      expect(maxCatch, findsOneWidget);
      expect(
        tester.getCenter(maxCatch).dy,
        greaterThan(tester.getCenter(catchChance).dy),
      );
      expect(find.text(formatPercent(details.playerHitChance)), findsWidgets);
      expect(find.text('${details.playerMaxCatch}'), findsWidgets);

      for (final gone in ['Success chance', 'Fail chance', 'Avg damage']) {
        expect(find.text(gone), findsNothing, reason: gone);
      }

      // the debug section under the casts: the pool's hp and the cast's max
      // damage, which max catch is worked out from
      expect(find.text('DEBUG'), findsOneWidget);
      final poolHp = find.text('Pool hp');
      final maxHit = find.text('Max hit');
      expect(poolHp, findsOneWidget);
      expect(maxHit, findsOneWidget);
      expect(
        tester.getCenter(poolHp).dy,
        greaterThan(tester.getCenter(maxCatch).dy),
      );
      expect(
        tester.getCenter(maxHit).dy,
        greaterThan(tester.getCenter(poolHp).dy),
      );
      expect(find.text('${details.entity.maxHitPoints}'), findsWidgets);
      expect(find.text('${details.playerMaxHit}'), findsWidgets);

      // the average a cast lands, misses and all, to two places - checked
      // against the engine's own mean rather than worked out again here
      final service = EncounterService();
      final average =
          details.playerHitChance *
          service.meanCatchesPerHit(
            details.playerMaxHit,
            details.entity.maxHitPoints,
          );
      expect(details.playerAverageCatches, closeTo(average, 1e-9));
      final avgRow = find.text('Avg catches / cast');
      expect(avgRow, findsOneWidget);
      expect(
        tester.getCenter(avgRow).dy,
        greaterThan(tester.getCenter(maxHit).dy),
      );
      expect(find.text(average.toStringAsFixed(2)), findsWidgets);

      // and an hour of it, at the cast rate the dialog divides by
      expect(
        details.playerCatchesPerHour,
        closeTo(average * 3600 / details.playerActionInterval, 1e-9),
      );
      final perHour = find.text('Catches / hour');
      expect(perHour, findsOneWidget);
      expect(
        tester.getCenter(perHour).dy,
        greaterThan(tester.getCenter(avgRow).dy),
      );
      expect(
        find.text(details.playerCatchesPerHour.toStringAsFixed(0)),
        findsWidgets,
      );

      // and the xp those catches pay: the weighted fish the earned level
      // reaches, each catch worth one of them
      final pond =
          EntityId.TRANQUIL_POND.definition as EncounterEntityDefinition;
      final table = pond.dropTableAt(60);
      var weight = 0.0;
      var xp = 0.0;
      for (final entry in table) {
        weight += entry.weight;
        xp +=
            entry.weight *
            entry.id.id.definition.xpValue *
            entry.count *
            xpRateOf(SkillId.FISHING);
      }
      expect(details.xpPerCatch, closeTo(xp / weight, 1e-9));
      expect(
        details.playerXpPerHour,
        closeTo(details.playerCatchesPerHour * xp / weight, 1e-6),
      );
      final xpRow = find.text('Xp / hour');
      expect(xpRow, findsOneWidget);
      expect(
        tester.getCenter(xpRow).dy,
        greaterThan(tester.getCenter(perHour).dy),
      );
      expect(
        find.text(details.playerXpPerHour.toStringAsFixed(0)),
        findsWidgets,
      );
    });

    testWidgets('drinking a potion refreshes the numbers at once', (
      tester,
    ) async {
      setLevel(SkillId.FISHING, 60);
      await pumpInfo(tester, EntityId.TRANQUIL_POND);

      // the value on the Max hit row: a text at the label's height
      String? maxHitValue() {
        final y = tester.getCenter(find.text('Max hit')).dy;
        for (final e in find.byType(Text).evaluate()) {
          final text = e.widget as Text;
          if (text.data == null || text.data == 'Max hit') continue;
          final box = e.renderObject! as RenderBox;
          final mid = box.localToGlobal(box.size.center(Offset.zero)).dy;
          if ((mid - y).abs() < 4) return text.data;
        }
        return null;
      }

      final before = detailsFor(EntityId.TRANQUIL_POND).playerMaxHit;
      expect(maxHitValue(), '$before');

      // drunk from the item dialog, with no action running to tick
      expect(session.actionTimingController.isRunning, isFalse);
      session.saveGameData.inventoryData.itemMap[ItemId.MINOR_FISHING_POTION] =
          1;
      expect(
        session.inventoryController.drinkPotion(ItemId.MINOR_FISHING_POTION),
        isTrue,
      );
      // one frame, well short of the buff tick's second
      await tester.pump();

      final after = detailsFor(EntityId.TRANQUIL_POND).playerMaxHit;
      expect(after, greaterThan(before));
      expect(maxHitValue(), '$after');
    });

    testWidgets('a fish past your level shows locked in the drop table', (
      tester,
    ) async {
      // carp opens at 5. a potion lifts the total past it, but the fish
      // open on the level earned, so it stays shut
      setLevel(SkillId.FISHING, 1);
      session.saveGameData.inventoryData.itemMap[ItemId.MINOR_FISHING_POTION] =
          1;
      session.inventoryController.drinkPotion(ItemId.MINOR_FISHING_POTION);
      await pumpInfo(tester, EntityId.TRANQUIL_POND);

      final drops = detailsFor(EntityId.TRANQUIL_POND).drops;
      final minnow = drops.singleWhere((d) => d.itemId == ItemId.MINNOW);
      final carp = drops.singleWhere((d) => d.itemId == ItemId.CARP);
      // the odds are the ones a cast has now: the minnow is the whole table
      // but for the junk a cast can drag up instead
      expect(minnow.locked, isFalse);
      expect(minnow.chance, closeTo(1 / (1 + fishingJunkWeight), 1e-9));
      expect(carp.locked, isTrue);
      expect(carp.lockedUntil, 5);
      expect(carp.chance, 0);

      final carpRow = find.byKey(const ValueKey('drop-CARP-COMMON-locked'));
      await tester.ensureVisible(carpRow);
      expect(carpRow, findsOneWidget);
      expect(
        find.descendant(of: carpRow, matching: find.text('Lv 5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: carpRow, matching: find.byIcon(Icons.lock)),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Opacity>(
              find
                  .descendant(of: carpRow, matching: find.byType(Opacity))
                  .first,
            )
            .opacity,
        lessThan(1),
      );
      expect(find.byKey(const ValueKey('drop-MINNOW-COMMON')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('drop-MINNOW-COMMON-locked')),
        findsNothing,
      );

      // at 5 it opens, with real odds
      setLevel(SkillId.FISHING, 5);
      await pumpInfo(tester, EntityId.TRANQUIL_POND);
      final opened = detailsFor(
        EntityId.TRANQUIL_POND,
      ).drops.singleWhere((d) => d.itemId == ItemId.CARP);
      expect(opened.locked, isFalse);
      expect(opened.chance, closeTo(0.5 / (1.5 + fishingJunkWeight), 1e-9));
      expect(
        find.byKey(const ValueKey('drop-CARP-COMMON-locked')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('drop-CARP-COMMON')), findsOneWidget);
    });

    testWidgets('leaves the entity stat block to the encounter screen', (
      tester,
    ) async {
      await pumpInfo(tester, EntityId.GOBLIN);

      // level and remaining count are on the screen around this panel
      // already; the monster block reads its hp as a short tile instead
      expect(find.text('STATS'), findsNothing);
      expect(find.text('Hitpoints'), findsNothing);
      expect(find.text('Remaining'), findsNothing);
      expect(find.text('Attack speed'), findsNothing);
    });

    testWidgets('the damage rate follows the boost while it is held', (
      tester,
    ) async {
      setLevel(SkillId.ATTACK, 40);
      save.playerData.stance = Stance.fast;
      await pumpInfo(tester, EntityId.GOBLIN);

      final resting = detailsFor(EntityId.GOBLIN).playerDamagePerSecond;
      expect(find.text(resting.toStringAsFixed(1)), findsWidgets);

      // fill the bar the way a held button does, and tick the controller
      // the way the frame loop does
      save.actionTimingData.boostingSpeed = true;
      save.actionTimingData.maxBoostMultiplier = 2.0;
      save.actionTimingData.percentOfMaxBoost = 1.0;
      session.actionTimingController.notifyListeners();
      await tester.pump();

      final boosted = detailsFor(EntityId.GOBLIN).playerDamagePerSecond;
      expect(boosted, greaterThan(resting));
      expect(find.text(boosted.toStringAsFixed(1)), findsWidgets);
    });

    // The drop rows are ordinary item tiles: framed by the quality the drop
    // rolls, the way the bag frames that piece, and opening the same item
    // dialog on a tap. The table is where you go to decide whether a
    // monster is worth killing, which is exactly when you want to read what
    // it drops.
    group('the drop table uses item tiles', () {
      /// The frame around the icon on the row for [label]. Each row is one
      /// ItemStackTile, which paints its border into the first DecoratedBox
      /// under it.
      BoxDecoration frameFor(WidgetTester tester, String label) {
        // the row's own tile: a gear card nests the name a row deeper
        // than the tile, so look under every row the name sits in
        final tile = find.descendant(
          of: find.ancestor(of: find.text(label), matching: find.byType(Row)),
          matching: find.byType(ItemStackTile<ItemId>),
        );
        final box = tester.widget<DecoratedBox>(
          find
              .descendant(of: tile.first, matching: find.byType(DecoratedBox))
              .first,
        );
        return box.decoration as BoxDecoration;
      }

      testWidgets('a common drop wears common\'s own outline', (tester) async {
        await pumpInfo(tester, EntityId.GOBLIN);

        // the goblin's lunch is not equipment, so it sits at common, and
        // items frame every tier, common included
        final border =
            frameFor(tester, ItemId.COOKED_BLUEGILL.definition.name).border
                as Border;
        expect(border.top.color, kCommonBorderColor);
      });

      testWidgets('a rolled drop is framed in its own colour', (tester) async {
        await pumpInfo(tester, EntityId.GOBLIN_LEGENDARY);

        // the goblin queen stamps LEGENDARY on the gear it drops
        final dagger = heavyLeatherMinorArmorDropTable.first.id.definition.name;
        final border = frameFor(tester, dagger).border as Border;
        expect(border.top.color, rarityBorderColor(Rarity.LEGENDARY));
        // a coloured tier is drawn thicker, so it reads across a list
        expect(border.top.width, 2);
      });

      testWidgets('every row is a tile, with no count badge on it', (
        tester,
      ) async {
        await pumpInfo(tester, EntityId.GOBLIN);

        final details = detailsFor(EntityId.GOBLIN);
        // one tile a line, each quality of a piece a card of its own
        final lines = {
          for (final d in details.drops)
            '${d.itemId.name}-${d.rarity.name}-${d.bonus}',
        };
        expect(find.byType(ItemStackTile<ItemId>), findsNWidgets(lines.length));
        // a drop is a range, and the column to the right of the icon is the
        // one that can say "1-5" - a badge could only ever contradict it
        for (final tile in tester.widgetList<ItemStackTile<ItemId>>(
          find.byType(ItemStackTile<ItemId>),
        )) {
          expect(tile.count, 0);
        }
      });

      testWidgets('tapping a drop opens that item\'s dialog', (tester) async {
        await pumpInfo(tester, EntityId.GOBLIN);

        // the goblin's lunch
        const carp = ItemId.COOKED_BLUEGILL;
        final tile = find.byWidgetPredicate(
          (w) => w is ItemStackTile<ItemId> && w.id == carp,
        );
        // the drop table sits at the bottom of a long body, so the row has
        // to be brought on screen before the tap can land on it
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();

        // the item dialog is its own route on top of the info body
        expect(find.byType(InfoSheet), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(InfoSheet),
            matching: find.text(carp.definition.name),
          ),
          findsWidgets,
        );
      });

      testWidgets('the tile is handed the quality the drop rolls', (
        tester,
      ) async {
        await pumpInfo(tester, EntityId.GOBLIN_LEGENDARY);

        // the frame is the tile's own business - what this row owes it is
        // the right quality to draw
        final dagger = heavyLeatherMinorArmorDropTable.first.id;
        final tile = tester.widget<ItemStackTile<ItemId>>(
          find.byWidgetPredicate(
            (w) => w is ItemStackTile<ItemId> && w.id == dagger,
          ),
        );
        expect(tile.quality, Rarity.LEGENDARY);

        // and the fish, which are not equipment, roll no quality at all
        final carp = cookedFishDropTable.first.id;
        final fishTile = tester.widget<ItemStackTile<ItemId>>(
          find.byWidgetPredicate(
            (w) => w is ItemStackTile<ItemId> && w.id == carp,
          ),
        );
        expect(fishTile.quality, Rarity.COMMON);
      });

      testWidgets('the dialog prices the stats at the rolled quality', (
        tester,
      ) async {
        // the bug this guards: the dialog used to read statsAt off the
        // *definition's* declared quality, so every rarity of a charm
        // showed the common one's numbers
        await pumpInfo(tester, EntityId.BIG_RED);

        // Big Red drops its charm at common and, more rarely, uncommon. the
        // uncommon carries the first of its catalog secondaries on top
        EquipmentItem charmAt(Rarity r) =>
            (ItemId.CHICKEN_CHARM.build() as EquipmentItem)..quality = r;
        final rareStats = charmAt(Rarity.UNCOMMON).effectiveSkillBonus;
        expect(
          rareStats,
          isNot(charmAt(Rarity.COMMON).effectiveSkillBonus),
          reason: 'the fixture needs a charm whose tiers actually differ',
        );

        // the uncommon's own card
        final tile = find.byKey(const ValueKey('drop-CHICKEN_CHARM-UNCOMMON'));
        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(tile);
        await tester.pumpAndSettle();

        for (final stat in rareStats.entries) {
          expect(
            find.descendant(
              of: find.byType(InfoSheet),
              matching: find.text('${stat.value}'),
            ),
            findsWidgets,
            reason: '${stat.key.name} should read ${stat.value} at UNCOMMON',
          );
        }
      });
    });

    // The table splits by what a drop is for, so a material shows the skills
    // that craft with it and a piece of gear reads against what is worn.
    group('the drop table is grouped', () {
      Finder inGroup(String group, Finder f) => find.descendant(
        of: find.byKey(ValueKey('drop-group-$group')),
        matching: f,
      );

      testWidgets('gear drops sit under Gear as cards with their slot', (
        tester,
      ) async {
        await pumpInfo(tester, EntityId.GOBLIN_LEGENDARY);

        final dagger = heavyLeatherMinorArmorDropTable.first.id;
        final piece = (dagger.build() as EquipmentItem)
          ..quality = Rarity.LEGENDARY;
        expect(find.text('GEAR'), findsOneWidget);
        expect(find.text('vs. equipped'), findsOneWidget);
        expect(
          inGroup(
            'gear',
            find.byWidgetPredicate(
              (w) => w is ItemStackTile<ItemId> && w.id == dagger,
            ),
          ),
          findsWidgets,
        );
        expect(
          inGroup('gear', find.text(equipmentSlotLabel(piece))),
          findsWidgets,
        );
        // its stat chips, item level first
        expect(
          inGroup('gear', find.byKey(const ValueKey('stat-chip-item-level'))),
          findsWidgets,
        );
      });

      testWidgets('food sits under Food with what it heals', (tester) async {
        await pumpInfo(tester, EntityId.GOBLIN);

        // the goblin's lunch
        const carp = ItemId.COOKED_BLUEGILL;
        final food = carp.definition as FoodItemDefinition;
        expect(
          inGroup('food', find.text(carp.definition.name)),
          findsOneWidget,
        );
        expect(
          inGroup('food', find.textContaining('Heals ${food.restoreAmount}')),
          findsWidgets,
        );
      });

      testWidgets('a material is tagged with the skills that use it', (
        tester,
      ) async {
        // the pond's fish are cooked, so they read as cooking materials
        setLevel(SkillId.FISHING, 60);
        await pumpInfo(tester, EntityId.TRANQUIL_POND);

        final minnow = ItemId.MINNOW;
        final users = session.craftingController.skillsUsing(minnow);
        expect(users, isNotEmpty, reason: 'fixture: minnows get cooked');
        final row = find.byKey(const ValueKey('drop-MINNOW-COMMON'));
        expect(inGroup('materials', row), findsOneWidget);
        for (final skill in users) {
          expect(
            find.descendant(
              of: row,
              matching: find.text(skillDisplayName(skill)),
            ),
            findsOneWidget,
          );
        }
        // and how many the player holds
        expect(
          find.descendant(
            of: row,
            matching: find.text(
              'own ${session.inventoryController.getItemCount(minnow)}',
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('sections and their rows list commonest first', (
        tester,
      ) async {
        // the toad's 87% legs used to sit last, under Other
        await pumpInfo(tester, EntityId.RIVER_TOAD);
        final drops = detailsFor(EntityId.RIVER_TOAD).drops;
        final top = drops.reduce((a, b) => a.chance >= b.chance ? a : b);

        double y(Finder f) => tester.getTopLeft(f).dy;
        final rows = find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith('drop-') &&
              !(w.key! as ValueKey<String>).value.startsWith('drop-group-'),
        );
        // the commonest drop is the first line of the table
        final firstRow = rows.evaluate().map((e) => e.widget.key).first;
        expect(
          firstRow,
          ValueKey('drop-${top.itemId.name}-${top.rarity.name}'),
        );

        // and inside each section the odds only fall, gear's cards too
        double chanceOf(String key) {
          final parts = key.split('-');
          return drops
              .where(
                (d) => d.itemId.name == parts[1] && d.rarity.name == parts[2],
              )
              .map((d) => d.chance)
              .reduce((a, b) => a > b ? a : b);
        }

        for (final g in _groupNames) {
          final group = find.byKey(ValueKey('drop-group-$g'));
          if (group.evaluate().isEmpty) continue;
          final keys =
              find
                  .descendant(of: group, matching: rows)
                  .evaluate()
                  .map((e) => (e.widget.key! as ValueKey<String>).value)
                  .toList()
                ..sort(
                  (a, b) => y(
                    find.byKey(ValueKey(a)),
                  ).compareTo(y(find.byKey(ValueKey(b)))),
                );
          final odds = [for (final k in keys) chanceOf(k)];
          for (var i = 1; i < odds.length; i++) {
            expect(odds[i], lessThanOrEqualTo(odds[i - 1]), reason: g);
          }
        }
      });

      testWidgets('each quality of a piece is a card of its own', (
        tester,
      ) async {
        // Big Red drops its charm at common and uncommon
        await pumpInfo(tester, EntityId.BIG_RED);
        final gear = find.byKey(const ValueKey('drop-group-gear'));
        expect(
          find.descendant(
            of: gear,
            matching: find.byWidgetPredicate(
              (w) => w is ItemStackTile<ItemId> && w.id == ItemId.CHICKEN_CHARM,
            ),
          ),
          findsNWidgets(2),
        );
        for (final q in [Rarity.COMMON, Rarity.UNCOMMON]) {
          final card = find.byKey(ValueKey('drop-CHICKEN_CHARM-${q.name}'));
          expect(card, findsOneWidget);
          // naming its quality, with its own tile framed in it
          expect(
            find.descendant(
              of: card,
              matching: find.byKey(
                ValueKey('gear-drop-quality-CHICKEN_CHARM-${q.name}'),
              ),
            ),
            findsOneWidget,
          );
          final tile = tester.widget<ItemStackTile<ItemId>>(
            find.descendant(
              of: card,
              matching: find.byType(ItemStackTile<ItemId>),
            ),
          );
          expect(tile.quality, q);
        }
      });
    });

    testWidgets('a gathering node reports one, a fishing spot none', (
      tester,
    ) async {
      await pumpInfo(tester, EntityId.TREE);
      // nothing swings back at a tree, so the table drops the second column
      expect(find.text('Damage per second'), findsOneWidget);
      expect(find.text('YOU'), findsNothing);

      await pumpInfo(tester, EntityId.TRANQUIL_POND);
      expect(find.text('Damage per second'), findsNothing);
    });
  });
}

const _groupNames = ['materials', 'gear', 'potions', 'food', 'junk', 'other'];
