import 'package:flutter/material.dart';

import '../data/skill_category.dart';
import '../data/skill_data.dart';
import '../data/skill_descriptions.dart';
import 'info_sheet.dart';

/// The skill's info popup: what it is, as the skill page and the status
/// row's icons both show it.
Future<void> showSkillInfoSheet(BuildContext context, SkillId skillId) {
  return showInfoSheet<void>(
    context,
    title: skillLabel(skillId),
    builder: (_) => SkillInfoBody(text: kSkillDescriptions[skillId] ?? ''),
  );
}

/// The skill's blurb: paragraphs split on blank lines, a leading label such
/// as "What it does:" shown in bold.
class SkillInfoBody extends StatelessWidget {
  const SkillInfoBody({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final paragraphs = text.split('\n\n');
    return Column(
      key: const Key('skill-info-body'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final p in paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _paragraph(context, p),
          ),
      ],
    );
  }

  Widget _paragraph(BuildContext context, String p) {
    final style = DefaultTextStyle.of(context).style;
    for (final label in kSkillDescriptionLabels) {
      if (p.startsWith(label)) {
        return Text.rich(
          TextSpan(
            style: style,
            children: [
              TextSpan(
                text: label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              TextSpan(text: p.substring(label.length)),
            ],
          ),
        );
      }
    }
    return Text(p);
  }
}
