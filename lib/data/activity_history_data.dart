import '../catalogs/dungeons/dungeon_id.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../catalogs/zones/zones.dart';
import 'bound_action.dart';
import 'skill_data.dart';

/// What identifies one run of an action: two stretches with the same key
/// are the same activity, and a different key starts a new log entry.
///
/// A dungeon is one activity across all its floors and members, so its key
/// names the dungeon rather than the entity being fought.
class ActivityKey {
  final BoundActionKind kind;
  final ZoneId zoneId;
  final EntityId entityId;
  final String recipeId;
  final DungeonId dungeonId;

  /// The skill the action trains. Not part of the identity - it follows
  /// from the rest - but carried so the log can say what was done.
  final SkillId skill;

  const ActivityKey({
    required this.kind,
    this.zoneId = ZoneId.NULL,
    this.entityId = EntityId.NULL,
    this.recipeId = '',
    this.dungeonId = DungeonId.NULL,
    this.skill = SkillId.NULL,
  });

  bool sameActivity(ActivityKey other) =>
      kind == other.kind &&
      zoneId == other.zoneId &&
      entityId == other.entityId &&
      recipeId == other.recipeId &&
      dungeonId == other.dungeonId;
}

/// One run of one action: where, for how long, and everything it paid out
/// and used up. The same tallies the offline progress report keeps (see
/// [OfflineProgressReport]), flattened to counts so they can be saved.
class ActivityLogEntry {
  final ActivityKey key;

  /// When the first stretch of it was recorded, and the last.
  DateTime startedAt;
  DateTime endedAt;

  /// Time the action loop spent on it, online and offline together.
  int activeMicros = 0;

  /// The share of [activeMicros] paid out by an offline settle.
  int offlineMicros = 0;

  /// Actions performed.
  int actionCount = 0;

  Map<SkillId, double> xp = {};

  /// Items gained, equipment counted by its item id.
  Map<ItemId, int> items = {};

  /// Entities the action took down: kills and gathered nodes alike.
  Map<EntityId, int> entitiesDefeated = {};

  /// Entities exploring turned up.
  Map<EntityId, int> entitiesFound = {};

  /// Potions drunk while it ran.
  Map<ItemId, int> potionsUsed = {};

  /// Food eaten while it ran, by hand or by the auto-eater.
  Map<ItemId, int> foodEaten = {};

  /// Deaths while it ran, and the last thing that did it.
  int deaths = 0;
  EntityId? killedBy;

  ActivityLogEntry({
    required this.key,
    required this.startedAt,
    DateTime? endedAt,
  }) : endedAt = endedAt ?? startedAt;

  Duration get activeTime => Duration(microseconds: activeMicros);
  Duration get offlineTime => Duration(microseconds: offlineMicros);

  int get totalDefeated => entitiesDefeated.values.fold(0, (a, b) => a + b);
  int get totalItems => items.values.fold(0, (a, b) => a + b);
  int get totalPotions => potionsUsed.values.fold(0, (a, b) => a + b);
  int get totalFood => foodEaten.values.fold(0, (a, b) => a + b);
  double get totalXp => xp.values.fold(0.0, (a, b) => a + b);

  Map<String, dynamic> toJson() => {
    'kind': key.kind.name,
    if (key.zoneId != ZoneId.NULL) 'zone': key.zoneId.name,
    if (key.entityId != EntityId.NULL) 'entity': key.entityId.name,
    if (key.recipeId.isNotEmpty) 'recipe': key.recipeId,
    if (key.dungeonId != DungeonId.NULL) 'dungeon': key.dungeonId.name,
    if (key.skill != SkillId.NULL) 'skill': key.skill.name,
    'start': startedAt.toIso8601String(),
    'end': endedAt.toIso8601String(),
    'active': activeMicros,
    if (offlineMicros > 0) 'offline': offlineMicros,
    'actions': actionCount,
    if (xp.isNotEmpty) 'xp': {for (final e in xp.entries) e.key.name: e.value},
    if (items.isNotEmpty) 'items': _counts(items),
    if (entitiesDefeated.isNotEmpty) 'defeated': _counts(entitiesDefeated),
    if (entitiesFound.isNotEmpty) 'found': _counts(entitiesFound),
    if (potionsUsed.isNotEmpty) 'potions': _counts(potionsUsed),
    if (foodEaten.isNotEmpty) 'food': _counts(foodEaten),
    if (deaths > 0) 'deaths': deaths,
    if (killedBy != null) 'killedBy': killedBy!.name,
  };

  /// Null when [json] is not a usable entry - an unknown kind or missing
  /// start - so one bad entry drops rather than failing the save load.
  /// Ids that no longer parse are dropped from the tallies.
  static ActivityLogEntry? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final kind = BoundActionKind.values.asNameMap()[json['kind']];
    final start = _date(json['start']);
    if (kind == null || start == null) return null;
    final key = ActivityKey(
      kind: kind,
      zoneId: _str(json['zone'], ZoneId.byName) ?? ZoneId.NULL,
      entityId: _str(json['entity'], _entity) ?? EntityId.NULL,
      recipeId: json['recipe'] is String ? json['recipe'] as String : '',
      dungeonId: _str(json['dungeon'], _dungeon) ?? DungeonId.NULL,
      skill: _str(json['skill'], _skill) ?? SkillId.NULL,
    );
    final entry = ActivityLogEntry(
      key: key,
      startedAt: start,
      endedAt: _date(json['end']) ?? start,
    );
    entry.activeMicros = _int(json['active']);
    entry.offlineMicros = _int(json['offline']);
    entry.actionCount = _int(json['actions']);
    final rawXp = json['xp'];
    if (rawXp is Map) {
      for (final e in rawXp.entries) {
        final skill = e.key is String ? _skill(e.key as String) : null;
        final value = e.value;
        if (skill != null && value is num) entry.xp[skill] = value.toDouble();
      }
    }
    entry.items = _readCounts(json['items'], ItemId.byName);
    entry.entitiesDefeated = _readCounts(json['defeated'], _entity);
    entry.entitiesFound = _readCounts(json['found'], _entity);
    entry.potionsUsed = _readCounts(json['potions'], ItemId.byName);
    // absent on entries from before food was logged: none eaten
    entry.foodEaten = _readCounts(json['food'], ItemId.byName);
    entry.deaths = _int(json['deaths']);
    entry.killedBy = _str(json['killedBy'], _entity);
    return entry;
  }

  static Map<String, int> _counts<K extends Enum>(Map<K, int> map) => {
    for (final e in map.entries) e.key.name: e.value,
  };

  static Map<K, int> _readCounts<K>(Object? raw, K? Function(String) parse) {
    final out = <K, int>{};
    if (raw is! Map) return out;
    for (final e in raw.entries) {
      final key = e.key is String ? parse(e.key as String) : null;
      final value = e.value;
      if (key != null && value is int && value > 0) {
        out[key] = (out[key] ?? 0) + value;
      }
    }
    return out;
  }

  static K? _str<K>(Object? raw, K? Function(String) parse) =>
      raw is String ? parse(raw) : null;

  static int _int(Object? raw) => raw is int ? raw : 0;

  static DateTime? _date(Object? raw) =>
      raw is String ? DateTime.tryParse(raw) : null;
}

/// A save's activity log, oldest first. Bounded: past [maxEntries] the
/// oldest entries are dropped. The last entry is the one still being
/// added to, for as long as the same action keeps running.
class ActivityHistoryData {
  /// Most entries a save keeps.
  static const int maxEntries = 200;

  final List<ActivityLogEntry> entries;

  ActivityHistoryData([List<ActivityLogEntry>? entries])
    : entries = entries ?? [];

  ActivityLogEntry? get latest => entries.isEmpty ? null : entries.last;

  List<Map<String, dynamic>> toJson() => [
    for (final entry in entries) entry.toJson(),
  ];

  /// An empty log for a save from before activity history, or one whose
  /// block can't be read; unreadable entries are skipped.
  factory ActivityHistoryData.fromJson(Object? json) {
    if (json is! List) return ActivityHistoryData();
    final entries = [
      for (final raw in json)
        if (ActivityLogEntry.tryFromJson(raw) case final entry?) entry,
    ];
    if (entries.length > maxEntries) {
      entries.removeRange(0, entries.length - maxEntries);
    }
    return ActivityHistoryData(entries);
  }
}

final Map<String, EntityId> _entities = EntityId.values.asNameMap();
final Map<String, DungeonId> _dungeons = DungeonId.values.asNameMap();
final Map<String, SkillId> _skills = SkillId.values.asNameMap();

EntityId? _entity(String name) => _entities[name];
DungeonId? _dungeon(String name) => _dungeons[name];
SkillId? _skill(String name) => _skills[name];
