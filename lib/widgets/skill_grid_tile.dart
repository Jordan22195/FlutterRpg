import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../controllers/level_up_controller.dart';
import '../controllers/player_data_controller.dart';
import '../data/skill_category.dart';
import '../data/skill_data.dart';
import '../screens/skill_detail_screen.dart';
import 'icon_renderer.dart';
import 'new_chip.dart';
import '../utilities/shell_page_route.dart';

/// A single skill in the grouped skills grid: a progress ring in the skill's
/// own colour, the skill art and level centred inside it, and the name below.
/// The art renders directly on the surface (no disc/shadow) so pixel sprites
/// stay crisp and the tile reads clean.
class SkillGridTile extends StatelessWidget {
  const SkillGridTile({required this.id, super.key, this.ringSize = 58});

  final SkillId id;
  final double ringSize;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final controller = context.watch<PlayerDataController>();
    final progress = controller.getSkillProgress(id).clamp(0.0, 1.0);
    final level = controller.getSkillLevel(id);
    final hasNew = watchLevelUps(context)?.hasNewFor(id) ?? false;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Navigator.of(
          context,
        ).push(ShellPageRoute(builder: (_) => SkillDetailScreen(skillId: id)));
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: ringSize,
            height: ringSize,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 5,
                    strokeCap: StrokeCap.round,
                    backgroundColor: scheme.onSurface.withOpacity(0.10),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      skillRingColor(id),
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconRenderer(id: id, size: ringSize * 0.44),
                    Text(
                      '$level',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.0,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ],
                ),
                // an unlock from a level-up is still unseen
                if (hasNew)
                  Positioned(
                    key: const ValueKey('skill-new-dot'),
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: newMarkColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: scheme.surface, width: 1.5),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Text(
            skillLabel(id),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.15,
              color: scheme.onSurface.withOpacity(0.65),
            ),
          ),
        ],
      ),
    );
  }
}
