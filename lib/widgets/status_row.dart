import 'package:flutter/material.dart';

import 'progress_bars.dart';

/// The status row as a screen draws it over its own art: [ProgressBars].
/// The row used to live only in the shell's app bar; the screens with art
/// headers draw it themselves, and the shell steps its bar aside.
class StatusRow extends StatelessWidget {
  const StatusRow({super.key});

  static const double height = ProgressBars.height;

  @override
  Widget build(BuildContext context) => const ProgressBars();
}
