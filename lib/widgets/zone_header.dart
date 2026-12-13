import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/hearth_theme.dart';
import 'art_header.dart';
import 'exploration_style.dart';

/// The explore screen's header: the zone's art from the top of the screen,
/// with the status row over its top and the back button, the zone's name
/// and its difficulty over its foot. Scrolling the list collapses it into a
/// strip (see [ArtHeader]), so the art never costs the list any room it
/// needs.
///
/// Several zones name art that hasn't been drawn yet, so the header opens
/// collapsed and only grows to the picture once it has actually loaded.
/// Which paths turned out to have art is remembered, so coming back to a
/// zone opens straight onto its art.
///
/// A dungeon's floor list wears the same header over its own art, a little
/// shorter, with the zone it is in as a [subtitle].
class ZoneHeader extends StatefulWidget {
  const ZoneHeader({
    super.key,
    required this.name,
    required this.iconAsset,
    required this.zoneLevel,
    this.explorationLevel = 0,
    this.subtitle,
    this.expandedHeight = ArtHeader.expandedHeight,
    this.backLabel = 'Back',
    this.transparent = false,
    this.trailing,
  });

  final String name;

  /// A chip of the caller's own on the title row, in place of the level
  /// badges — e.g. a dungeon's combat level range.
  final Widget? trailing;

  /// See [ArtHeader.transparent].
  final bool transparent;
  final String iconAsset;

  /// The zone's Exploration difficulty; 0 shows no badge.
  final int zoneLevel;

  /// The player's own Exploration level, shown as a "Lv N" chip by the
  /// title in place of [zoneLevel]'s; 0 shows none.
  final int explorationLevel;

  /// See [ArtHeader.subtitle].
  final String? subtitle;

  /// The open header's height, safe area included.
  final double expandedHeight;

  /// See [ArtHeader.backLabel].
  final String backLabel;

  /// Width / height of each art path that loaded, or null for a path with
  /// no file behind it. Only whether there is a ratio matters now that the
  /// art is cropped to the header, but the ratio costs nothing to keep.
  static final Map<String, double?> _aspectRatios = {};

  @override
  State<ZoneHeader> createState() => _ZoneHeaderState();
}

class _ZoneHeaderState extends State<ZoneHeader> {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  bool _subscribing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(ZoneHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.iconAsset != widget.iconAsset) _resolve();
  }

  void _resolve() {
    _unlisten();
    final path = widget.iconAsset;
    if (path.isEmpty || ZoneHeader._aspectRatios.containsKey(path)) return;

    _stream = AssetImage(path).resolve(createLocalImageConfiguration(context));
    _listener = ImageStreamListener(
      (info, _) {
        ZoneHeader._aspectRatios[path] = info.image.width / info.image.height;
        _unlisten();
        // a cached image answers inside addListener, mid-build, where the
        // build already under way picks the ratio up without a setState
        if (mounted && !_subscribing) setState(() {});
      },
      // undrawn art: stay a title bar
      onError: (_, _) {
        ZoneHeader._aspectRatios[path] = null;
        _unlisten();
      },
    );
    _subscribing = true;
    _stream!.addListener(_listener!);
    _subscribing = false;
  }

  void _unlisten() {
    if (_listener != null) _stream?.removeListener(_listener!);
    _stream = null;
    _listener = null;
  }

  @override
  void dispose() {
    _unlisten();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // undrawn art (or none at all) opens straight onto the collapsed bar
    final hasArt = ZoneHeader._aspectRatios[widget.iconAsset] != null;
    final topPadding = MediaQuery.paddingOf(context).top;

    return SliverPersistentHeader(
      pinned: true,
      delegate: _ZoneHeaderDelegate(
        name: widget.name,
        iconAsset: hasArt ? widget.iconAsset : null,
        zoneLevel: widget.zoneLevel,
        explorationLevel: widget.explorationLevel,
        subtitle: widget.subtitle,
        trailing: widget.trailing,
        backLabel: widget.backLabel,
        transparent: widget.transparent,
        minHeight: ArtHeader.collapsedHeight(topPadding),
        maxHeight: hasArt
            ? math.max(
                widget.expandedHeight,
                ArtHeader.collapsedHeight(topPadding),
              )
            : ArtHeader.collapsedHeight(topPadding),
      ),
    );
  }
}

class _ZoneHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _ZoneHeaderDelegate({
    required this.name,
    required this.iconAsset,
    required this.zoneLevel,
    required this.explorationLevel,
    required this.subtitle,
    this.trailing,
    required this.backLabel,
    required this.transparent,
    required this.minHeight,
    required this.maxHeight,
  });

  final String name;
  final String? iconAsset;
  final int zoneLevel;
  final int explorationLevel;
  final String? subtitle;
  final Widget? trailing;
  final String backLabel;
  final bool transparent;
  final double minHeight;
  final double maxHeight;

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = maxHeight - minHeight;
    final collapse = range <= 0 ? 1.0 : (shrinkOffset / range).clamp(0.0, 1.0);

    return ArtHeader(
      title: name,
      collapse: collapse,
      artAsset: iconAsset,
      subtitle: subtitle,
      backLabel: backLabel,
      transparent: transparent,
      trailing: trailing ?? _levelChip(context),
    );
  }

  /// The zone's own level badge: the player's Exploration level, else the
  /// zone's difficulty, else none.
  Widget? _levelChip(BuildContext context) {
    return explorationLevel > 0
        ? ArtHeaderChip(
            key: const ValueKey('exploration-level-chip'),
            icon: Icon(
              Icons.explore_outlined,
              size: 16,
              color: ExplorationColors.of(context).active,
            ),
            label: 'Lv $explorationLevel',
            semanticsLabel: 'Exploration level $explorationLevel',
          )
        : zoneLevel > 0
        ? ArtHeaderChip(
            icon: Icon(
              Icons.explore_outlined,
              size: 16,
              color: context.gameColors.exploration,
            ),
            label: '$zoneLevel',
            semanticsLabel: 'Zone exploration level $zoneLevel',
          )
        : null;
  }

  @override
  bool shouldRebuild(_ZoneHeaderDelegate old) =>
      old.name != name ||
      old.iconAsset != iconAsset ||
      old.zoneLevel != zoneLevel ||
      old.explorationLevel != explorationLevel ||
      old.subtitle != subtitle ||
      old.trailing != trailing ||
      old.backLabel != backLabel ||
      old.transparent != transparent ||
      old.minHeight != minHeight ||
      old.maxHeight != maxHeight;
}
