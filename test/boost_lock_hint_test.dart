import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:rpg/catalogs/zones/zones.dart';
import 'package:rpg/main.dart';
import 'package:rpg/services/file_manager_service.dart';
import 'package:rpg/widgets/primary_button.dart';

// Holding the action button floats a small swipe-up hint above it: a chevron
// over an open lock, saying the hold can be locked. It shows only while a
// finger is on an unlocked button, sits above the face rather than on it,
// and goes the moment the lock lands.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump(const Duration(milliseconds: 100));
}

double hintOpacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(find.byKey(kBoostLockHintKey)).opacity;

void main() {
  testWidgets('hint shows while held, above the face, gone once locked', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MyApp(rawSave: const {}, fileManagerService: FileManagerService()),
    );
    await settle(tester);

    const zoneId = ZoneId.TUTORIAL_FARM;
    await tester.tap(find.byKey(ValueKey('map-node-${zoneId.name}')));
    await settle(tester);
    await tester.tap(find.text('Enter'));
    await settle(tester);

    // the explore button is on the Exploration tab, once a node is picked
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('zone-tabs')),
        matching: find.text('Exploration'),
      ),
    );
    await settle(tester);
    final cellar = find.byKey(const ValueKey('node-SOUTHGLEN_ROOT_CELLAR'));
    await tester.ensureVisible(cellar);
    await settle(tester);
    await tester.tap(cellar);
    await settle(tester);

    final button = find.byType(MomentumPrimaryButton);
    final lock = find.descendant(of: button, matching: find.byIcon(Icons.lock));

    // at rest there is nothing to hint at
    expect(hintOpacity(tester), 0);

    // a finger on the button brings the hint up, above the face
    final gesture = await tester.startGesture(tester.getCenter(button));
    // one frame to start the rise, one to finish it
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(hintOpacity(tester), 1);
    final hint = tester.getRect(find.byKey(kBoostLockHintKey));
    final face = tester.getRect(button);
    expect(hint.bottom, lessThanOrEqualTo(face.top));
    expect(hint.center.dx, closeTo(face.center.dx, 1));

    // swiping up locks the boost; the hint goes and the real lock shows
    await gesture.moveBy(const Offset(0, -15));
    await gesture.moveBy(const Offset(0, -15));
    await tester.pump(const Duration(milliseconds: 300));
    expect(lock, findsOneWidget);
    expect(hintOpacity(tester), 0);
    await gesture.up();
    await settle(tester);
    expect(hintOpacity(tester), 0);

    // touching a locked button releases it, and the held finger is once
    // again a hold that could be locked
    final again = await tester.startGesture(tester.getCenter(button));
    await tester.pump(const Duration(milliseconds: 300));
    expect(lock, findsNothing);
    expect(hintOpacity(tester), 1);

    // letting go puts it away
    await again.up();
    await settle(tester);
    expect(hintOpacity(tester), 0);
  });
}
