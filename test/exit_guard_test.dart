// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:exit_guard/exit_guard.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late TextEditingController name;
  late GlobalKey<ExitGuardState> guard;
  late GlobalKey<NavigatorState> navigator;
  setUp(() {
    name = TextEditingController(text: 'Ada');
    guard = GlobalKey();
    navigator = GlobalKey();
  });
  tearDown(() => name.dispose());

  Widget form({Future<bool> Function(BuildContext)? confirm}) => ExitGuard(
        key: guard,
        listenable: name,
        value: () => (name.text, 1),
        confirm: confirm ?? showDiscardDialog,
        child: Scaffold(
          appBar: AppBar(title: const Text('Form')),
          body: TextField(controller: name),
        ),
      );

  Future<void> open(WidgetTester tester, {Widget? page, TextDirection direction = TextDirection.ltr}) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        builder: (_, child) => Directionality(textDirection: direction, child: child!),
        home: const Scaffold(body: Text('Home')),
      ),
    );
    unawaited(navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => page ?? form())));
    await tester.pumpAndSettle();
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  final question = find.text('Discard changes?');
  final apple = TargetPlatformVariant.only(TargetPlatform.iOS);

  testWidgets('leaves at once when nothing changed', (tester) async {
    await open(tester);
    await systemBack(tester);
    expect(question, findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('asks on system back, and stays or leaves as told', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'Grace');
    await tester.pump();
    await systemBack(tester);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Form'), findsOneWidget);
    expect(name.text, 'Grace');

    await systemBack(tester);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  }, variant: TargetPlatformVariant.all());

  testWidgets('asks on the app bar back button, and a tap outside the question keeps the form', (tester) async {
    await open(tester);
    name.text = 'Grace';
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(question, findsNothing);
    expect(find.text('Form'), findsOneWidget);
  });

  testWidgets('does not ask once a change is undone', (tester) async {
    await open(tester);
    name.text = 'Grace';
    await tester.pump();
    name.text = 'Ada';
    await tester.pump();
    await systemBack(tester);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('markSaved starts again from the present value', (tester) async {
    await open(tester);
    name.text = 'Grace';
    expect(guard.currentState!.hasChanges, isTrue);
    guard.currentState!.markSaved();
    await tester.pump();
    expect(guard.currentState!.hasChanges, isFalse);
    await systemBack(tester);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('Navigator.pop leaves without asking', (tester) async {
    await open(tester);
    name.text = 'Grace';
    await tester.pump();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(question, findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('setState in the owner is noticed without a listenable', (tester) async {
    var plan = 'free';
    await open(
      tester,
      page: StatefulBuilder(
        builder: (context, setState) => ExitGuard(
          value: () => plan,
          child: Scaffold(
            body: TextButton(onPressed: () => setState(() => plan = 'pro'), child: const Text('Upgrade')),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Upgrade'));
    await tester.pump();
    await systemBack(tester);
    expect(question, findsOneWidget);
  });

  testWidgets('asks only once at a time', (tester) async {
    var asked = 0;
    await open(
      tester,
      page: form(
        confirm: (_) async {
          asked++;
          await Future<void>.delayed(const Duration(seconds: 1));
          return false;
        },
      ),
    );
    name.text = 'Grace';
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 2));
    expect(asked, 1);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(seconds: 2));
    expect(asked, 2);
  });

  testWidgets('does not close a page that opened while asking', (tester) async {
    await open(tester, page: form(confirm: (_) => Future.delayed(const Duration(seconds: 1), () => true)));
    name.text = 'Grace';
    await tester.pump();
    await tester.binding.handlePopRoute();
    unawaited(
        navigator.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('Call')))));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text('Call'), findsOneWidget);
  });

  testWidgets('stays quiet when another PopScope stopped the page', (tester) async {
    await open(tester, page: PopScope(canPop: false, child: form()));
    await systemBack(tester);
    expect(question, findsNothing);
    expect(find.text('Form'), findsOneWidget);
  });

  testWidgets('asks on a tap outside a sheet', (tester) async {
    await open(tester, page: const Scaffold(body: Text('Page')));
    unawaited(
      showModalBottomSheet<void>(
        context: tester.element(find.text('Page')),
        enableDrag: false,
        builder: (_) => ExitGuard(listenable: name, value: () => name.text, child: const SizedBox(height: 200)),
      ),
    );
    await tester.pumpAndSettle();
    name.text = 'Grace';
    await tester.pump();
    await tester.tapAt(const Offset(200, 50));
    await tester.pumpAndSettle();
    expect(question, findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Page'), findsOneWidget);
  });

  testWidgets('closes the app from its first page', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(MaterialApp(home: form()));
    name.text = 'Grace';
    await tester.pump();
    await systemBack(tester);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(calls, contains('SystemNavigator.pop'));
  });

  testWidgets('leaves the outer page from the first page of a nested navigator', (tester) async {
    await open(
      tester,
      page: Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => form())),
    );
    name.text = 'Grace';
    await tester.pump();
    unawaited(Navigator.maybePop(tester.element(find.byType(TextField))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('works in a CupertinoApp', (tester) async {
    await tester.pumpWidget(CupertinoApp(navigatorKey: navigator, home: const Text('Home')));
    unawaited(navigator.currentState!.push(
      CupertinoPageRoute<void>(
        builder: (_) => ExitGuard(listenable: name, value: () => name.text, child: const Text('Form')),
      ),
    ));
    await tester.pumpAndSettle();
    name.text = 'Grace';
    await tester.pump();
    await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  }, variant: apple);

  testWidgets('asks without the localizations and theme of a MaterialApp, in any language', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        pageRouteBuilder: <T>(settings, builder) => PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, __) => builder(context),
        ),
        home: ExitGuard(listenable: name, value: () => name.text, child: const Text('Form')),
      ),
    );
    name.text = 'Grace';
    await tester.pump();
    await systemBack(tester);
    expect(question, findsOneWidget);
    final apple = {TargetPlatform.iOS, TargetPlatform.macOS}.contains(defaultTargetPlatform);
    expect(find.byType(CupertinoAlertDialog), apple ? findsOneWidget : findsNothing);
    if (!apple) expect(Theme.of(tester.element(question)).brightness, Brightness.dark);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(question, findsNothing);
  }, variant: TargetPlatformVariant.all());

  group('the iOS swipe', () {
    testWidgets('closes the page by itself while nothing changed', (tester) async {
      await open(tester);
      await tester.dragFrom(const Offset(5, 300), const Offset(600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
    }, variant: apple);

    testWidgets('asks once something changed, and keeps the field in focus', (tester) async {
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Grace');
      await tester.pump();
      expect(tester.state<EditableTextState>(find.byType(EditableText)).widget.focusNode.hasFocus, isTrue);
      await tester.dragFrom(const Offset(5, 300), const Offset(10, 0));
      await tester.dragFrom(const Offset(300, 300), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(question, findsNothing);
      await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(question, findsOneWidget);
    }, variant: apple);

    testWidgets('starts from the right in right-to-left apps', (tester) async {
      await open(tester, direction: TextDirection.rtl);
      name.text = 'Grace';
      await tester.pump();
      await tester.dragFrom(const Offset(795, 300), const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(question, findsOneWidget);
    }, variant: apple);

    testWidgets('is not added on Android', (tester) async {
      await open(tester);
      name.text = 'Grace';
      await tester.pump();
      await tester.dragFrom(const Offset(5, 300), const Offset(200, 0));
      await tester.pumpAndSettle();
      expect(question, findsNothing);
    });
  });

  testWidgets('does not ask when it is not enabled, or when isSame says nothing changed', (tester) async {
    Widget page({bool enabled = true}) => ExitGuard(
          key: guard,
          enabled: enabled,
          value: () => name.text,
          listenable: name,
          isSame: (saved, now) => (saved! as String).trim() == (now! as String).trim(),
          child: const Scaffold(body: Text('Form')),
        );
    for (final (enabled, text, asks) in [(false, 'Grace', false), (true, 'Ada ', false), (true, 'Grace', true)]) {
      name.text = 'Ada';
      await open(tester, page: page(enabled: enabled));
      name.text = text;
      await tester.pump();
      await systemBack(tester);
      expect(question, asks ? findsOneWidget : findsNothing);
      expect(find.text('Home', skipOffstage: false), findsOneWidget);
      if (!asks) expect(find.text('Form'), findsNothing);
    }
  });

  testWidgets('the question takes styles, another platform and a barrier', (tester) async {
    await open(
      tester,
      page: form(
        confirm: (context) => showDiscardDialog(
          context,
          platform: TargetPlatform.iOS,
          titleStyle: const TextStyle(fontSize: 31),
          discardStyle: const TextStyle(color: Color(0xFF123456)),
          barrierDismissible: true,
        ),
      ),
    );
    name.text = 'Grace';
    await tester.pump();
    await systemBack(tester);
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    TextStyle styleOf(String text) =>
        tester.widget<RichText>(find.descendant(of: find.text(text), matching: find.byType(RichText))).text.style!;
    expect(styleOf('Discard changes?').fontSize, 31);
    expect(styleOf('Discard').color, const Color(0xFF123456));
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(question, findsNothing);
    expect(find.text('Form'), findsOneWidget);
  });

  testWidgets('builder replaces the whole question', (tester) async {
    await open(
      tester,
      page: form(
        confirm: (context) => showDiscardDialog(
          context,
          builder: (_, close) => Center(child: TextButton(onPressed: () => close(true), child: const Text('Bye'))),
        ),
      ),
    );
    name.text = 'Grace';
    await tester.pump();
    await systemBack(tester);
    expect(question, findsNothing);
    await tester.tap(find.text('Bye'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
  }, variant: TargetPlatformVariant.all());
}
