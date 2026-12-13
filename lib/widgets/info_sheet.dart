import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../theme/hearth_text.dart';
import '../theme/hearth_theme.dart';

/// Opens an info page as a modal bottom sheet. It opens as a peek — about
/// half the screen, or less when the page is short — and is swiped up for
/// the whole page. From either height it goes away with a swipe down, a tap
/// outside it, or the close button in its bottom bar, where the thumb is.
/// The body scrolls under an optional [title], and [actions] sit in that
/// bottom bar beside the close button.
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
/// The back arrow and the system back step one page back; swiping the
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
      // the handle is drawn on the page itself, so dragging it drags the
      // sheet between its peek and full heights rather than only down
      showDragHandle: false,
      backgroundColor: context.palette.bg,
      // the sheet's height is the host's own, by how far it is pulled up
      constraints: const BoxConstraints(maxWidth: 520),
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

  /// How tall the page would stand if it had the room, as its [InfoSheet]
  /// last measured it; null until it has.
  double? natural;

  /// Completes when the page is closed; null for the sheet's first page,
  /// whose result is the sheet route's own.
  Completer<Object?>? closed;
}

/// The sheet's body: its pages, the top one showing. The ones under it stay
/// built, offstage, so going back finds them as they were, and the context
/// that opened the top page is still there for it to read from.
///
/// The pages sit in a [DraggableScrollableSheet]: it opens at a peek
/// ([_peekSize]), swipes up to the page's full height (up to [_fullSize]),
/// and closes when swiped all the way down. A page shorter than the peek
/// opens at its own height. Only the top page scrolls with the sheet; the
/// ones under it are offstage.
class _InfoSheetHost extends StatefulWidget {
  const _InfoSheetHost({required this.root, this.rootIdentity});

  final WidgetBuilder root;
  final Object? rootIdentity;

  @override
  State<_InfoSheetHost> createState() => _InfoSheetHostState();
}

/// The share of the screen a sheet opens at.
const double _peekSize = 0.5;

/// The most of the screen a sheet pulls up to.
const double _fullSize = 0.9;

class _InfoSheetHostState extends State<_InfoSheetHost> {
  late final List<_InfoPage> _pages = [
    _InfoPage(widget.root, widget.rootIdentity),
  ];

  final DraggableScrollableController _sheet = DraggableScrollableController();

  /// The sheet's scroll controller, as the sheet last handed it over.
  ScrollController? _scroll;

  /// The full height as the sheet was last built with it, and the snap
  /// sizes that went with it: kept so an unchanged list is the same list,
  /// which the sheet would otherwise re-snap to on every build.
  double _full = _fullSize;
  List<double>? _snaps;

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

  /// A page's [InfoSheet] measured how tall it would stand.
  void _measured(_InfoPage page, double height) {
    if (page.natural == height) return;
    page.natural = height;
    if (mounted && identical(page, _pages.last)) setState(() {});
  }

  @override
  void dispose() {
    // the sheet went away with pages still on it
    for (final page in _pages) {
      final closed = page.closed;
      if (closed != null && !closed.isCompleted) closed.complete(null);
    }
    _sheet.dispose();
    super.dispose();
  }

  Widget _page(_InfoPage page, int index, ScrollController? scroll) =>
      _InfoPageScope(
        key: page.key,
        index: index,
        scroll: scroll,
        onMeasured: (h) => _measured(page, h),
        child: Builder(builder: page.builder),
      );

  /// The sheet's sizes for a page [natural] pixels tall in [available]:
  /// its full height, and the peek it opens at.
  (double full, double peek) _sizes(double? natural, double available) {
    var full = _fullSize;
    if (natural != null && available > 0) {
      full = (natural / available).clamp(0.05, _fullSize);
    }
    return (full, full < _peekSize ? full : _peekSize);
  }

  /// A sheet pulled all the way up stays all the way up when its page
  /// grows (a list shown in full, a longer page pushed on), up to the peek
  /// at least; anywhere else, it stays where it was put.
  void _followGrowth(double oldFull, double newFull) {
    if (newFull <= oldFull || !_sheet.isAttached) return;
    if ((_sheet.size - oldFull).abs() > 0.001) return;
    // a sheet short enough to open whole grows no further than the peek
    final target = oldFull >= _peekSize || newFull <= _peekSize
        ? newFull
        : _peekSize;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scroll = _scroll;
      if (!mounted || !_sheet.isAttached) return;
      if (scroll == null || scroll.positions.length != 1) return;
      if (target > _sheet.size) _sheet.jumpTo(target);
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = _pages.length - 1;
    return PopScope(
      // the system back steps back a page before it closes the sheet
      canPop: top == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popTop();
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final (full, peek) = _sizes(
            _pages[top].natural,
            constraints.maxHeight,
          );
          if (full != _full) {
            _followGrowth(_full, full);
            _full = full;
          }
          if (peek >= full) {
            _snaps = null;
          } else if (_snaps?.single != peek) {
            _snaps = [peek];
          }
          return DraggableScrollableSheet(
            controller: _sheet,
            expand: false,
            initialChildSize: peek,
            // all the way down is closed: the bottom sheet puts itself
            // away when this one reaches its least
            minChildSize: 0,
            maxChildSize: full,
            snap: true,
            snapSizes: _snaps,
            builder: (context, scroll) {
              _scroll = scroll;
              return Stack(
                fit: StackFit.expand,
                children: [
                  for (var i = 0; i < top; i++)
                    Positioned.fill(
                      child: Offstage(
                        child: TickerMode(
                          enabled: false,
                          child: _page(_pages[i], i, null),
                        ),
                      ),
                    ),
                  _page(_pages[top], top, scroll),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

/// Which page of its sheet a widget is on (the first page has no back
/// arrow), the sheet's scroll controller when it is the page on top, and
/// where the page reports how tall it would stand.
class _InfoPageScope extends InheritedWidget {
  const _InfoPageScope({
    super.key,
    required this.index,
    required this.scroll,
    required this.onMeasured,
    required super.child,
  });

  final int index;
  final ScrollController? scroll;
  final ValueChanged<double> onMeasured;

  static _InfoPageScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InfoPageScope>();

  @override
  bool updateShouldNotify(_InfoPageScope old) =>
      old.index != index || old.scroll != scroll;
}

/// Reports its child's height after each layout that changes it.
class _HeightReporter extends SingleChildRenderObjectWidget {
  const _HeightReporter({required this.onHeight, super.child});

  final ValueChanged<double> onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderHeightReporter(onHeight);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderHeightReporter renderObject,
  ) {
    renderObject.onHeight = onHeight;
  }
}

class _RenderHeightReporter extends RenderProxyBox {
  _RenderHeightReporter(this.onHeight);

  ValueChanged<double> onHeight;
  double? _last;

  @override
  void performLayout() {
    super.performLayout();
    final height = size.height;
    if (height == _last) return;
    _last = height;
    // after the frame: the report rebuilds the sheet around it
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached) onHeight(height);
    });
  }
}

/// The icon a link in an info page ends on when it opens another page of
/// the sheet: more to read, without leaving.
const IconData infoPageLinkIcon = Icons.chevron_right;

/// The icon a link in an info page ends on when it takes the player
/// somewhere — an entity's own screen, say — and puts the sheet away.
const IconData infoGoToIcon = Icons.arrow_forward;

/// The frame [showInfoSheet] puts its body in: a drag handle, the [title],
/// and the body, scrolling together with the sheet's own pull; under them a
/// bar that stays put, with the back arrow, the page's [actions] and the
/// close button, all within a thumb's reach.
class InfoSheet extends StatefulWidget {
  const InfoSheet({
    super.key,
    this.title,
    this.actions = const [],
    required this.child,
  });

  final String? title;
  final List<Widget> actions;
  final Widget child;

  /// Whether [context] is inside an info sheet's frame, which has its own
  /// close button: a page header there needn't carry another.
  static bool isInside(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_InfoSheetFrameScope>() !=
      null;

  @override
  State<InfoSheet> createState() => _InfoSheetState();
}

class _InfoSheetState extends State<InfoSheet> {
  double? _content;
  double? _bar;
  double _inset = 0;
  double? _reported;

  /// The least the frame lays out at, so a sheet swiped nearly shut clips
  /// its page rather than crushing it.
  static const double _minFrame = 160;

  /// Tells the sheet how tall this page would stand: its scrolling part,
  /// its bar, and a keyboard's room under them.
  void _report() {
    if (!mounted) return;
    final scope = _InfoPageScope.of(context);
    final content = _content;
    final bar = _bar;
    if (scope == null || content == null || bar == null) return;
    final natural = content + bar + _inset;
    if (natural == _reported) return;
    _reported = natural;
    scope.onMeasured(natural);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final scope = _InfoPageScope.of(context);
    final canGoBack = (scope?.index ?? 0) > 0;
    final title = widget.title;
    // a keyboard opening (a dev field) changes the height without a
    // relayout of either part
    if (bottomInset != _inset) {
      _inset = bottomInset;
      SchedulerBinding.instance.addPostFrameCallback((_) => _report());
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the handle: part of the scrolling page, so dragging it pulls the
        // sheet up to its full height or down to put it away
        Center(
          child: Container(
            key: const ValueKey('info-sheet-handle'),
            width: 36,
            height: 4,
            margin: const EdgeInsets.only(top: 10, bottom: 14),
            decoration: BoxDecoration(
              color: palette.textMuted.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Text(title, style: HearthText.rowTitle),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
          child: widget.child,
        ),
      ],
    );

    final bar = DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 10),
          child: Row(
            children: [
              if (canGoBack)
                IconButton(
                  key: const ValueKey('info-sheet-back'),
                  tooltip: 'Back',
                  onPressed: () => closeInfoPage(context),
                  icon: const Icon(Icons.arrow_back),
                ),
              Expanded(
                child: widget.actions.isEmpty
                    ? const SizedBox.shrink()
                    : OverflowBar(
                        alignment: MainAxisAlignment.end,
                        overflowAlignment: OverflowBarAlignment.end,
                        spacing: 8,
                        overflowSpacing: 4,
                        children: widget.actions,
                      ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const ValueKey('info-sheet-close'),
                tooltip: 'Close',
                style: IconButton.styleFrom(
                  backgroundColor: palette.raised,
                  fixedSize: const Size(48, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                // the whole sheet, from any page of it
                onPressed: () => Navigator.of(context).pop(),
                icon: Icon(Icons.close, size: 20, color: palette.text),
              ),
            ],
          ),
        ),
      ),
    );

    return _InfoSheetFrameScope(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.hasBoundedHeight
              ? (constraints.maxHeight < _minFrame
                    ? _minFrame
                    : constraints.maxHeight)
              : null;
          final frame = Padding(
            // a dev field's keyboard pushes the bar up rather than over it
            padding: EdgeInsets.only(bottom: bottomInset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  fit: height == null ? FlexFit.loose : FlexFit.tight,
                  child: SingleChildScrollView(
                    controller: scope?.scroll,
                    primary: false,
                    child: _HeightReporter(
                      onHeight: (h) {
                        _content = h;
                        _report();
                      },
                      child: content,
                    ),
                  ),
                ),
                _HeightReporter(
                  onHeight: (h) {
                    _bar = h;
                    _report();
                  },
                  child: bar,
                ),
              ],
            ),
          );
          if (height == null) return frame;
          return ClipRect(
            child: OverflowBox(
              alignment: Alignment.topCenter,
              minHeight: height,
              maxHeight: height,
              child: frame,
            ),
          );
        },
      ),
    );
  }
}

/// Marks the inside of an [InfoSheet]'s frame.
class _InfoSheetFrameScope extends InheritedWidget {
  const _InfoSheetFrameScope({required super.child});

  @override
  bool updateShouldNotify(_InfoSheetFrameScope old) => false;
}
