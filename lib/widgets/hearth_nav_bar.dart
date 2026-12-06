import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';

/// One destination on the [HearthNavBar].
class HearthNavItem {
  const HearthNavItem({
    required this.icon,
    required this.label,
    this.badge = false,
    this.iconBuilder,
    this.overlay,
    this.enabled = true,
  });

  /// False greys the item out and ignores taps on it.

  final IconData icon;
  final String label;

  /// Draws the icon in place of [icon], given the colour the bar would
  /// use - the Action tab wears what is being done.
  final Widget Function(Color color)? iconBuilder;

  /// Laid over the icon's top-left corner - the Action tab's pulse.
  final Widget? overlay;

  final bool enabled;

  /// A dot on the icon: something here wants a look.
  final bool badge;
}

/// The bottom navigation: equal-width items over a 1px divider. The active
/// item sits on a raised pill with its label in full text colour; the rest
/// are quieter.
class HearthNavBar extends StatelessWidget {
  const HearthNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<HearthNavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// The bar's height above the bottom safe area.
  static const double height = 68;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.bg,
        border: Border(top: BorderSide(color: palette.divider)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: height,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: items[i].enabled ? () => onTap(i) : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final HearthNavItem item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onTap != null;
    final color = !enabled
        ? palette.textNavInactive.withValues(alpha: 0.35)
        : selected
        ? palette.text
        : palette.textNavInactive;

    return Semantics(
      button: true,
      enabled: enabled,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkResponse(
        onTap: onTap,
        containedInkWell: true,
        highlightShape: BoxShape.rectangle,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 52,
              height: 28,
              decoration: BoxDecoration(
                color: selected ? palette.raised : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  item.iconBuilder?.call(color) ??
                      Icon(item.icon, size: 22, color: color),
                  if (item.overlay case final overlay?)
                    Positioned(top: -3, left: -6, child: overlay),
                  if (item.badge)
                    Positioned(
                      top: -2,
                      right: -4,
                      child: Container(
                        key: const ValueKey('nav-badge'),
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: context.gameColors.upgrade,
                          shape: BoxShape.circle,
                          border: Border.all(color: palette.bg, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  (selected ? HearthText.navLabelActive : HearthText.navLabel)
                      .copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}
