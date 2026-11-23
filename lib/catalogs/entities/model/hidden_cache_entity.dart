import 'package:rpg/catalogs/entities/definition/hidden_cache_entity_definition.dart';
import 'package:rpg/catalogs/entities/model/entity.dart';

/// The hidden caches found in a zone and not yet opened. [count] stacks
/// with every find; opening them all takes the tile away until the next.
class HiddenCacheEntity extends Entity {
  int count;

  HiddenCacheEntity({required super.id, this.count = 1});

  @override
  HiddenCacheEntityDefinition get definition =>
      id.definition as HiddenCacheEntityDefinition;

  @override
  Map<String, dynamic> toJson() {
    final json = super.toJson();
    json['count'] = count;
    return json;
  }

  void readCacheStateFromJson(Map<String, dynamic> json) {
    final rawCount = json['count'];
    if (rawCount is int) count = rawCount;
  }
}
