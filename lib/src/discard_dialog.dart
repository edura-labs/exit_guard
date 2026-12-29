// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'platform.dart';

/// Asks whether to discard unsaved changes, in the style of the platform. Completes with true to discard them.
///
/// `ExitGuard` shows this by default. Call it from `ExitGuard.confirm` to change it.
///
/// The styles are merged with those of the dialog, so set only what should differ. A tap outside keeps editing if
/// [barrierDismissible], which is so on all but Apple's platforms when null. [platform] picks the style of another
/// platform than the one the app runs on.
///
/// Pass [builder] to build the whole dialog yourself, and call `close` with true to discard. It then uses only the
/// barrier, [platform] and [keepLabel] of the others.
Future<bool> showDiscardDialog(
  BuildContext context, {
  String title = 'Discard changes?',
  String message = 'Your changes have not been saved.',
  String keepLabel = 'Keep editing',
  String discardLabel = 'Discard',
  TextStyle? titleStyle,
  TextStyle? messageStyle,
  TextStyle? keepStyle,
  TextStyle? discardStyle,
  Color? barrierColor,
  bool? barrierDismissible,
  TargetPlatform? platform,
  Widget Function(BuildContext context, void Function(bool discard) close)? builder,
}) async {
  final apple = isApple(context, platform);
  // A CupertinoApp, or an app on the material_ui package, has no theme or localizations that this dialog can read.
  final themed = hasTheme(context);

  Widget build(BuildContext context) {
    void close(bool discard) => Navigator.pop(context, discard);
    final dialog = builder != null
        ? Builder(builder: (context) => builder(context, close))
        : apple
            ? CupertinoAlertDialog(
                title: Text(title, style: titleStyle),
                content: Text(message, style: messageStyle),
                actions: [
                  CupertinoDialogAction(onPressed: () => close(false), child: Text(keepLabel, style: keepStyle)),
                  CupertinoDialogAction(
                      isDestructiveAction: true,
                      onPressed: () => close(true),
                      child: Text(discardLabel, style: discardStyle)),
                ],
              )
            : AlertDialog(
                title: Text(title, style: titleStyle),
                content: Text(message, style: messageStyle),
                actions: [
                  TextButton(onPressed: () => close(false), child: Text(keepLabel, style: keepStyle)),
                  Builder(
                    builder: (context) => TextButton(
                      style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                      onPressed: () => close(true),
                      child: Text(discardLabel, style: discardStyle),
                    ),
                  ),
                ],
              );
    return Localizations.override(
      context: context,
      delegates: [
        if (Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) == null)
          const _AnyLocale<MaterialLocalizations>(DefaultMaterialLocalizations()),
        if (Localizations.of<CupertinoLocalizations>(context, CupertinoLocalizations) == null)
          const _AnyLocale<CupertinoLocalizations>(DefaultCupertinoLocalizations()),
      ],
      child: apple || themed
          ? dialog
          : Theme(
              data: ThemeData(brightness: CupertinoTheme.maybeBrightnessOf(context) ?? Brightness.light),
              child: dialog,
            ),
    );
  }

  // Not showDialog, which insists on the app's localizations. A tap outside keeps editing, so the label says that.
  final navigator = Navigator.of(context, rootNavigator: true);
  final discard = await navigator.push<bool>(
    apple
        ? CupertinoDialogRoute(
            context: context,
            builder: build,
            barrierDismissible: barrierDismissible ?? false,
            barrierColor: barrierColor,
            barrierLabel: keepLabel)
        : DialogRoute(
            context: context,
            builder: build,
            barrierDismissible: barrierDismissible ?? true,
            barrierColor: barrierColor ?? Colors.black54,
            barrierLabel: keepLabel,
            themes: InheritedTheme.capture(from: context, to: navigator.context),
            traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
          ),
  );
  return discard ?? false;
}

/// Flutter's English strings whatever the locale. Of them, the dialog only uses the one that announces an alert.
class _AnyLocale<T> extends LocalizationsDelegate<T> {
  const _AnyLocale(this.strings);

  final T strings;

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<T> load(Locale locale) => SynchronousFuture(strings);

  @override
  bool shouldReload(_AnyLocale<T> old) => false;
}
