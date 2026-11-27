import '../catalogs/items/items.dart';
import 'ObjectStack.dart';
import 'skill_data.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zone_id.dart';

class EncounterActionResult {
  Map<SkillId, double> xp = {};
  List<ObjectStack> items = [];

  /// What the action killed, by kind. Set on every path that takes an
  /// entity down - one at a time in normal play, a whole batch when an
  /// offline settle resolves many actions in one fire.
  List<ObjectStack<EntityId>> entitiesDefeated = [];

  /// Equipment produced by the action. Kept apart from [items] because an
  /// instance carries its own quality and never stacks.
  List<EquipmentItem> equipment = [];

  bool enemyDied = false;
  int damageDone = 0;

  /// How many a single live swing took down: one, or more when a heavy
  /// swing at a node runs on into the ones behind it.
  int kills = 0;

  /// Damage a live swing had left after its last whole kill, which the next
  /// one stands up already cut by.
  int overflowCarry = 0;

  /// How many times a fishing cast rolled the catch table: one for landing,
  /// one more for each pool's worth of overkill. Zero on a miss.
  int catches = 0;

  /// The swing rolled the top of its range. For a fishing cast that is the
  /// most fish a cast can land, which a range of damage rolls reaches - and
  /// only when that is more than one.
  bool maxHit = false;

  /// The top of the swing's damage range — what a max hit deals. A hit is
  /// rolled evenly from 1 up to this, so half of one more than it is the
  /// average hit. Zero for an action that rolls no range.
  int maxRoll = 0;

  /// How many actions this result accounts for. A batch settling time away
  /// reports what it actually did, which is not always the count it was
  /// handed: materials run out, a fire goes out, a node is stripped.
  int actionsPerformed = 0;

  /// The fight killed the player. Only a batch settling time away sets it -
  /// live, the frame loop notices a death the moment the swing lands.
  bool playerDied = false;

  /// The batch stopped after [actionsPerformed] and handed the rest of its
  /// stretch back to the loop: a cook tick that spent itself lighting the
  /// fire. An offline settle charges only the share reported.
  bool handedOff = false;
}

/// What one explore action turned up.
class ExploreResult {
  /// Entities discovered, in the order they were found.
  final List<ObjectStack<EntityId>> entities = [];

  /// Items found, already credited to the player and the zone tally.
  final List<ObjectStack<ItemId>> items = [];

  /// Exploration xp awarded. Only the first find is worth xp, so this is
  /// the xp of [entities].first and nothing else.
  double xp = 0;

  /// How many finds the action rolled — 1 plus whatever the player's
  /// exploration level over the zone earned.
  int findCount = 0;

  /// How many explores this result accounts for. A zone with nothing left to
  /// find reports none, however many the settle handed it.
  int actionsPerformed = 0;

  /// The neighbour a path found by this explore leads to, now waiting in
  /// the zone as a path tile. Null when none turned up.
  ZoneId? pathFound;
}
