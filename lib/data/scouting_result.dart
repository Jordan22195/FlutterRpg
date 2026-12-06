import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import 'ObjectStack.dart';

/// What using a scouting map delivered: the zone it covered, how many
/// explores' worth it carried (none now), and the stock it added by
/// entity.
class ScoutingResult {
  final ZoneId zone;
  final int explores;
  final List<ObjectStack<EntityId>> entities;

  const ScoutingResult({
    required this.zone,
    required this.explores,
    required this.entities,
  });

  /// The damage landed nothing anyone can see.
  bool get isEmpty => entities.isEmpty;
}
