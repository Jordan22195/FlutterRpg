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

  group('peek and full height', () {
    /// Opens a sheet with [lines] lines of body.
    Future<void> openLines(WidgetTester tester, int lines) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showInfoSheet<void>(
                  context,
                  title: 'Long',
                  builder: (_) => Column(
                    children: [
                      for (var i = 0; i < lines; i++)
                        SizedBox(height: 40, child: Text('line $i')),
                    ],
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    double sheetHeight(WidgetTester tester) =>
        tester.getSize(find.byType(InfoSheet)).height;

    double screenHeight(WidgetTester tester) =>
        tester.view.physicalSize.height / tester.view.devicePixelRatio;

    testWidgets('a long page opens at a peek and swipes up to full', (
      tester,
    ) async {
      await openLines(tester, 60);
      final screen = screenHeight(tester);
      expect(sheetHeight(tester), closeTo(screen * 0.5, 1));

      await tester.drag(find.text('line 0'), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(sheetHeight(tester), closeTo(screen * 0.9, 1));

      // a swipe down from full goes back to the peek, not shut
      await tester.fling(find.text('Long'), const Offset(0, 150), 1500);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(sheetHeight(tester), closeTo(screen * 0.5, 1));

      // and one from the peek puts it away
      await tester.fling(find.text('Long'), const Offset(0, 150), 1500);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('a short page opens at its own height', (tester) async {
      await openLines(tester, 2);
      final height = sheetHeight(tester);
      expect(height, lessThan(screenHeight(tester) * 0.5));
      // nothing below the page: the bar sits right under the last line
      final lastLine = tester.getBottomLeft(find.text('line 1')).dy;
      final bar = tester.getTopLeft(find.byTooltip('Close')).dy;
      expect(bar - lastLine, lessThan(60));
    });

    testWidgets('a sheet pulled all the way up follows its page growing', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showInfoSheet<void>(
                  context,
                  builder: (_) => const _Growing(),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final screen = screenHeight(tester);
      await tester.drag(find.text('row 0'), const Offset(0, -500));
      await tester.pumpAndSettle();
      // all of the page, which is less than the most a sheet pulls to
      final whole = sheetHeight(tester);
      expect(whole, greaterThan(screen * 0.5 + 1));
      expect(whole, lessThan(screen * 0.9 - 1));

      await tester.tap(find.text('more'));
      await tester.pumpAndSettle();
      expect(sheetHeight(tester), closeTo(screen * 0.9, 1));
    });

    testWidgets('the close button sits at the bottom, at either height', (
      tester,
    ) async {
      await openLines(tester, 60);
      final screen = screenHeight(tester);
      expect(
        tester.getCenter(find.byTooltip('Close')).dy,
        greaterThan(screen - 80),
      );
      await tester.drag(find.text('line 0'), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.byTooltip('Close')).dy,
        greaterThan(screen - 80),
      );
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('the close button puts the whole stack away', (tester) async {
      await pumpApp(tester);
      await tapAndSettle(tester, 'to B');
      expect(find.byTooltip('Close'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('a page header inside the sheet carries no close of its own', (
      tester,
    ) async {
      late bool inside;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showInfoSheet<void>(
                  context,
                  builder: (_) => Builder(
                    builder: (context) {
                      inside = InfoSheet.isInside(context);
                      return const Text('body');
                    },
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(inside, isTrue);
    });
  });
}

/// A page a little past the peek at first, and long once "more" is
/// tapped.
class _Growing extends StatefulWidget {
  const _Growing();

  @override
  State<_Growing> createState() => _GrowingState();
}

class _GrowingState extends State<_Growing> {
  var _rows = 9;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextButton(
        onPressed: () => setState(() => _rows = 40),
        child: const Text('more'),
      ),
      for (var i = 0; i < _rows; i++)
        SizedBox(height: 40, child: Text('row $i')),
    ],
  );
}
