# exit_guard

Asks before someone leaves a Flutter form with unsaved changes. One widget, no dependencies.

[![CI](https://github.com/edura-labs/exit_guard/actions/workflows/ci.yml/badge.svg)](https://github.com/edura-labs/exit_guard/actions/workflows/ci.yml)
[![Licence: MIT](https://img.shields.io/badge/licence-MIT-blue.svg)](https://github.com/edura-labs/exit_guard/blob/main/LICENSE)

```dart
ExitGuard(
  listenable: Listenable.merge([_name, _email]),
  value: () => (_name.text, _email.text, _plan),
  child: Scaffold(...),
)
```

Nothing changed, or changed back? The page closes as usual. Otherwise the person chooses between "Keep editing" and
"Discard".

## Why not just PopScope?

Flutter's `PopScope` can hold a page open, and `exit_guard` is built on it. It adds:

- **Noticing changes.** Return what can be edited as a record. The guard compares it with what it was at the start.
- **The iOS swipe.** Flutter switches the back swipe off while a page is held open, so the person swipes and nothing
  happens. `exit_guard` asks instead.
- **The question**, in the style of the platform, shown once however often back is pressed.
- **Leaving properly**, also from the first page of the app or of a nested navigator.

## Use

Put the guard around the whole page, one per page. `value` returns everything the person can edit. `listenable` says when
it may have changed. Changes you make with `setState` in the widget that builds the guard need no `listenable`.

**Save and leave.** Call `Navigator.pop(context)`. It never asks.

**Save and stay**, or load the form after the page opens. Tell the guard to start again from what is there now:

```dart
final _guard = GlobalKey<ExitGuardState>();

ExitGuard(key: _guard, ...);

_guard.currentState!.markSaved();
```

**Your own close or cancel button.** Call `Navigator.maybePop(context)`, which asks when it needs to.

**Your own words or language:**

```dart
ExitGuard(
  confirm: (context) => showDiscardDialog(
    context,
    title: 'Abandonner les modifications ?',
    message: 'Elles ne sont pas enregistrées.',
    keepLabel: 'Continuer',
    discardLabel: 'Abandonner',
  ),
  ...
)
```

**Your own dialog.** `confirm` can show anything. Complete with `true` to leave.

## What it cannot catch

- **Dragging a bottom sheet down.** Flutter closes the sheet without asking the page. Pass `enableDrag: false` to
  `showModalBottomSheet`.
- **`Navigator.pop`, and replacing pages** with `pushReplacement`, `popUntil` or go_router's `context.go`.
- **Closing the browser tab**, the browser's own back button in some routers, closing a desktop window, or closing the app from the app switcher.

## Good to know

- Lists, sets and maps are equal only to themselves. Put them in `value` as text, as in `_tags.join(',')`. The same list
  with an item added would look unchanged.
- Apps on the `material_ui` package work too. The default question can't read their theme, so it uses Flutter's own
  colours, light or dark as the device is set. Wrap the app in `MaterialUiCompatibilityBridge`, or show your own dialog
  from `confirm`, to match your theme.

Works on Android, iOS, web, macOS, Windows and Linux, with Flutter 3.27 and later.
