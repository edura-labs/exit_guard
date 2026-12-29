import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'discard_dialog.dart';
import 'platform.dart';

/// Asks before the page around [child] is left with unsaved changes.
///
/// Put it around the whole page, one per page:
///
/// ```dart
/// ExitGuard(
///   listenable: Listenable.merge([_name, _email]),
///   value: () => (_name.text, _email.text, _plan),
///   child: Scaffold(...),
/// )
/// ```
///
/// It asks on the app bar's back button, Android's back button and gesture, the iOS swipe from the edge, a tap outside
/// a dialog or sheet, and [Navigator.maybePop]. [Navigator.pop] always leaves without asking, so call it after saving.
///
/// Dragging a bottom sheet down also uses [Navigator.pop]. Give a guarded sheet `enableDrag: false`.
class ExitGuard extends StatefulWidget {
  /// Creates a guard that takes [value] as it is now to be the saved one.
  const ExitGuard({
    super.key,
    required this.value,
    this.enabled = true,
    this.listenable,
    this.isSame,
    this.confirm = showDiscardDialog,
    required this.child,
  });

  /// Whether to ask at all. The page closes as usual when this is false.
  final bool enabled;

  /// Everything the person can edit, compared with `==` to what it was when the guard first appeared or was last
  /// [ExitGuardState.markSaved].
  ///
  /// A record of texts, numbers, dates and enums works as it is. Lists, sets and maps are equal only to themselves, so
  /// turn them into text first, as in `_tags.join(',')`, or pass [isSame] and return a copy of them.
  final ValueGetter<Object?> value;

  /// Says when [value] may have changed, such as the form's text controllers. Not needed for changes made with
  /// `setState` in the widget that builds this guard.
  final Listenable? listenable;

  /// Whether the saved value and the present one are the same, such as when only spaces differ. `==` when null.
  final bool Function(Object? saved, Object? now)? isSame;

  /// Asks the person, and completes with true to discard the changes and leave.
  final Future<bool> Function(BuildContext context) confirm;

  /// The page.
  final Widget child;

  @override
  State<ExitGuard> createState() => ExitGuardState();
}

/// The state of an [ExitGuard]. Reach it with a `GlobalKey<ExitGuardState>`.
class ExitGuardState extends State<ExitGuard> {
  late Object? _saved;
  bool _asking = false;

  /// Whether anything differs from what was last saved.
  bool get hasChanges {
    final now = widget.value();
    return !(widget.isSame?.call(_saved, now) ?? now == _saved);
  }

  /// Takes the present [ExitGuard.value] as the saved one: after saving and staying on the page, or once the form has
  /// loaded what it edits.
  void markSaved() => setState(() => _saved = widget.value());

  @override
  void initState() {
    super.initState();
    _saved = widget.value();
  }

  Future<void> _ask(Object? result) async {
    if (_asking) return;
    _asking = true;
    try {
      final discard = await widget.confirm(context);
      // Something else may have closed this page, or opened another over it, while the question was up.
      if (discard && mounted && (ModalRoute.of(context)?.isCurrent ?? true)) _leave(result);
    } finally {
      _asking = false;
    }
  }

  void _leave(Object? result) {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) return navigator.pop(result);
    // The first page here: leaving it means leaving the page this navigator is on, or the app.
    var outer = navigator.context.findAncestorStateOfType<NavigatorState>();
    while (outer != null && !outer.canPop()) {
      outer = outer.context.findAncestorStateOfType<NavigatorState>();
    }
    outer == null ? SystemNavigator.pop() : outer.maybePop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([widget.listenable]),
        builder: (context, child) {
          final changed = widget.enabled && hasChanges;
          return PopScope<Object?>(
            canPop: !changed,
            onPopInvokedWithResult: (didPop, result) {
              // Another PopScope on the page can also be what stopped it.
              if (!didPop && widget.enabled && hasChanges) _ask(result);
            },
            child: Stack(
              fit: StackFit.passthrough,
              children: [
                child!,
                if (changed && _swipes(context))
                  const PositionedDirectional(start: 0, top: 0, bottom: 0, child: _Edge()),
              ],
            ),
          );
        },
        child: widget.child,
      );

  /// Whether this page would close on a swipe from the edge if nothing had changed.
  bool _swipes(BuildContext context) {
    final route = ModalRoute.of(context);
    return route is PageRoute && !route.isFirst && !route.fullscreenDialog && isApple(context);
  }
}

/// Stands in for the iOS back swipe, which Flutter switches off while a page may not close.
class _Edge extends StatefulWidget {
  const _Edge();

  @override
  State<_Edge> createState() => _EdgeState();
}

class _EdgeState extends State<_Edge> {
  static const _width = 20.0; // the same as Flutter's own
  static const _far = 40.0;

  double _moved = 0;
  late final _drag = HorizontalDragGestureRecognizer(debugOwner: this)
    ..onStart = ((_) => _moved = 0)
    ..onUpdate = ((details) => _moved += details.primaryDelta!)
    ..onEnd = (details) {
      final inward = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
      if (_moved * inward >= _far || details.primaryVelocity! * inward >= kMinFlingVelocity * 6) {
        Navigator.maybePop(context);
      }
    };

  @override
  void dispose() {
    _drag.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context);
    return Listener(
      behavior: HitTestBehavior.translucent, // taps still reach the page
      onPointerDown: _drag.addPointer,
      child: SizedBox(width: max(_width, Directionality.of(context) == TextDirection.ltr ? inset.left : inset.right)),
    );
  }
}
