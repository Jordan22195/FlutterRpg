import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';

/// Opens an info page as a modal bottom sheet: drag handle on top, the
/// body scrolling under an optional [title], and [actions] in a row along
/// the bottom. The sheet grows to its content, up to most of the screen.
///
/// Opened from inside a sheet that is already up — a drop's tile on an
/// entity's page, say — it becomes the next page of that same sheet, with a
/// back arrow, rather than a second sheet over the first. See
/// [showInfoSheetFrame].
///
/// [builder] gets the page's own context: [closeInfoPage] with it closes
/// just this page.
Future<T?> showInfoSheet<T>(
  BuildContext context, {
  Key? key,
  String? title,
  Object? identity,
  required WidgetBuilder builder,
  List<Widget> Function(BuildContext pageContext)? actions,
}) {
  return showInfoSheetFrame<T>(
    context,
    identity: identity,
    builder: (pageContext) => InfoSheet(
      key: key,
      title: title,
      actions: actions?.call(pageContext) ?? const [],
      child: builder(pageContext),
    ),
  );
}

/// [showInfoSheet] for a page that builds its own [InfoSheet] — one whose
/// actions rebuild along with its body.
///
/// One sheet holds a stack of pages. Called with a [context] inside a sheet,
/// this pushes onto that sheet's stack; otherwise it opens a new sheet with
/// this as its first page. A page whose [identity] is already in the stack
/// is gone back to instead of pushed again, so item → entity → item ends
/// up where it started rather than three deep.
///
/// The back arrow and the system back step one page back; dragging the
/// sheet down, tapping outside it, or its close button puts the whole sheet
/// away.
Future<T?> showInfoSheetFrame<T>(
  BuildContext context, {
  Object? identity,
  required WidgetBuilder builder,
}) {
  final host = context.findAncestorStateOfType<_InfoSheetHostState>();
  if (host != null) {
    return host.push<T>(builder, identity);
  }
  final navigator = Navigator.of(context);
  final localizations = MaterialLocalizations.of(context);
  return navigator.push(
    _InfoSheetRoute<T>(
      builder: (_) => _InfoSheetHost(root: builder, rootIdentity: identity),
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.palette.bg,
      constraints: BoxConstraints(
        maxWidth: 520,
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint: localizations.scrimOnTapHint(
        localizations.bottomSheetLabel,
      ),
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
    ),
  );
}

/// A modal bottom sheet whose scrim puts the whole sheet away. The stock
/// one's scrim asks the route to pop the way the system back does, which
/// the page stack answers by stepping back one page; tapping outside
/// should close every page at once.
class _InfoSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _InfoSheetRoute({
    required super.builder,
    super.capturedThemes,
    required super.isScrollControlled,
    super.useSafeArea,
    super.showDragHandle,
    super.backgroundColor,
    super.constraints,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.modalBarrierColor,
  });

  void _closeAll() {
    if (isCurrent) navigator?.pop();
  }

  @override
  Widget buildModalBarrier() {
    if (barrierColor.a != 0 && !offstage) {
      final color = animation!.drive(
        ColorTween(
          begin: barrierColor.withValues(alpha: 0.0),
          end: barrierColor,
        ).chain(CurveTween(curve: barrierCurve)),
      );
      return AnimatedModalBarrier(
        color: color,
        dismissible: barrierDismissible,
        onDismiss: _closeAll,
        semanticsLabel: barrierLabel,
        barrierSemanticsDismissible: semanticsDismissible,
        semanticsOnTapHint: barrierOnTapHint,
      );
    }
    return ModalBarrier(
      dismissible: barrierDismissible,
      onDismiss: _closeAll,
      semanticsLabel: barrierLabel,
      barrierSemanticsDismissible: semanticsDismissible,
      semanticsOnTapHint: barrierOnTapHint,
    );
  }
}

/// Closes the info page [context] sits in: back to the page under it, or
/// the whole sheet when it is the only one. For an action that is done with
/// its page — a dev count set, a map read — but not with the sheet.
void closeInfoPage(BuildContext context) {
  final host = context.findAncestorStateOfType<_InfoSheetHostState>();
  if (host != null && host.depth > 1) {
    host.popTop();
  } else {
    Navigator.of(context).pop();
  }
}

class _InfoPage {
  _InfoPage(this.builder, this.identity);

  final WidgetBuilder builder;
  final Object? identity;
  final GlobalKey key = GlobalKey();

  /// Completes when the page is closed; null for the sheet's first page,
  /// whose result is the sheet route's own.
  Completer<Object?>? closed;
}

/// The sheet's body: its pages, the top one showing. The ones under it stay
/// built, offstage, so going back finds them as they were, and the context
/// that opened the top page is still there for it to read from.
class _InfoSheetHost extends StatefulWidget {
  const _InfoSheetHost({required this.root, this.rootIdentity});

  final WidgetBuilder root;
  final Object? rootIdentity;

  @override
  State<_InfoSheetHost> createState() => _InfoSheetHostState();
}

class _InfoSheetHostState extends State<_InfoSheetHost> {
  late final List<_InfoPage> _pages = [
    _InfoPage(widget.root, widget.rootIdentity),
  ];

  int get depth => _pages.length;

  Future<T?> push<T>(WidgetBuilder builder, Object? identity) {
    if (identity != null) {
      final at = _pages.indexWhere((p) => p.identity == identity);
      if (at >= 0) {
        // already in the trail: go back to it
        setState(() {
          while (_pages.length > at + 1) {
            _pages.removeLast().closed?.complete(null);
          }
        });
        return Future.value(null);
      }
    }
    final page = _InfoPage(builder, identity)..closed = Completer<Object?>();
    setState(() => _pages.add(page));
    return page.closed!.future.then((v) => v as T?);
  }

  void popTop() {
    if (_pages.length <= 1) return;
    setState(() => _pages.removeLast().closed?.complete(null));
  }

  @override
  void dispose() {
    // the sheet went away with pages still on it
    for (final page in _pages) {
      final closed = page.closed;
      if (closed != null && !closed.isCompleted) closed.complete(null);
    }
    super.dispose();
  }

  Widget _page(_InfoPage page, int index) => _InfoPageScope(
    key: page.key,
    index: index,
    child: Builder(builder: page.builder),
  );

  @override
  Widget build(BuildContext context) {
    final top = _pages.length - 1;
    return PopScope(
      // the system back steps back a page before it closes the sheet
      canPop: top == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popTop();
      },
      child: AnimatedSize(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Stack(
          children: [
            for (var i = 0; i < top; i++)
              Positioned.fill(
                child: Offstage(
                  child: TickerMode(enabled: false, child: _page(_pages[i], i)),
                ),
              ),
            _page(_pages[top], top),
          ],
        ),
      ),
    );
  }
}

/// Which page of its sheet a widget is on; the first page has no back arrow.
class _InfoPageScope extends InheritedWidget {
  const _InfoPageScope({super.key, required this.index, required super.child});

  final int index;

  static int? indexOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InfoPageScope>()?.index;

  @override
  bool updateShouldNotify(_InfoPageScope old) => old.index != index;
}

/// The frame [showInfoSheet] puts its body in.
class InfoSheet extends StatelessWidget {
  const InfoSheet({
    super.key,
    this.title,
    this.actions = const [],
    required this.child,
  });

  final String? title;
  final List<Widget> actions;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final canGoBack = (_InfoPageScope.indexOf(context) ?? 0) > 0;
    return Padding(
      // a dev field's keyboard pushes the sheet up rather than over it
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canGoBack || title != null)
            Padding(
              padding: EdgeInsets.fromLTRB(canGoBack ? 8 : 20, 0, 20, 8),
              child: Row(
                children: [
                  if (canGoBack)
                    IconButton(
                      key: const ValueKey('info-sheet-back'),
                      tooltip: 'Back',
                      onPressed: () => closeInfoPage(context),
                      icon: const Icon(Icons.arrow_back),
                    ),
                  if (title != null)
                    Expanded(child: Text(title!, style: HearthText.rowTitle)),
                ],
              ),
            ),
          Flexible(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(18, 0, 18, actions.isEmpty ? 20 : 8),
              child: child,
            ),
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: OverflowBar(
                alignment: MainAxisAlignment.end,
                spacing: 8,
                children: actions,
              ),
            ),
        ],
      ),
    );
  }
}
