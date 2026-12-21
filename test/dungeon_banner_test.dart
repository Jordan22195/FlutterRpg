import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/theme/game_colors.dart';
import 'package:rpg/theme/hearth_theme.dart';
import 'package:rpg/theme/zone_palette.dart';
import 'package:rpg/widgets/dungeon_banner.dart';
import 'package:rpg/widgets/equipment_picker.dart';
import 'package:rpg/widgets/icon_renderer.dart';
import 'package:rpg/widgets/item_stack_tile.dart';

/// A dungeon's banner over the zone grid: its uniques greyed until
/// collected, edged in the best rarity had, checked once that's the best
/// there is, and a "+N" past five that lists every rarity of every one.
void main() {
  setUpAll(registerCatalogIconResolvers);

  final grainery = DungeonId.GRAINERY.definition.uniques;
  final wolfDen = DungeonId.WOLF_DEN.definition;

  // no dungeon lists more than five uniques since 2026-12-18, so the
  // overflow is shown with the mine's five and five of its steel drops
  const mineId = DungeonId.OLD_SORROW_MINE;
  final mine = mineId.definition;
  final ten = [
    ...mine.uniques,
    ItemId.STEEL_HELMET,
    ItemId.STEEL_PAULDRONS,
    ItemId.STEEL_CHESTPLATE,
    ItemId.STEEL_BELT,
    ItemId.STEEL_BRACERS,
  ];

  /// Every piece-and-rarity pair [ids] hold in [d]'s tables.
  int pairs(Iterable<ItemId> ids, {DungeonId d = DungeonId.WOLF_DEN}) =>
      ids.fold(
        0,
        (n, id) => n + d.definition.dropRaritiesOf(id).length.clamp(1, 99),
      );

  Future<List<String>> pumpBanner(
    WidgetTester tester, {
    DungeonId dungeonId = DungeonId.GRAINERY,
    List<ItemId>? uniques,
    Map<ItemId, Set<Rarity>> obtained = const {},
    int? level = 13,
    bool levelMet = true,
    ZonePalette palette = ZonePalette.meadow,
    bool locked = false,
    String? keyHolder,
  }) async {
    final taps = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: hearthTheme(palette),
        home: Scaffold(
          body: Center(
            child: DungeonBanner(
              dungeonId: dungeonId,
              name: 'The Grainery',
              level: level,
              levelMet: levelMet,
              uniques: uniques ?? dungeonId.definition.uniques,
              obtainedRarities: (id) => obtained[id],
              onTap: () => taps.add('tap'),
              locked: locked,
              keyHolder: keyHolder,
            ),
          ),
        ),
      ),
    );
    return taps;
  }

  Finder slot(ItemId id) => find.byKey(ValueKey('dungeon-loot-${id.name}'));

  test('every listed unique drops at a rarity its dungeon names', () {
    // one piece per Wolf Den boss, and the chest's own
    expect(wolfDen.uniques, hasLength(4));
    // all at common and uncommon
    for (final id in wolfDen.uniques) {
      expect(wolfDen.dropRaritiesOf(id), [
        Rarity.COMMON,
        Rarity.UNCOMMON,
      ], reason: id.name);
    }
    for (final d in DungeonId.values) {
      for (final id in d.definition.uniques) {
        final drops = d.definition.dropRaritiesOf(id);
        expect(drops, isNotEmpty, reason: '${d.name} ${id.name}');
        // lowest first
        expect(
          drops.map((r) => r.index).toList(),
          [...drops.map((r) => r.index)]..sort(),
        );
      }
    }
  });

  testWidgets('grey until had; edged in its rarity once had; checked only at '
      'its best', (tester) async {
    final [none, low, best, ..._] = wolfDen.uniques;
    await pumpBanner(
      tester,
      dungeonId: DungeonId.WOLF_DEN,
      obtained: {
        low: {Rarity.COMMON},
        best: {Rarity.COMMON, Rarity.UNCOMMON},
      },
    );

    Finder within(ItemId id, Finder f) =>
        find.descendant(of: slot(id), matching: f);
    final grey = find.byKey(const ValueKey('dungeon-loot-unobtained'));
    final check = find.byKey(const ValueKey('dungeon-loot-check'));
    Color? edge(ItemId id) {
      final box = tester
          .widgetList<Container>(within(id, find.byType(Container)))
          .map((c) => c.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.color == Colors.black.withValues(alpha: 0.33));
      return (box.border as Border?)?.top.color;
    }

    // never had: grey, faded, no edge, no check
    expect(within(none, grey), findsOneWidget);
    expect(tester.widget<Opacity>(within(none, grey)).opacity, 0.4);
    expect(within(none, find.byType(ColorFiltered)), findsOneWidget);
    expect(within(none, check), findsNothing);
    expect(edge(none), isNull);

    // had below its best: in colour, edged in what was had, no check
    expect(within(low, grey), findsNothing);
    expect(within(low, find.byType(ColorFiltered)), findsNothing);
    expect(within(low, check), findsNothing);
    expect(edge(low), rarityBorderColor(Rarity.COMMON));

    // had at its best: edged in it, and checked as a cleared floor is
    expect(edge(best), rarityBorderColor(Rarity.UNCOMMON));
    final mark = find.descendant(
      of: within(best, check),
      matching: find.byIcon(Icons.check),
    );
    expect(mark, findsOneWidget);
    expect(tester.widget<Icon>(mark).color, GameColors.clearedColor);

    // the item's own icon is in every slot
    for (final id in [none, low, best]) {
      expect(
        within(
          id,
          find.byWidgetPredicate(
            (w) => w is IconRenderer<ItemId> && w.id == id && w.size == 20,
          ),
        ),
        findsOneWidget,
      );
    }
    // every rarity had counts, not only a piece's best: one for the common
    // piece, two for the one had at both
    expect(find.text('3/${pairs(wolfDen.uniques)}'), findsOneWidget);
  });

  testWidgets('a piece had before rarities were kept is collected, not '
      'checked', (tester) async {
    final id = wolfDen.uniques.first;
    await pumpBanner(tester, dungeonId: DungeonId.WOLF_DEN, obtained: {id: {}});
    expect(
      find.descendant(
        of: slot(id),
        matching: find.byKey(const ValueKey('dungeon-loot-unobtained')),
      ),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('dungeon-loot-check')), findsNothing);
  });

  testWidgets('the check hangs off the slot\'s bottom-right corner', (
    tester,
  ) async {
    final id = wolfDen.uniques.first;
    await pumpBanner(
      tester,
      dungeonId: DungeonId.WOLF_DEN,
      obtained: {
        id: {Rarity.UNCOMMON},
      },
    );
    final box = tester.getRect(slot(id));
    final check = tester.getRect(
      find.byKey(const ValueKey('dungeon-loot-check')),
    );
    expect(box.size, const Size(26, 26));
    expect(check.size, const Size(14, 14));
    expect(check.right, box.right + 4);
    expect(check.bottom, box.bottom + 4);
  });

  testWidgets('five uniques fit; past five the last slot is +N', (
    tester,
  ) async {
    final camp = DungeonId.GOBLIN_CAMP.definition.uniques;
    expect(camp.length, lessThanOrEqualTo(5));
    await pumpBanner(tester, dungeonId: DungeonId.GOBLIN_CAMP);
    for (final id in camp) {
      expect(slot(id), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('dungeon-loot-more')), findsNothing);

    await pumpBanner(
      tester,
      dungeonId: mineId,
      uniques: ten,
      obtained: {
        ten[9]: {Rarity.COMMON},
      },
    );
    for (final id in ten.take(4)) {
      expect(slot(id), findsOneWidget);
    }
    for (final id in ten.skip(4)) {
      expect(slot(id), findsNothing);
    }
    final more = find.byKey(const ValueKey('dungeon-loot-more'));
    expect(more, findsOneWidget);
    expect(find.descendant(of: more, matching: find.text('+6')), findsOne);
    expect(tester.getSize(more), const Size(26, 26));
    // a piece past the cut still counts
    expect(find.text('1/${pairs(ten, d: mineId)}'), findsOneWidget);
  });

  testWidgets('+N lists one gear card per unique with a pip per rarity', (
    tester,
  ) async {
    final ids = ten;
    final had = {
      ids[1]: {Rarity.UNCOMMON},
      ids[3]: {Rarity.UNCOMMON, Rarity.RARE},
      ids[8]: {Rarity.COMMON},
    };
    final taps = await pumpBanner(
      tester,
      dungeonId: mineId,
      uniques: ten,
      obtained: had,
    );

    await tester.tap(find.byKey(const ValueKey('dungeon-loot-more')));
    await tester.pumpAndSettle();
    expect(taps, isEmpty);

    final sheet = find.byType(DungeonUniquesList);
    expect(sheet, findsOneWidget);
    // titled with every rarity had out of all there are, then how many are
    // had at their best rarity
    final got = ids.fold(
      0,
      (n, id) =>
          n +
          mine
              .dropRaritiesOf(id)
              .where((r) => had[id]?.contains(r) ?? false)
              .length,
    );
    final done = ids.where((id) {
      final best = mine.dropRaritiesOf(id).last;
      return (had[id] ?? {}).any((r) => r.index >= best.index);
    }).length;
    expect(
      find.descendant(
        of: sheet,
        matching: find.text(
          'The Grainery uniques · $got/${pairs(ids, d: mineId)}',
        ),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: sheet,
        matching: find.text('Best rarity: $done/${ids.length}'),
      ),
      findsOneWidget,
    );
    final scrollable = find.descendant(
      of: sheet,
      matching: find.byType(Scrollable),
    );
    for (final id in ids) {
      final drops = mine.dropRaritiesOf(id);
      final card = find.byKey(ValueKey('dungeon-unique-${id.name}'));
      await tester.scrollUntilVisible(card, 60, scrollable: scrollable);
      final got = had[id] ?? <Rarity>{};
      Finder inCard(Finder f) => find.descendant(of: card, matching: f);
      EquipmentPickerCard picker() => tester.widget<EquipmentPickerCard>(
        find.descendant(of: card, matching: find.byType(EquipmentPickerCard)),
      );
      // starts on the highest rarity there is to show
      expect(picker().item.id, id);
      expect(
        picker().item.quality,
        {...drops, ...got}.reduce((a, b) => a.index > b.index ? a : b),
      );
      expect(inCard(find.text(id.definition.name)), findsOneWidget);
      expect(
        inCard(find.byKey(const ValueKey('equipment-card-slot'))),
        findsOneWidget,
      );
      // an icon per rarity it drops at, checked when had
      expect(
        inCard(find.byKey(const ValueKey('dungeon-unique-check'))),
        findsNWidgets(got.length),
        reason: id.name,
      );
      // tapping one previews the piece at that rarity
      for (final rarity in drops) {
        final icon = inCard(
          find.byKey(ValueKey('dungeon-unique-${id.name}-${rarity.name}')),
        );
        expect(icon, findsOneWidget, reason: '${id.name} ${rarity.name}');
        await tester.tap(icon);
        await tester.pump();
        expect(picker().item.quality, rarity, reason: id.name);
      }
    }
  });

  testWidgets('the dungeon\'s scene fills the card, as the map\'s preview '
      'is filled', (tester) async {
    await pumpBanner(tester);
    final artInk = find.byKey(const ValueKey('dungeon-banner-art'));
    final art = tester.widget<Ink>(artInk).decoration! as BoxDecoration;
    final image = art.image!;
    expect(
      (image.image as AssetImage).assetName,
      DungeonId.GRAINERY.definition.iconAsset,
    );
    expect(image.fit, BoxFit.cover);
    expect(image.filterQuality, FilterQuality.none);
    // the art fills the whole card, not a sprite in a frame
    expect(tester.getSize(artInk), tester.getSize(find.byType(DungeonBanner)));
    expect(
      find.byWidgetPredicate((w) => w is IconRenderer<DungeonId>),
      findsNothing,
    );
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    // nothing running here, so no progress along the foot
    expect(find.byKey(const ValueKey('dungeon-banner-progress')), findsNothing);
  });

  testWidgets('the whole card is one button that reads its state', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final uniques = mine.uniques;
    expect(uniques, hasLength(5));
    final taps = await pumpBanner(
      tester,
      dungeonId: mineId,
      uniques: uniques,
      obtained: {
        uniques[0]: {Rarity.RARE},
        uniques[1]: {Rarity.UNCOMMON},
      },
    );

    expect(
      find.bySemanticsLabel(
        'The Grainery, dungeon, combat level 13, '
        '2 of ${pairs(uniques, d: mineId)} unique drops collected, '
        '1 of 5 items at their best rarity',
      ),
      findsOneWidget,
    );
    final card = tester.getRect(find.byType(DungeonBanner));
    expect(card.height, greaterThanOrEqualTo(112));

    // each piece is a button of its own inside it
    expect(
      find.bySemanticsLabel(
        '${uniques[0].definition.name}, collected at its best rarity',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '${uniques[1].definition.name}, collected, Rare still to find',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('${uniques[2].definition.name}, not collected'),
      findsOneWidget,
    );

    // the name and the art on the right both go in
    await tester.tap(find.text('The Grainery'));
    final card2 = tester.getRect(find.byType(DungeonBanner));
    await tester.tapAt(card2.centerRight - const Offset(24, 0));
    expect(taps, ['tap', 'tap']);

    semantics.dispose();
  });

  testWidgets('the level reads green when met and the shortfall colour when '
      'not', (tester) async {
    Color levelColor() => tester
        .widget<Text>(find.byKey(const ValueKey('dungeon-banner-level')))
        .style!
        .color!;

    await pumpBanner(tester);
    final context = tester.element(find.byType(DungeonBanner));
    expect(levelColor(), context.gameColors.levelEasy);

    await pumpBanner(tester, levelMet: false);
    expect(levelColor(), context.gameColors.levelHard);
  });

  testWidgets('a locked banner names its key holder and opens nothing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final taps = await pumpBanner(
      tester,
      locked: true,
      keyHolder: 'Rotwood Scarecrow',
    );

    expect(find.byKey(const ValueKey('dungeon-banner-locked')), findsOneWidget);
    expect(find.text('Key drops from Rotwood Scarecrow'), findsOneWidget);
    // the scene goes to a black silhouette, dim
    final art = tester.widget<Ink>(
      find.byKey(const ValueKey('dungeon-banner-art')),
    );
    final image = (art.decoration! as BoxDecoration).image!;
    expect(image.colorFilter, isNotNull);
    expect(image.opacity, lessThan(1));
    // obscured like an unfound entity: no name, no loot
    expect(find.text('???'), findsOneWidget);
    expect(slot(grainery.first), findsNothing);

    await tester.tap(find.byKey(const ValueKey('dungeon-banner-tap')));
    await tester.pump();
    expect(taps, isEmpty);
    expect(
      find.bySemanticsLabel(
        RegExp('locked, its key drops from Rotwood Scarecrow'),
      ),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('an open banner wears no lock', (tester) async {
    await pumpBanner(tester);
    expect(find.byKey(const ValueKey('dungeon-banner-locked')), findsNothing);
    final art = tester.widget<Ink>(
      find.byKey(const ValueKey('dungeon-banner-art')),
    );
    expect((art.decoration! as BoxDecoration).image!.colorFilter, isNull);
  });

  testWidgets('the banner wears the zone it stands in', (tester) async {
    BoxDecoration ink(String key) =>
        tester.widget<Ink>(find.byKey(ValueKey(key))).decoration!
            as BoxDecoration;
    BoxDecoration card() => ink('dungeon-banner-art');

    final seen = <Color>{};
    for (final palette in [ZonePalette.meadow, ZonePalette.saltwind]) {
      await pumpBanner(tester, palette: palette);
      // the app's theme eases from one zone's to the next
      await tester.pumpAndSettle();
      // the scrim is the zone's own background, heavy under the text and
      // clearing toward the art
      final scrim =
          (ink('dungeon-banner-scrim').gradient! as LinearGradient).colors;
      expect(scrim.first, palette.bg.withValues(alpha: 0.96));
      expect(scrim.last, palette.bg.withValues(alpha: 0.1));
      expect(card().color, palette.bg);
      expect(
        tester.widget<Text>(find.text('The Grainery')).style!.color,
        palette.text,
      );
      seen.add((card().border! as Border).top.color);
    }
    // the edge takes each zone's own scene colour
    expect(seen.length, 2);
  });
}
