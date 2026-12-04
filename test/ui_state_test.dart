import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/dungeons/dungeons.dart';
import 'package:rpg/catalogs/entities/entities.dart';
import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/data/ui_state.dart';

// Saves from before the Action tab kept the tab as an index into a bar of
// Map, Skills, Inventory, Gear, Settings, and every screen on the map tab.
void main() {
  group('a save from before the Action tab', () {
    test('keeps the tab it was on', () {
      ShellTab tabOf(int index) => UiState.fromJson({'tabIndex': index}).tab;
      expect(tabOf(0), ShellTab.map);
      expect(tabOf(1), ShellTab.skills);
      expect(tabOf(2), ShellTab.inventory);
      expect(tabOf(3), ShellTab.gear);
      expect(tabOf(4), ShellTab.settings);
      // while a Queue tab sat at 4, Settings was 5
      expect(tabOf(5), ShellTab.settings);
    });

    test('moves an entity screen to the Action tab', () {
      final ui = UiState.fromJson({
        'tabIndex': 0,
        'mapRouteStack': ['explore', 'crafting'],
      });
      expect(ui.tab, ShellTab.action);
      expect(ui.actionTarget, UiState.actionEntity);
      expect(ui.mapZone, isNull);
    });

    test('moves a dungeon floor to the Action tab as its dungeon', () {
      final ui = UiState.fromJson({
        'tabIndex': 0,
        'mapRouteStack': ['dungeon', 'encounter'],
        'dungeonId': DungeonId.SPIDER_DEN.name,
        'dungeonSlot': 2,
      });
      expect(ui.tab, ShellTab.action);
      expect(ui.actionTarget, 'dungeon:${DungeonId.SPIDER_DEN.name}');
    });

    test('moves an explore encounter to the Action tab', () {
      final ui = UiState.fromJson({
        'tabIndex': 0,
        'mapRouteStack': ['explore', 'explore-node'],
        'exploreTarget': 'node:SOMEWHERE',
      });
      expect(ui.actionTarget, 'node:SOMEWHERE');
    });

    test('leaves another tab on stage', () {
      final ui = UiState.fromJson({
        'tabIndex': 2,
        'mapRouteStack': ['explore', 'shop'],
      });
      expect(ui.tab, ShellTab.inventory);
      expect(ui.actionTarget, UiState.actionEntity);
    });

    test('with only the map open stays on the map', () {
      final ui = UiState.fromJson({'tabIndex': 0, 'mapRouteStack': []});
      expect(ui.tab, ShellTab.map);
      expect(ui.actionTarget, isEmpty);
    });
  });

  test('recent entities keep the newest five, newest first', () {
    final ui = UiState();
    final ids = EntityId.values.where((e) => e != EntityId.NULL).take(6);
    for (final id in ids) {
      ui.noteRecent(id, ZoneId.TUTORIAL_FARM);
    }
    // opening one again brings it to the front without a duplicate
    ui.noteRecent(ids.elementAt(3), ZoneId.TUTORIAL_FARM);

    final recents = ui.recents.map((r) => r.entity).toList();
    expect(recents, [
      ids.elementAt(3),
      ids.elementAt(5),
      ids.elementAt(4),
      ids.elementAt(2),
      ids.elementAt(1),
    ]);
  });

  test('a name that no longer exists is dropped from the recents', () {
    final ui = UiState.fromJson({
      'tab': 'action',
      'recentEntities': ['TUTORIAL_FARM:ANVIL', 'NOWHERE:ANVIL', 'BAD'],
    });
    expect(ui.recents.map((r) => r.entity), [EntityId.ANVIL]);
  });
}
