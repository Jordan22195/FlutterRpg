import '../catalogs/dungeons/dungeons.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/zones/zones.dart';

/// The shell's bottom tabs, in bar order. Saved by name, so the bar can be
/// reordered without sending an old save to the wrong tab.
enum ShellTab { action, map, skills, inventory, gear, settings }

/// Which screen the player was looking at, serialized with the save so a
/// force-closed app reopens where it left off.
///
/// Two tabs keep more than their root:
/// - the Map tab is for browsing, and keeps only the zone it was open on
///   ([mapZone]);
/// - the Action tab shows what is being done, and keeps one key for the
///   screen it was on ([actionTarget]). Which dungeon floor is in view is
///   not saved: the run knows which floor it is on.
class UiState {
  ShellTab tab;

  /// The zone the Map tab had open over the map, or null for the map
  /// itself.
  ZoneId? mapZone;

  /// What the Action tab was showing: [actionEntity], [actionExploration],
  /// 'dungeon:ID', 'node:NAME' or 'path:ZONE'; '' for its own idle screen.
  String actionTarget;

  /// The zone the Action tab's screen belongs to, or null.
  ZoneId? actionZone;

  /// The entity screens opened lately, newest first, as 'ZONE:ENTITY'
  /// keys: the Action tab's idle screen offers them again.
  List<String> recentEntities;

  /// [actionTarget] for the player's viewed entity, whatever its kind.
  static const String actionEntity = 'entity';

  /// [actionTarget] for the zone-wide exploration screen.
  static const String actionExploration = 'exploration';

  /// How many [recentEntities] are kept.
  static const int recentLimit = 5;

  UiState({
    this.tab = ShellTab.map,
    this.mapZone,
    this.actionTarget = '',
    this.actionZone,
    List<String>? recentEntities,
  }) : recentEntities = recentEntities ?? [];

  /// Puts [entity] in [zone] at the head of [recentEntities].
  void noteRecent(EntityId entity, ZoneId zone) {
    final key = '${zone.name}:${entity.name}';
    recentEntities
      ..remove(key)
      ..insert(0, key);
    if (recentEntities.length > recentLimit) {
      recentEntities.removeRange(recentLimit, recentEntities.length);
    }
  }

  /// [recentEntities] read back, skipping keys that name nothing anymore.
  List<({ZoneId zone, EntityId entity})> get recents => [
    for (final key in recentEntities)
      if (_parseRecent(key) case final r?) r,
  ];

  static ({ZoneId zone, EntityId entity})? _parseRecent(String key) {
    final i = key.indexOf(':');
    if (i < 0) return null;
    final zone = ZoneId.values.asNameMap()[key.substring(0, i)];
    final entity = EntityId.values.asNameMap()[key.substring(i + 1)];
    if (zone == null || entity == null) return null;
    return (zone: zone, entity: entity);
  }

  Map<String, dynamic> toJson() {
    return {
      'tab': tab.name,
      'mapZone': mapZone?.name ?? '',
      'actionTarget': actionTarget,
      'actionZone': actionZone?.name ?? '',
      'recentEntities': recentEntities,
    };
  }

  // ui state is cosmetic: anything malformed falls back to defaults
  // (open on the map tab) rather than failing the whole save load
  factory UiState.fromJson(Map<String, dynamic> json) {
    final rawTab = json['tab'];
    final rawRecent = json['recentEntities'];
    final state = UiState(
      tab: rawTab is String
          ? ShellTab.values.asNameMap()[rawTab] ?? ShellTab.map
          : _legacyTab(json['tabIndex']),
      mapZone: _zone(json['mapZone']),
      actionTarget: json['actionTarget'] is String
          ? json['actionTarget'] as String
          : '',
      actionZone: _zone(json['actionZone']),
      recentEntities: rawRecent is List
          ? rawRecent.whereType<String>().toList()
          : null,
    );
    if (rawTab is! String) _readLegacyStack(json, state);
    return state;
  }

  static ZoneId? _zone(Object? raw) =>
      raw is String ? ZoneId.values.asNameMap()[raw] : null;

  /// Saves from before the Action tab stored the tab as its index in a bar
  /// of Map, Skills, Inventory, Gear, Settings - or, while a Queue tab sat
  /// at 4, with Settings at 5.
  static ShellTab _legacyTab(Object? raw) => switch (raw) {
    1 => ShellTab.skills,
    2 => ShellTab.inventory,
    3 => ShellTab.gear,
    4 || 5 => ShellTab.settings,
    _ => ShellTab.map,
  };

  /// Those saves kept the map tab's whole route stack, every activity
  /// screen on it. Whatever was on top of the zone is the Action tab's now,
  /// and a player who was on the map tab lands on the Action tab to see it;
  /// the map itself is left on the map.
  static void _readLegacyStack(Map<String, dynamic> json, UiState state) {
    final rawStack = json['mapRouteStack'];
    if (rawStack is! List) return;
    final rawDungeon = json['dungeonId'];
    final rawExplore = json['exploreTarget'];
    final dungeon = rawDungeon is String
        ? DungeonId.values.asNameMap()[rawDungeon]
        : null;

    final stack = rawStack.whereType<String>().toList();
    // a dungeon's floor is an encounter above it: the dungeon is the screen
    // to rebuild, and the run puts its floor back on top
    String target =
        stack.contains('dungeon') && dungeon != null && dungeon.isReal
        ? 'dungeon:${dungeon.name}'
        : '';
    for (final name in stack.reversed) {
      if (target.isNotEmpty) break;
      target = switch (name) {
        'encounter' ||
        'crafting' ||
        'enchanting' ||
        'firepit' ||
        'shop' => actionEntity,
        'explore-node' when rawExplore is String => rawExplore,
        'zone-exploration' => actionExploration,
        _ => '',
      };
    }
    if (target.isEmpty) return;
    state.actionTarget = target;
    if (state.tab == ShellTab.map) state.tab = ShellTab.action;
  }
}
