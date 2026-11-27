import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// One line of an item's "Dropped by" list: an entity that can drop it,
/// where it stands, and whether the player has found it.
class DropSource {
  const DropSource({
    required this.entity,
    required this.zone,
    required this.level,
    required this.standing,
    required this.known,
    required this.visitable,
  });

  final EntityId entity;

  /// Where to find it: a zone where one stands found now, else the zone it
  /// lives in; null for one that stands in no zone (a dungeon's monsters).
  final ZoneId? zone;

  /// How hard it is, the number its tile reads as "Lv N": a fight's combat
  /// level, a node's defence.
  final int level;

  /// How many are found and still standing across the zones; 0 when none.
  final int standing;

  /// Whether the player can be told what it is: one they have ever found,
  /// a zone's permanent fixture, or one that stands in no zone.
  final bool known;

  /// Whether its screen can be opened: one stands in [zone] to open it on
  /// (found and standing, or a zone's permanent fixture).
  final bool visitable;
}
