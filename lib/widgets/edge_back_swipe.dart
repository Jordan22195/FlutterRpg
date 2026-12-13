import 'package:flutter/material.dart';

/// [child] with a strip down its left edge that takes a rightward swipe as
/// [onBack] — the iOS edge swipe, for a tab's root screen, which has no
/// page under it to swipe back to. The shell puts it on the Skills,
/// Inventory, Gear and Settings tabs to take them back to the Action or
/// Map tab. A screen pushed over the root covers the strip, so its own
/// edge swipe still pops it.
///
/// Translucent, so a tap on whatever the strip overlaps still reaches it;
/// only a horizontal drag is claimed. Without [onBack] there is no strip.
class EdgeBackSwipe extends StatefulWidget {
  const EdgeBackSwipe({
    super.key,
    required this.onBack,
    required this.child,
    this.stripKey,
  });

  final VoidCallback? onBack;
  final Widget child;

  /// The key on the strip itself, for tests to find it by.
  final Key? stripKey;

  /// How far in from the left edge a back swipe has to start, as for a
  /// pushed page's edge swipe.
  static const double edge = 20;

  /// How far, or how fast, the swipe must carry to count.
  static const double distance = 64;
  static const double velocity = 300;

  @override
  State<EdgeBackSwipe> createState() => _EdgeBackSwipeState();
}

class _EdgeBackSwipeState extends State<EdgeBackSwipe> {
  double _travelled = 0;

  @override
  Widget build(BuildContext context) {
    final onBack = widget.onBack;
    if (onBack == null) return widget.child;
    return Stack(
      children: [
        widget.child,
        Positioned(
          left: 0,
          top: 0,
          bottom: 0,
          width: EdgeBackSwipe.edge + MediaQuery.paddingOf(context).left,
          child: GestureDetector(
            key: widget.stripKey,
            behavior: HitTestBehavior.translucent,
            onHorizontalDragStart: (_) => _travelled = 0,
            onHorizontalDragUpdate: (details) =>
                _travelled += details.primaryDelta ?? 0,
            onHorizontalDragEnd: (details) {
              final velocity = details.primaryVelocity ?? 0;
              if (_travelled >= EdgeBackSwipe.distance ||
                  (_travelled > 0 && velocity >= EdgeBackSwipe.velocity)) {
                onBack();
              }
            },
          ),
        ),
      ],
    );
  }
}
