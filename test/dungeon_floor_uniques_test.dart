import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/dungeons/dungeons.dart';

void main() {
  test('every floor lists only its own uniques, drawn from the dungeon\'s', () {
    var anyFloorLoot = false;
    for (final id in DungeonId.values.where((d) => d.isReal)) {
      final def = id.definition;
      for (var i = 0; i < def.entries.length; i++) {
        final floor = def.uniquesOnFloor(i);
        expect(def.uniques, containsAll(floor), reason: '${def.name} #$i');
        anyFloorLoot |= floor.isNotEmpty;
      }
      expect(def.uniquesOnFloor(def.entries.length), isEmpty);
    }
    expect(anyFloorLoot, isTrue);
  });
}
