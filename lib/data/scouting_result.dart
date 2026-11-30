import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';
import 'ObjectStack.dart';
import 'explore_target.dart';

/// What using a scouting map delivered: the zone it covered, how many
/// explores' worth of damage it carried, the stock that damage added by
/// entity, and every node or road it brought down.
class ScoutingResult {
  final ZoneId zone;
  final int explores;
  final List<ObjectStack<EntityId>> entities;
  final List<NodeEvent> events;

  const ScoutingResult({
    required this.zone,
    required this.explores,
    required this.entities,
    this.events = const [],
  });

  /// The damage landed nothing anyone can see.
  bool get isEmpty => entities.isEmpty && events.isEmpty;
}
