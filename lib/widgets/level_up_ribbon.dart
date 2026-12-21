import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../controllers/level_up_controller.dart';
import '../data/skill_category.dart';
import '../data/skill_data.dart';
import '../data/skill_unlocks.dart';
import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';
import 'art_header.dart';
import 'icon_renderer.dart';
import 'new_chip.dart';
import 'skil_tile.dart';

/// The unlock ribbon: slides down from the top when a level opens
/// something, names the skill and level, and pops each unlock's icon in one
/// after another. It leaves on its own after [showFor], on a swipe up, or
/// on a tap, which also opens the skill via [onOpen].
///
/// Draws nothing while no ribbon waits, or where no [LevelUpController] is
/// provided.
class LevelUpRibbon extends StatefulWidget {
  const LevelUpRibbon({super.key, required this.onOpen});

  /// Opens [SkillId]'s detail screen, where the new unlocks are marked.
  final ValueChanged<SkillId> onOpen;

  /// How long a ribbon stays up untouched.
  static const Duration showFor = Duration(milliseconds: 4500);

  /// How many unlocks the ribbon names; the rest fold into "+N more".
  static const int maxShown = 4;

  @override
  State<LevelUpRibbon> createState() => _LevelUpRibbonState();
}

class _LevelUpRibbonState extends State<LevelUpRibbon>
    with SingleTickerProviderStateMixin {
  /// Slides the ribbon in (forward) and out (reverse).
  late final AnimationController _slide;

  Timer? _timer;

  /// The serial of the ribbon on show, so a merged climb restarts the clock
  /// and replays the icons without sliding the ribbon out and back.
  int? _shownSerial;

  /// Bumped on each new or merged ribbon, keying the icon row so its pops
  /// play again.
  int _iconsKey = 0;

  @override
  void initState() {
    super.initState();
    // made here, not lazily: a ribbon that never showed would otherwise
    // make its controller in dispose, once the tree can't be looked up
    _slide = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      reverseDuration: const Duration(milliseconds: 220),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _slide.dispose();
    super.dispose();
  }

  void _arm(LevelUpController controller) {
    _timer?.cancel();
    _timer = Timer(LevelUpRibbon.showFor, () => _leave(controller));
  }

  Future<void> _leave(LevelUpController controller) async {
    _timer?.cancel();
    if (!mounted) return;
    await _slide.reverse();
    if (!mounted) return;
    _shownSerial = null;
    controller.dismissRibbon();
  }

  @override
  Widget build(BuildContext context) {
    final controller = watchLevelUps(context);
    final ribbon = controller?.ribbon;
    if (controller == null || ribbon == null) return const SizedBox.shrink();

    if (ribbon.serial != _shownSerial) {
      final fresh = _shownSerial == null;
      _shownSerial = ribbon.serial;
      _iconsKey++;
      _arm(controller);
      if (fresh) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _slide.forward(from: 0);
        });
      }
    }

    final slide = CurvedAnimation(
      parent: _slide,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeIn,
    );

    // below the header strip, never over it: the back arrow and the status
    // row live there, and a back tap must not land on the ribbon instead
    final top = ArtHeader.collapsedHeight(MediaQuery.paddingOf(context).top);
    return Padding(
      padding: EdgeInsets.only(top: top),
      child: ClipRect(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: AnimatedBuilder(
            animation: slide,
            builder: (context, child) => FractionalTranslation(
              translation: Offset(0, -1.4 * (1 - slide.value)),
              child: Opacity(
                opacity: _slide.value.clamp(0.0, 1.0),
                child: child,
              ),
            ),
            child: GestureDetector(
              key: const ValueKey('level-up-ribbon'),
              behavior: HitTestBehavior.opaque,
              onTap: () {
                widget.onOpen(ribbon.skill);
                _leave(controller);
              },
              onVerticalDragEnd: (d) {
                if ((d.primaryVelocity ?? 0) < 0) _leave(controller);
              },
              child: _RibbonCard(ribbon: ribbon, iconsKey: _iconsKey),
            ),
          ),
        ),
      ),
    );
  }
}

class _RibbonCard extends StatelessWidget {
  const _RibbonCard({required this.ribbon, required this.iconsKey});

  final LevelUp ribbon;
  final int iconsKey;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = skillRingColor(ribbon.skill);
    final shown = ribbon.unlocks.take(LevelUpRibbon.maxShown).toList();
    final more = ribbon.unlocks.length - shown.length;
    final levels = ribbon.to - ribbon.from > 1
        ? 'Lv ${ribbon.from + 1}–${ribbon.to}'
        : 'Lv ${ribbon.to}';

    return Semantics(
      liveRegion: true,
      label:
          '${SkillTile.spokenName(ribbon.skill)} level ${ribbon.to}. '
          'New: ${ribbon.unlocks.map((u) => u.name).join(', ')}',
      excludeSemantics: true,
      child: Material(
        color: palette.raised,
        elevation: 8,
        shadowColor: Colors.black54,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  IconRenderer<SkillId>(id: ribbon.skill, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${SkillTile.spokenName(ribbon.skill)} $levels',
                      style: HearthText.rowTitle.copyWith(
                        fontSize: 16,
                        color: palette.text,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: newMarkColor,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'LEVEL UP',
                      style: HearthText.rowMeta.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // keyed per ribbon, so a merged climb plays its pops again
              Column(
                key: ValueKey(iconsKey),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < shown.length; i++)
                    _PopIn(
                      delay: Duration(milliseconds: 260 + 110 * i),
                      child: _UnlockRow(unlock: shown[i]),
                    ),
                  if (more > 0)
                    _PopIn(
                      delay: Duration(milliseconds: 260 + 110 * shown.length),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 2, left: 2),
                        child: Text(
                          '+$more more · tap to see',
                          style: HearthText.rowMeta.copyWith(
                            fontSize: 12,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One unlock in the ribbon: its sprite (or its kind's icon), its name and
/// what kind of thing it is.
class _UnlockRow extends StatelessWidget {
  const _UnlockRow({required this.unlock});

  final SkillUnlock unlock;

  static IconData _kindIcon(String category) => switch (category) {
    'Zone' => Icons.landscape_outlined,
    'Path' => Icons.signpost_outlined,
    'Dungeon' => Icons.castle_outlined,
    'Recipe' => Icons.menu_book_outlined,
    _ => Icons.auto_awesome,
  };

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            height: 28,
            child: unlock.icons.isNotEmpty
                ? IconRenderer<Enum>(id: unlock.icons.first, size: 28)
                : Icon(
                    _kindIcon(unlock.category),
                    size: 20,
                    color: palette.text,
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              unlock.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: HearthText.rowTitle.copyWith(
                fontSize: 14,
                color: palette.text,
              ),
            ),
          ),
          Text(
            unlock.category,
            style: HearthText.rowMeta.copyWith(
              fontSize: 11,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Holds its child back for [delay], then pops it in: a quick grow past
/// full size and a settle, fading up as it goes.
class _PopIn extends StatefulWidget {
  const _PopIn({required this.delay, required this.child});

  final Duration delay;
  final Widget child;

  @override
  State<_PopIn> createState() => _PopInState();
}

class _PopInState extends State<_PopIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _wait = Timer(widget.delay, () {
      if (mounted) _c.forward();
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = _c.value;
        final scale = Curves.easeOutBack.transform(t);
        return Opacity(
          opacity: min(1, t * 2),
          child: Transform.scale(
            scale: max(0, scale),
            alignment: Alignment.centerLeft,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}
