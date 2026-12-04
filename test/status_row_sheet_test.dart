import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/utilities/top_route_observer.dart';

// An info sheet over an art screen must not read as a different screen: the
// shell hides its app bar by the top route's name, and the sheet has none.
void main() {
  testWidgets('an unnamed route over a named one leaves the name on top', (
    tester,
  ) async {
    final observer = TopRouteObserver(() {});
    final key = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: key,
        navigatorObservers: [observer],
        home: const SizedBox(),
      ),
    );
    key.currentState!.push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/encounter'),
        builder: (_) => const SizedBox(),
      ),
    );
    await tester.pumpAndSettle();
    expect(observer.topRouteName, '/encounter');

    key.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const SizedBox()),
    );
    await tester.pumpAndSettle();
    expect(observer.topRouteName, '/encounter');

    key.currentState!.pop();
    await tester.pumpAndSettle();
    key.currentState!.pop();
    await tester.pumpAndSettle();
    expect(observer.topRouteName, '/');
  });
}
