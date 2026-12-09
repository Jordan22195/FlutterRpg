import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:rpg/catalogs/catalog_icons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/controllers/player_data_controller.dart';
import 'package:rpg/controllers/world_controller.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/game_session.dart';
import 'package:rpg/theme/hearth_theme.dart';
import 'package:rpg/theme/zone_palette.dart';
import 'package:rpg/utilities/image_resolver.dart';
import 'package:rpg/widgets/discovery_tile.dart';
import 'package:rpg/widgets/place_tile.dart';

/// A fishing spot's tile reads the Fishing level it asks for, not its
/// defence. The defence is only what a cast rolls against (the pond's is 2,
/// its gate 1), so showing it as "Lv N" beside the Fishing icon told the
/// player a requirement that does not exist.
void main() {
  final spots = [
    for (final id in EntityId.values)
      if (id.definition case final FishingEntityDefinition def) (id, def),
  ];

  test('the catalog has spots whose defence and gate differ', () {
    // without one, every assertion below would pass on the old code too
    expect(spots, isNotEmpty);
    expect(spots.where((s) => s.$2.defence != s.$2.requiredLevel), isNotEmpty);
  });

  test('every fishing spot displays its Fishing requirement', () {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    final world = session.worldController;

    for (final (id, def) in spots) {
      expect(def.displayLevel, def.requiredLevel, reason: id.name);
      final spot = id.build() as EncounterEntity;
      expect(world.entityLevel(spot), def.requiredLevel, reason: id.name);
      expect(world.entityLevel(spot), world.requiredLevelFor(id));
    }

    // nothing else moved: a fight reads its combat level, a tree its
    // defence (which is also its gate)
    final queen = EntityId.GOBLIN_QUEEN.definition as CombatEntityDefinition;
    expect(
      world.entityLevel(EntityId.GOBLIN_QUEEN.build() as EncounterEntity),
      queen.level,
    );
    final tree = EntityId.TREE.build() as EncounterEntity;
    expect(world.entityLevel(tree), tree.defence);

    session.actionTimingController.stop();
    session.dispose();
  });

  testWidgets('the pond tile shows Lv 1 by the Fishing icon, not its defence', (
    tester,
  ) async {
    final factory = GameSessionFactory();
    final catalogs = factory.catalog1();
    final session = factory.create(
      save: factory.newGame(catalogs),
      catalogs: catalogs,
      vsync: const TestVSync(),
    );
    registerCatalogIconResolvers();
    EnumImageProviderLookup.register<SkillId>(SkillController.imageProviderFor);

    const id = EntityId.TRANQUIL_POND;
    final def = id.definition as FishingEntityDefinition;
    // the fixture has to show the bug: a pond whose defence is its gate
    // proves nothing
    expect(def.defence, isNot(def.requiredLevel));

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WorldController>.value(
            value: session.worldController,
          ),
          ChangeNotifierProvider<PlayerDataController>.value(
            value: session.playerDataController,
          ),
        ],
        child: MaterialApp(
          theme: hearthTheme(ZonePalette.forest),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 140,
                child: DiscoveryTile(entity: id.build() as EncounterEntity),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final line = tester.widget<PlaceLine>(find.byType(PlaceLine));
    expect(line.skills, [SkillId.FISHING]);
    expect(line.level, def.requiredLevel);
    expect(line.level, isNot(def.defence));

    session.actionTimingController.stop();
    session.dispose();
  });
}
