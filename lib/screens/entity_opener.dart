import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

import '../catalogs/dungeons/dungeons.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// Opens an entity's, a dungeon's or an explore encounter's own screen from
/// anywhere, a dialog or the Map tab included.
///
/// Those screens live on the shell's Action tab: browsing the map never
/// stacks them, and only one entity screen is ever up, since they all read
/// the one entity the player is viewing. A dialog sits on the root navigator,
/// above the shell, and a zone screen is on the Map tab's, so neither can
/// reach the Action tab's navigator. The shell registers itself here
/// ([attach]) and does the opening; this is provided above the app so
/// anything can find it.
class EntityOpener {
  void Function(EntityId entity, ZoneId zone)? _handler;
  void Function(DungeonId dungeon)? _dungeonHandler;
  void Function(Route<void> route, ZoneId zone)? _routeHandler;

  /// Called by the shell while it is up.
  void attach(
    void Function(EntityId entity, ZoneId zone) handler, {
    void Function(DungeonId dungeon)? dungeon,
    void Function(Route<void> route, ZoneId zone)? route,
  }) {
    _handler = handler;
    _dungeonHandler = dungeon;
    _routeHandler = route;
  }

  /// Called by the shell as it goes, with the handler it attached.
  void detach(void Function(EntityId entity, ZoneId zone) handler) {
    if (!identical(_handler, handler)) return;
    _handler = null;
    _dungeonHandler = null;
    _routeHandler = null;
  }

  /// Whether a shell is up to open screens in.
  bool get canOpen => _handler != null;

  /// Closes any dialogs and opens [entity]'s screen in [zone]. False when
  /// there is no shell to open it in.
  bool open(EntityId entity, ZoneId zone) {
    final handler = _handler;
    if (handler == null) return false;
    handler(entity, zone);
    return true;
  }

  /// Opens [dungeon]'s floor list. False when there is no shell to open it
  /// in.
  bool openDungeon(DungeonId dungeon) {
    final handler = _dungeonHandler;
    if (handler == null) return false;
    handler(dungeon);
    return true;
  }

  /// Opens [route] - an explore encounter on a node, or a zone's
  /// exploration screen - for [zone]. False when there is no shell to open
  /// it in.
  bool openRoute(Route<void> route, ZoneId zone) {
    final handler = _routeHandler;
    if (handler == null) return false;
    handler(route, zone);
    return true;
  }

  /// The opener above [context], or null outside the app (a widget test
  /// that pumps one screen).
  static EntityOpener? maybeOf(BuildContext context) {
    try {
      return context.read<EntityOpener>();
    } on ProviderNotFoundException {
      return null;
    }
  }
}
