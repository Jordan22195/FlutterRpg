import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../catalogs/save_template.dart';
import '../data/save_slot_index.dart';
import '../data/skill_data.dart';
import '../game_session.dart';
import '../services/file_manager_service.dart';
import '../services/skill_service.dart';
import '../systems/save_template_builder.dart';

/// Boots a session from [rawSave], replacing whatever session is running.
typedef SaveBoot = void Function(Map<String, dynamic> rawSave);

/// The session the slot controller is currently writing for, as registered
/// by the app bootstrap.
class BoundSaveSession {
  /// The live save to write.
  final SaveGameData Function() save;

  /// Called once the session is about to be replaced: from then on it must
  /// not write its save, or it would land on top of whatever replaces it.
  final VoidCallback discard;

  const BoundSaveSession({required this.save, required this.discard});
}

/// Save slots: lists them, writes the running session into its slot, and
/// swaps the running session for another slot's.
///
/// Outlives every [GameSession]: it sits above the bootstrap, which binds
/// each session it builds. Swapping is a close-and-reopen - the outgoing
/// save is written with its action still running, and the incoming one
/// boots the same way a relaunch does, so any time it spent away is
/// settled as offline progress.
class SaveSlotController extends ChangeNotifier {
  final FileManagerService _files;
  final SaveSlotIndex _index;
  final SaveBoot _boot;
  final SkillService _skillService = SkillService();

  BoundSaveSession? _session;
  bool _busy = false;

  // the last session's closing write lands after the app has been torn
  // down; it still reaches disk, but there is nobody left to tell
  bool _disposed = false;

  SaveSlotController({
    required FileManagerService fileManagerService,
    required SaveSlotIndex index,
    required SaveBoot boot,
  }) : _files = fileManagerService,
       _index = index,
       _boot = boot;

  List<SaveSlotInfo> get slots => List.unmodifiable(_index.slots);
  String get activeSlotId => _index.activeSlotId;

  /// True while a swap, new save or reset is under way.
  bool get busy => _busy;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  void bindSession(BoundSaveSession session) => _session = session;

  void unbindSession(BoundSaveSession session) {
    if (identical(_session, session)) _session = null;
  }

  /// Writes [save] into its slot and refreshes the slot's summary.
  /// Keeps a copy of [raw], the active slot's save that failed to load, out
  /// of the way of the new game the bootstrap is about to start in its place.
  /// Without it the first autosave would overwrite the player's save for good.
  Future<void> preserveUnreadable(Map<String, dynamic> raw) =>
      _files.preserveUnreadable(activeSlotId, raw);

  Future<void> writeSave(SaveGameData save) async {
    final info = _index.slot(save.slotId);
    if (info != null) {
      info.lastPlayed = DateTime.now();
      info.totalLevel = _totalLevel(save);
    }
    await _files.saveSlot(save.slotId, save.toJson());
    await _files.saveIndex(_index);
    notifyListeners();
  }

  /// Sets [slotId]'s tag; blank clears it. Only the index changes, so it is
  /// safe on any slot, running or not.
  Future<void> setTag(String slotId, String tag) async {
    final info = _index.slot(slotId);
    if (info == null) return;
    final cleaned = tag.trim();
    info.tag = cleaned.length > SaveSlotInfo.maxTagLength
        ? cleaned.substring(0, SaveSlotInfo.maxTagLength)
        : cleaned;
    notifyListeners();
    await _files.saveIndex(_index);
  }

  /// Renames [slotId]. Blank leaves the name as it was: a save always has
  /// one. Only the index changes, so it is safe on any slot.
  Future<void> rename(String slotId, String name) async {
    final info = _index.slot(slotId);
    if (info == null) return;
    final cleaned = name.trim();
    if (cleaned.isEmpty) return;
    info.name = cleaned.length > SaveSlotInfo.maxNameLength
        ? cleaned.substring(0, SaveSlotInfo.maxNameLength)
        : cleaned;
    notifyListeners();
    await _files.saveIndex(_index);
  }

  /// Copies [slotId] into a new slot listed right after it, and returns the
  /// new slot's id (null when nothing was copied). The running save is
  /// copied as it stands now, not as it was last written; whichever save is
  /// running stays running.
  ///
  /// The copy is a snapshot: an action it was running is still running in
  /// it, so opening it later settles the time since as offline progress,
  /// the way switching back to any save does.
  Future<String?> duplicate(String slotId) async {
    if (_busy) return null;
    final source = _index.slot(slotId);
    if (source == null) return null;
    String? copied;
    await _run(() async {
      final session = _session;
      final live = slotId == _index.activeSlotId && session != null
          ? session.save()
          : null;
      final raw = live != null ? live.toJson() : await _files.loadSlot(slotId);
      // a deep copy, so nothing is shared with the source's own document
      final copy = jsonDecode(jsonEncode(raw)) as Map<String, dynamic>;
      final id = _index.nextSlotId();
      // an empty document is a slot that never saved; it stays one
      if (copy.isNotEmpty) copy['slotId'] = id;

      final info = SaveSlotInfo(
        id: id,
        name: _copyName(source.name),
        tag: source.tag,
        lastPlayed: live != null ? DateTime.now() : source.lastPlayed,
        totalLevel: live != null ? _totalLevel(live) : source.totalLevel,
      );
      _index.slots.insert(_index.slots.indexOf(source) + 1, info);
      await _files.saveSlot(id, copy);
      await _files.saveIndex(_index);
      copied = id;
    });
    return copied;
  }

  // "Main copy", then "Main copy 2" and on while that one is taken
  String _copyName(String name) {
    String fit(String suffix) {
      final room = SaveSlotInfo.maxNameLength - suffix.length;
      final base = name.length > room ? name.substring(0, room).trim() : name;
      return '$base$suffix';
    }

    final taken = {for (final s in _index.slots) s.name};
    var candidate = fit(' copy');
    for (var n = 2; taken.contains(candidate); n++) {
      candidate = fit(' copy $n');
    }
    return candidate;
  }

  /// Leaves the running save and boots [slotId]'s.
  Future<void> switchTo(String slotId) async {
    if (_busy || slotId == _index.activeSlotId) return;
    if (_index.slot(slotId) == null) return;
    await _run(() async {
      await _leaveActive();
      _index.activeSlotId = slotId;
      await _files.saveIndex(_index);
      _boot(await _files.loadSlot(slotId));
    });
  }

  /// Makes a new slot holding a fresh game and switches to it.
  Future<void> createSlot() async {
    if (_busy) return;
    await _run(() async {
      final id = _index.nextSlotId();
      await _openInNewSlot(
        _freshSave(id),
        name: 'Save ${_index.slots.length + 1}',
      );
    });
  }

  /// Makes a new slot holding a save built from [template] and switches to
  /// it. The debug level cap is not carried over, as it is to a fresh game:
  /// the save has to read at the template's levels.
  Future<void> createFromTemplate(SaveTemplate template) async {
    if (_busy) return;
    await _run(() async {
      final save = SaveTemplateBuilder().build(
        template,
        slotId: _index.nextSlotId(),
      );
      await _openInNewSlot(save, name: template.label, tag: 'From template');
    });
  }

  // lists and writes [save] as a new slot, then leaves the running save
  // for it
  Future<void> _openInNewSlot(
    SaveGameData save, {
    required String name,
    String tag = '',
  }) async {
    final raw = save.toJson();
    _index.slots.add(
      SaveSlotInfo(
        id: save.slotId,
        name: name,
        tag: tag,
        totalLevel: _totalLevel(save),
      ),
    );
    await _files.saveSlot(save.slotId, raw);

    await _leaveActive();
    _index.activeSlotId = save.slotId;
    await _files.saveIndex(_index);
    _boot(raw);
  }

  /// Throws the active slot's save away and boots a fresh game in it.
  Future<void> resetActive() async {
    if (_busy) return;
    await _run(() async {
      final id = _index.activeSlotId;
      final fresh = _freshSave(id);
      // the old session is discarded, not written: its save is what is
      // being thrown away
      _session?.discard();
      _session = null;
      _index.slot(id)
        ?..createdAt = DateTime.now()
        ..lastPlayed = DateTime.now()
        ..totalLevel = _totalLevel(fresh);
      await _files.saveSlot(id, fresh.toJson());
      await _files.saveIndex(_index);
      _boot(fresh.toJson());
    });
  }

  Future<void> _run(Future<void> Function() body) async {
    _busy = true;
    notifyListeners();
    try {
      await body();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  // stops the running session writing and writes it one last time, with
  // its action still marked running so coming back pays out the gap
  Future<void> _leaveActive() async {
    final session = _session;
    if (session == null) return;
    session.discard();
    _session = null;
    await writeSave(session.save());
  }

  // a fresh game for [slotId]. debug settings follow the player from save
  // to save, so a cap set up for testing still applies
  SaveGameData _freshSave(String slotId) {
    final factory = GameSessionFactory();
    final fresh = factory.newGame(
      factory.catalog1(),
      slotId: slotId,
      starterTools: true,
    );
    final current = _session?.save().debugSettings;
    if (current != null) {
      fresh.debugSettings.maxSkillLevel = current.maxSkillLevel;
    }
    return fresh;
  }

  int _totalLevel(SaveGameData save) {
    var total = 0;
    for (final entry in save.playerData.skillData.entries) {
      if (entry.key == SkillId.NULL) continue;
      total += _skillService.getLevel(entry.value);
    }
    return total;
  }
}
