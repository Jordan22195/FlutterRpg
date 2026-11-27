import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/hearth_theme.dart';

/// The place a fight, gathering or craft happens in, behind the whole screen:
/// its art, cropped to fill, blurred past detail and sunk into the page, so
/// the place is felt rather than read and the spotlit subject on the stage
/// stays the thing to look at. Undrawn art leaves the plain page.
class SceneBackdrop extends StatelessWidget {
  const SceneBackdrop({super.key, required this.asset});

  final String asset;

  @override
  Widget build(BuildContext context) {
    final bg = context.palette.bg;
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: bg),
          if (asset.isNotEmpty)
            ImageFiltered(
              key: const ValueKey('scene-backdrop'),
              imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
              child: Image.asset(
                asset,
                fit: BoxFit.cover,
                // zone art is pixel art; smoothing it blurs the pixels
                filterQuality: FilterQuality.none,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ColoredBox(color: bg.withValues(alpha: 0.68)),
        ],
      ),
    );
  }
}
