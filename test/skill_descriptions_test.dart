import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/data/skill_data.dart';
import 'package:rpg/data/skill_descriptions.dart';

void main() {
  test('every skill has a short, plain description', () {
    for (final id in SkillId.values.where((s) => s != SkillId.NULL)) {
      final text = kSkillDescriptions[id];
      expect(text, isNotNull, reason: '$id has no description');
      expect(text!.length, lessThan(1000), reason: '$id is a wall of text');
    }
  });

  test('labelled paragraphs use the known labels', () {
    final label = RegExp(r'^[A-Z][A-Za-z ]+:');
    for (final text in kSkillDescriptions.values) {
      for (final p in text.split('\n\n')) {
        final m = label.firstMatch(p);
        if (m != null) {
          expect(kSkillDescriptionLabels, contains(m.group(0)));
        }
      }
    }
  });
}
