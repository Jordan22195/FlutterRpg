import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/catalogs/entities/definition/combat_entity_definition.dart';
import 'package:rpg/catalogs/entities/entity_id.dart';
import 'package:rpg/catalogs/enchantments/enchantment_catalog.dart';
import 'package:rpg/catalogs/items/items.dart';
import 'package:rpg/catalogs/recipes/recipe_catalog.dart';
import 'package:rpg/data/item_drop_type.dart';

void main() {
  test('dump item uses', () {
    final uses = <ItemId, Set<String>>{};
    for (final r in RecipeCatalog().recipes) {
      for (final i in r.inputs.keys) {
        (uses[i] ??= {}).add(r.skill.name.toLowerCase());
      }
    }
    for (final r in EnchantmentCatalog().recipes) {
      for (final i in r.inputs.keys) {
        (uses[i] ??= {}).add('enchanting');
      }
    }
    final junk = <ItemId>{};
    for (final id in EntityId.values) {
      if (id.definition case final CombatEntityDefinition d) {
        for (final j in d.archetype.junk.flattened) {
          junk.add(j.id);
        }
      }
    }
    final b = StringBuffer();
    for (final i in ItemId.values) {
      final u = uses[i] ?? {};
      final tags = <String>[
        ...u,
        if (junk.contains(i) && u.isEmpty) 'junk',
        if (i.definition is EquipmentItemDefinition) 'gear',
      ];
      b.writeln('${i.name}\t${i.definition.name}\t${tags.join(",")}');
    }
    File('/private/tmp/claude-501/s/048736313612/scratchpad/item_uses.tsv')
        .writeAsStringSync(b.toString());
  });
}
