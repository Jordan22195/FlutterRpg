import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';

/// The gold of every NEW mark: on a skill ring, an unlock row, a recipe.
const Color newMarkColor = Color(0xFFFFC94A);

/// A small gold NEW tag, for something a level-up unlocked that the player
/// has not looked at yet.
class NewChip extends StatelessWidget {
  const NewChip({super.key, this.label = 'NEW'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
      decoration: BoxDecoration(
        color: newMarkColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: HearthText.rowMeta.copyWith(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          height: 1.3,
          color: Colors.black,
        ),
      ),
    );
  }
}
