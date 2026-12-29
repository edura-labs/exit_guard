## 0.2.0

- `ExitGuard` takes `enabled`, and `isSame` to compare values your own way.
- `showDiscardDialog` takes text styles, `barrierColor`, `barrierDismissible`, `platform`, and `builder` for a dialog of
  your own.
- The README shows recordings from the iPhone simulator, in light and dark mode.

## 0.1.0

First release.

- `ExitGuard` asks before a page, dialog or sheet with unsaved changes is left.
- It also asks on the iOS swipe from the edge, which Flutter otherwise switches off without a word.
- `showDiscardDialog` asks in the style of the platform, in your own words if you like.
- `markSaved` starts again after saving in place or loading the form.
- Works on Android, iOS, web, macOS, Windows and Linux, in Material, Cupertino and `material_ui` apps.
