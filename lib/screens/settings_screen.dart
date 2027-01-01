import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:rpg/catalogs/save_template.dart';
import 'package:rpg/controllers/save_slot_controller.dart';
import 'package:rpg/controllers/settings_controller.dart';
import 'package:rpg/data/save_slot_index.dart';
import 'package:rpg/screens/activity_history_screen.dart';
import 'package:rpg/widgets/time_stats_section.dart';

/*
settings screen contents:
-header with title
-saves section: every save slot (tap to switch, tag chip beside the name,
 3-dot menu to rename, change the tag or duplicate), new save, reset the
 current save (confirms first), and this save's activity history
-time played section: where this save's time went (TimeStatsSection)
-debug section, debug builds only: new save from a template, max skill
 level cap
*/

enum _SlotAction { rename, changeTag, duplicate }

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// Whether the debug section is drawn: always in debug builds, and in
  /// release builds compiled with `--dart-define=DEBUG_SETTINGS=true`, which
  /// tools/release_ios.sh passes for TestFlight.
  static const bool showDebugSettings =
      kDebugMode || bool.fromEnvironment('DEBUG_SETTINGS');

  /// The cap a freshly switched-on max skill level starts at.
  static const int defaultSkillLevelCap = 10;

  static const int _topSkillLevel = 99;

  Future<void> _confirmReset(
    BuildContext context,
    SaveSlotController saves,
    String saveName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Start $saveName over?'),
        content: const Text(
          'All progress in this save is deleted: skills, items, gear and '
          'unlocked areas. Other saves are not touched. This cannot be '
          'undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const ValueKey('new-game-confirm'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Start over'),
          ),
        ],
      ),
    );
    if (confirmed == true) saves.resetActive();
  }

  static String _lastPlayedLabel(DateTime? at) {
    if (at == null) return 'Never played';
    final ago = DateTime.now().difference(at);
    if (ago.inMinutes < 1) return 'Played just now';
    if (ago.inHours < 1) return 'Played ${ago.inMinutes}m ago';
    if (ago.inDays < 1) return 'Played ${ago.inHours}h ago';
    return 'Played ${ago.inDays}d ago';
  }

  Widget _slotTile(
    BuildContext context,
    SaveSlotController saves,
    SaveSlotInfo slot,
  ) {
    final active = slot.id == saves.activeSlotId;
    // the running save's summary is only written on save; say what it is
    // doing rather than how long ago it was last written
    final played = active ? 'Playing now' : _lastPlayedLabel(slot.lastPlayed);

    return ListTile(
      key: ValueKey('settings-save-${slot.id}'),
      leading: Icon(
        active ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        color: active ? Theme.of(context).colorScheme.primary : null,
      ),
      title: Row(
        children: [
          Flexible(child: Text(slot.name, overflow: TextOverflow.ellipsis)),
          if (slot.tag.isNotEmpty) ...[
            const SizedBox(width: 8),
            _tagChip(context, slot),
          ],
        ],
      ),
      subtitle: Text('Total level ${slot.totalLevel} · $played'),
      trailing: PopupMenuButton<_SlotAction>(
        key: ValueKey('settings-save-menu-${slot.id}'),
        enabled: !saves.busy,
        tooltip: 'Save options',
        onSelected: (action) {
          switch (action) {
            case _SlotAction.rename:
              _rename(context, saves, slot);
            case _SlotAction.changeTag:
              _editTag(context, saves, slot);
            case _SlotAction.duplicate:
              saves.duplicate(slot.id);
          }
        },
        itemBuilder: (_) => const [
          PopupMenuItem(
            key: ValueKey('settings-save-rename'),
            value: _SlotAction.rename,
            child: Text('Rename'),
          ),
          PopupMenuItem(
            key: ValueKey('settings-save-change-tag'),
            value: _SlotAction.changeTag,
            child: Text('Change tag'),
          ),
          PopupMenuItem(
            key: ValueKey('settings-save-duplicate'),
            value: _SlotAction.duplicate,
            child: Text('Duplicate'),
          ),
        ],
      ),
      selected: active,
      enabled: !saves.busy,
      onTap: active ? null : () => saves.switchTo(slot.id),
    );
  }

  Widget _tagChip(BuildContext context, SaveSlotInfo slot) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: ValueKey('settings-save-tag-${slot.id}'),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        slot.tag,
        style: Theme.of(
          context,
        ).textTheme.labelSmall?.copyWith(color: scheme.onSecondaryContainer),
      ),
    );
  }

  Future<void> _editTag(
    BuildContext context,
    SaveSlotController saves,
    SaveSlotInfo slot,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: 'Tag for ${slot.name}',
        initial: slot.tag,
        maxLength: SaveSlotInfo.maxTagLength,
        hint: 'e.g. Ironman',
        fieldKey: 'settings-tag-field',
        saveKey: 'settings-tag-save',
      ),
    );
    // null is a cancel; an empty string is a deliberate clear
    if (result != null) saves.setTag(slot.id, result);
  }

  Future<void> _rename(
    BuildContext context,
    SaveSlotController saves,
    SaveSlotInfo slot,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) => _TextDialog(
        title: 'Rename ${slot.name}',
        initial: slot.name,
        maxLength: SaveSlotInfo.maxNameLength,
        hint: 'Save name',
        fieldKey: 'settings-name-field',
        saveKey: 'settings-name-save',
      ),
    );
    // null is a cancel; a blank name is ignored by the controller
    if (result != null) saves.rename(slot.id, result);
  }

  Future<void> _newFromTemplate(
    BuildContext context,
    SaveSlotController saves,
  ) async {
    final template = await showDialog<SaveTemplate>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('New save from template'),
        children: [
          for (final t in SaveTemplate.values)
            ListTile(
              key: ValueKey('settings-template-${t.name}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(t.label),
              subtitle: Text(t.zone.definition.name),
              onTap: () => Navigator.of(ctx).pop(t),
            ),
        ],
      ),
    );
    if (template != null) saves.createFromTemplate(template);
  }

  Widget _sectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<SettingsController>();
    final saves = context.watch<SaveSlotController>();
    final cap = controller.maxSkillLevel;
    final activeName = saves.slots
        .firstWhere(
          (s) => s.id == saves.activeSlotId,
          orElse: () => SaveSlotInfo(id: '', name: 'this save'),
        )
        .name;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              child: Text(
                "Settings",
                style: Theme.of(context).textTheme.titleLarge,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            _sectionHeader(context, "Saves"),
            for (final slot in saves.slots) _slotTile(context, saves, slot),
            ListTile(
              key: const ValueKey('settings-new-save'),
              leading: const Icon(Icons.add),
              title: const Text("New save"),
              subtitle: const Text("Start a fresh game in a new slot"),
              enabled: !saves.busy,
              onTap: saves.createSlot,
            ),
            ListTile(
              key: const ValueKey('settings-reset-save'),
              leading: Icon(
                Icons.restart_alt,
                color: Theme.of(context).colorScheme.error,
              ),
              title: Text(
                "Start $activeName over",
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              subtitle: const Text("Deletes all progress in this save"),
              enabled: !saves.busy,
              onTap: () => _confirmReset(context, saves, activeName),
            ),
            ListTile(
              key: const ValueKey('settings-activity-history'),
              leading: const Icon(Icons.history),
              title: const Text("Activity history"),
              subtitle: Text("What $activeName has been doing"),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ActivityHistoryScreen(),
                ),
              ),
            ),

            _sectionHeader(context, "Time played"),
            const TimeStatsSection(),

            if (showDebugSettings) ...[
              _sectionHeader(context, "Debug"),
              ListTile(
                key: const ValueKey('settings-new-from-template'),
                leading: const Icon(Icons.library_add_outlined),
                title: const Text("New save from template"),
                subtitle: const Text(
                  "Start at level 1, 20, 40, 60, 80 or 99 in a new slot",
                ),
                enabled: !saves.busy,
                onTap: () => _newFromTemplate(context, saves),
              ),
              SwitchListTile(
                key: const ValueKey('settings-skill-cap-switch'),
                title: const Text("Max skill level"),
                subtitle: Text(
                  cap == null
                      ? "Off"
                      : "Every skill reads at level $cap at most",
                ),
                value: cap != null,
                onChanged: (on) => controller.setMaxSkillLevel(
                  on ? defaultSkillLevelCap : null,
                ),
              ),
              if (cap != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Slider(
                          key: const ValueKey('settings-skill-cap-slider'),
                          min: 1,
                          max: _topSkillLevel.toDouble(),
                          divisions: _topSkillLevel - 1,
                          value: cap.clamp(1, _topSkillLevel).toDouble(),
                          label: '$cap',
                          onChanged: (v) =>
                              controller.setMaxSkillLevel(v.round()),
                        ),
                      ),
                      SizedBox(
                        width: 32,
                        child: Text('$cap', textAlign: TextAlign.end),
                      ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks for one line of text about a save - its name or its tag. Owns its
/// text controller so it outlives the dialog's closing animation.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.maxLength,
    required this.hint,
    required this.fieldKey,
    required this.saveKey,
  });

  final String title;
  final String initial;
  final int maxLength;
  final String hint;
  final String fieldKey;
  final String saveKey;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final TextEditingController _field = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: ValueKey(widget.fieldKey),
        controller: _field,
        autofocus: true,
        maxLength: widget.maxLength,
        decoration: InputDecoration(hintText: widget.hint),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          key: ValueKey(widget.saveKey),
          onPressed: () => Navigator.of(context).pop(_field.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
