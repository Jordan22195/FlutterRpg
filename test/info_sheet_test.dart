import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rpg/widgets/info_sheet.dart';

/// A page named [name] with links to other pages and a button that closes
/// just itself.
void openPage(BuildContext context, String name) {
  showInfoSheet<void>(
    context,
    title: 'Page $name',
    identity: name,
    builder: (pageContext) => Column(
      children: [
        for (final next in ['A', 'B', 'C'])
          if (next != name)
            TextButton(
              onPressed: () => openPage(pageContext, next),
              child: Text('to $next'),
            ),
        TextButton(
          onPressed: () => closeInfoPage(pageContext),
          child: const Text('done'),
        ),
        TextButton(
          onPressed: () => Navigator.of(pageContext).pop(),
          child: const Text('close all'),
        ),
      ],
    ),
  );
}

Future<void> pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openPage(context, 'A'),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Future<void> tapAndSettle(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a link inside a sheet opens a page of it, not a second sheet', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Page A'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);

    await tapAndSettle(tester, 'to B');
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Page B'), findsOneWidget);
    // the page under it is kept, offstage
    expect(find.text('Page A'), findsNothing);
    expect(find.text('Page A', skipOffstage: false), findsOneWidget);
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  testWidgets('back steps one page back, then the sheet is still up', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tapAndSettle(tester, 'to C');
    expect(find.text('Page C'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Page B'), findsOneWidget);
    expect(find.text('Page C', skipOffstage: false), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Page A'), findsOneWidget);
    expect(find.byTooltip('Back'), findsNothing);
    expect(find.byType(BottomSheet), findsOneWidget);
  });

  testWidgets('the system back steps back a page before it closes the sheet', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Page A'), findsOneWidget);
    expect(find.byType(BottomSheet), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('opening a page already in the trail goes back to it', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tapAndSettle(tester, 'to C');
    await tapAndSettle(tester, 'to A');

    expect(find.text('Page A'), findsOneWidget);
    expect(find.text('Page B', skipOffstage: false), findsNothing);
    expect(find.text('Page C', skipOffstage: false), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
  });

  testWidgets('closing a page closes only it; on the first page, the sheet', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tapAndSettle(tester, 'done');
    expect(find.text('Page A'), findsOneWidget);

    await tapAndSettle(tester, 'done');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('popping the route puts the whole sheet away from any page', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tapAndSettle(tester, 'to C');
    await tapAndSettle(tester, 'close all');
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('dragging the sheet down puts the whole stack away', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tester.fling(find.text('Page B'), const Offset(0, 500), 2000);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('tapping outside the sheet puts the whole stack away', (
    tester,
  ) async {
    await pumpApp(tester);
    await tapAndSettle(tester, 'to B');
    await tapAndSettle(tester, 'to C');
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
  });
}
