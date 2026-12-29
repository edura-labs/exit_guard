// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'platform.dart';

/// Asks whether to discard unsaved changes, in the style of the platform. Completes with true to discard them.
///
/// `ExitGuard` shows this by default. Call it from `ExitGuard.confirm` to change or translate the words.
Future<bool> showDiscardDialog(
  BuildContext context, {
  String title = 'Discard changes?',
  String message = 'Your changes have not been saved.',
  String keepLabel = 'Keep editing',
  String discardLabel = 'Discard',
}) async {
  final apple = isApple(context);
  // A CupertinoApp, or an app on the material_ui package, has no theme or localizations that this dialog can read.
  final themed = hasTheme(context);

  Widget build(BuildContext context) {
    void close(bool discard) => Navigator.pop(context, discard);
    final dialog = apple
        ? CupertinoAlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              CupertinoDialogAction(onPressed: () => close(false), child: Text(keepLabel)),
              CupertinoDialogAction(isDestructiveAction: true, onPressed: () => close(true), child: Text(discardLabel)),
            ],
          )
        : AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(onPressed: () => close(false), child: Text(keepLabel)),
              Builder(
                builder: (context) => TextButton(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  onPressed: () => close(true),
                  child: Text(discardLabel),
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
        ? CupertinoDialogRoute(context: context, builder: build, barrierDismissible: false, barrierLabel: keepLabel)
        : DialogRoute(
            context: context,
            builder: build,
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
