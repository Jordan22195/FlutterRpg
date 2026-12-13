import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../catalogs/entities/entities.dart';
import '../catalogs/items/items.dart';
import '../data/ObjectStack.dart';
import '../data/skill_data.dart';
import '../theme/hearth_theme.dart';
import 'empty_state.dart';
import 'entity_info_dialog.dart';
import 'find_flash.dart';
import 'inventory_grid.dart';
import 'segmented_tabs.dart';
import 'skill_ring_row.dart';

/// Which body the panel is showing. Not every screen offers every one:
/// combat carries its trained skills here, while gathering hoists them above
/// the panel and shows the entity's details in their place.
enum _PanelTab { loot, skills, info }

/// The one panel under the fight that holds everything the encounter has to
/// report: what dropped, what the activity trains, and what the entity
/// itself is. All of it used to be stacked, which pushed the action bar
/// around; as tabs they occupy one slot.
class EncounterInfoPanel extends StatefulWidget {
  const EncounterInfoPanel({
    super.key,
    required this.drops,
    this.equipment = const [],
    required this.lootLabel,
    required this.emptyLootLabel,
    this.skills,
    this.infoEntity,
    this.infoBody,
  }) : pinTabs = false;

  /// The panel as slivers, for a [CustomScrollView]: the tab bar is a
  /// pinned header, so it holds at the top of the scroll once the page has
  /// scrolled past it, and the body scrolls on underneath. Everything else
  /// is as the box panel.
  const EncounterInfoPanel.sliver({
    super.key,
    required this.drops,
    this.equipment = const [],
    required this.lootLabel,
    required this.emptyLootLabel,
    this.skills,
    this.infoEntity,
    this.infoBody,
  }) : pinTabs = true;

  /// Whether this is the sliver form, with its tab bar pinned.
  final bool pinTabs;

  /// Skills the activity trains on its own; the action loop's three are
  /// added by [ActivitySkillRingRow]. Null drops the skills tab, for screens
  /// that show the rings themselves.
  final List<SkillId>? skills;

  /// The entity whose details fill the info tab. Null drops the tab, for
  /// screens that reach the same details through the portrait popup.
  final EncounterEntity? infoEntity;

  /// A page of the screen's own for the info tab, in place of
  /// [infoEntity]'s details — what a screen with no real entity behind it
  /// (an explore target) has to say about itself.
  final Widget? infoBody;

  /// Drops collected this session (world) or this run (dungeon).
  final List<ObjectStack> drops;

  /// Equipment dropped alongside [drops], as instances so each tile can
  /// wear the quality it rolled.
  final List<EquipmentItem> equipment;

  /// Tab title for the drops: combat loots, gathering gathers.
  final String lootLabel;

  /// What the drops tab says before anything has dropped.
  final String emptyLootLabel;

  @override
  State<EncounterInfoPanel> createState() => _EncounterInfoPanelState();
}

class _EncounterInfoPanelState extends State<EncounterInfoPanel> {
  /// The height of the compact bodies — the skill rings and the empty
  /// states — so switching between them never resizes the panel.
  /// A loot haul and the info page are exempt: each sizes to its content,
  /// and the screen around them scrolls.
  static const double _bodyHeight = 80;

  /// The tab bar's own height, and the gap between it and the body.
  static const double _tabsHeight = 34;
  static const double _tabsGap = 12;

  _PanelTab _tab = _PanelTab.loot;

  /// Flashes the tile of whatever just dropped, as an explore's find does.
  final LootFlashTracker _lootFlash = LootFlashTracker();

  /// A new item dropped while another tab was open: the loot tab wears a
  /// dot until it is opened.
  bool _lootUnseen = false;

  @override
  void initState() {
    super.initState();
    _lootFlash.prime(LootFlashTracker.haulOf(widget.drops, widget.equipment));
  }

  @override
  void didUpdateWidget(EncounterInfoPanel old) {
    super.didUpdateWidget(old);
    final before = _lootFlash.newSequence;
    _lootFlash.update(LootFlashTracker.haulOf(widget.drops, widget.equipment));
    if (_lootFlash.newSequence != before && _tab != _PanelTab.loot) {
      _lootUnseen = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = <_PanelTab>[
      _PanelTab.loot,
      if (widget.skills != null) _PanelTab.skills,
      if (widget.infoEntity != null || widget.infoBody != null) _PanelTab.info,
    ];

    // a tab that this screen doesn't offer (or that just went away) falls
    // back to the drops, which every screen has
    if (!tabs.contains(_tab)) _tab = _PanelTab.loot;
    if (_tab == _PanelTab.loot) _lootUnseen = false;

    final tabBar = SegmentedTabs<_PanelTab>(
      key: const ValueKey('encounter-info-tabs'),
      height: _tabsHeight,
      compact: true,
      segments: [
        for (final tab in tabs)
          TabSegment(
            value: tab,
            label: _label(tab),
            badge: tab == _PanelTab.loot && _lootUnseen,
          ),
      ],
      selected: _tab,
      onChanged: (tab) => setState(() {
        _tab = tab;
        if (tab == _PanelTab.loot) _lootUnseen = false;
      }),
    );
    final body = KeyedSubtree(
      key: const ValueKey('encounter-info-body'),
      child: _body(context),
    );

    if (widget.pinTabs) {
      // grouped, so the header pins only while the panel is on screen and
      // never rides over whatever might follow it
      return SliverMainAxisGroup(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _PinnedTabsDelegate(
              tabBar: tabBar,
              tabsHeight: _tabsHeight,
              gap: _tabsGap,
            ),
          ),
          SliverToBoxAdapter(child: body),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tabBar,
        const SizedBox(height: _tabsGap),
        body,
      ],
    );
  }

  String _label(_PanelTab tab) {
    switch (tab) {
      case _PanelTab.loot:
        return widget.lootLabel;
      case _PanelTab.skills:
        return 'Skills';
      case _PanelTab.info:
        return 'Info';
    }
  }

  Widget _body(BuildContext context) {
    switch (_tab) {
      case _PanelTab.skills:
        return SizedBox(
          height: _bodyHeight,
          child: Center(
            child: ActivitySkillRingRow(skills: widget.skills ?? const []),
          ),
        );

      // the details page, at whatever height it needs: the screen around it
      // scrolls, so there is nothing to fit it into
      case _PanelTab.info:
        // the entity already stands on the stage above the tabs. the page
        // scrolls to reach the foot of it, so it keeps room under it for the
        // dock's fade to fall on
        return Padding(
          padding: const EdgeInsets.only(bottom: 32),
          child:
              widget.infoBody ??
              EntityInfoBody(entity: widget.infoEntity!, showImage: false),
        );

      case _PanelTab.loot:
        if (widget.drops.isEmpty && widget.equipment.isEmpty) {
          return SizedBox(
            height: _bodyHeight,
            child: _empty(context, widget.emptyLootLabel, Icons.lock_outline),
          );
        }
        // the whole haul at its own height, every row of it: the screen
        // around it scrolls, so the grid never scrolls inside its card
        return InventoryGrid(
          items: widget.drops,
          equipment: widget.equipment,
          shrinkWrap: true,
          wrapTile: _lootFlash.wrap,
        );
    }
  }

  Widget _empty(BuildContext context, String text, IconData icon) {
    return EmptyState(message: text, icon: icon, height: _bodyHeight);
  }
}

/// The tab bar as a pinned header. At rest it is the bar and the gap under
/// it, exactly as the box panel lays them out; once the page scrolls past
/// it, it frosts the content passing beneath, the way the art header does
/// as it closes.
class _PinnedTabsDelegate extends SliverPersistentHeaderDelegate {
  _PinnedTabsDelegate({
    required this.tabBar,
    required this.tabsHeight,
    required this.gap,
  });

  final Widget tabBar;
  final double tabsHeight;
  final double gap;

  @override
  double get minExtent => tabsHeight + gap;

  @override
  double get maxExtent => tabsHeight + gap;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final header = Align(
      alignment: Alignment.topCenter,
      child: SizedBox(height: tabsHeight, child: tabBar),
    );
    if (shrinkOffset <= 0 && !overlapsContent) return header;
    final palette = context.palette;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColoredBox(
          key: const ValueKey('encounter-info-tabs-pinned'),
          color: palette.bg.withValues(alpha: 0.6),
          child: header,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_PinnedTabsDelegate old) =>
      old.tabBar != tabBar || old.tabsHeight != tabsHeight || old.gap != gap;
}
