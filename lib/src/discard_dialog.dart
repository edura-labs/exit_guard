import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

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
  final discard = await showAdaptiveDialog<bool>(
    context: context,
    builder: (context) {
      void close(bool discard) => Navigator.pop(context, discard);
      final apple = switch (Theme.of(context).platform) {
        TargetPlatform.iOS || TargetPlatform.macOS => true,
        _ => false,
      };
      return AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: apple
            ? [
                CupertinoDialogAction(onPressed: () => close(false), child: Text(keepLabel)),
                CupertinoDialogAction(
                  isDestructiveAction: true,
                  onPressed: () => close(true),
                  child: Text(discardLabel),
                ),
              ]
            : [
                TextButton(onPressed: () => close(false), child: Text(keepLabel)),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                  onPressed: () => close(true),
                  child: Text(discardLabel),
                ),
              ],
      );
    },
  );
  return discard ?? false;
}
