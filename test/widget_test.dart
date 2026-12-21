import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';
import 'package:night_run/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadMissions();
    await (FontLoader(
      'Barlow',
    )..addFont(rootBundle.load('assets/Display.ttf'))).load();
    final sdk = Platform.environment['FLUTTER_ROOT'];
    final font = File(
      '$sdk/engine/src/flutter/txt/third_party/fonts/Roboto-Medium.ttf',
    );
    if (font.existsSync()) {
      await (FontLoader('Roboto')..addFont(
            Future.value(ByteData.sublistView(font.readAsBytesSync())),
          ))
          .load();
    }
  });

  Future<void> settle(WidgetTester tester, [int ms = 500]) async {
    await tester.pump();
    await tester.pump(Duration(milliseconds: ms));
  }

  testWidgets('The opening plays, and a tap hurries it to the menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'audio': false, 'offered': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(NightRun(prefs));
    await tester.pump(const Duration(milliseconds: 900));
    // Mid-opening the menu cannot be pressed yet.
    await tester.tap(find.text('PLAY'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('START RUN'), findsNothing);
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('START RUN'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('PLAY'));
    await settle(tester);
    expect(find.text('START RUN'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Choose a mission, save settings and return home from pause', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'best0': 18.4, 'trained': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(NightRun(prefs, intro: false));
    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await settle(tester);
    }

    expect(find.textContaining('1 / ${missions.length} CLEARED'), findsOneWidget);
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await press('Sound effects');
    await press('Vibration');
    await press('Reduce motion');
    expect(prefs.getBool('audio'), false);
    expect(prefs.getBool('vibration'), false);
    expect(prefs.getBool('reduceMotion'), true);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await press('MISSIONS');
    expect(find.text('18.4 s'), findsOneWidget);
    // Two stars: 18.4 s is slower than par for the first mission.
    expect(
      find.byWidgetPredicate((w) => w is Stars && w.count == 2),
      findsOneWidget,
    );
    expect(find.text('Escape mission 03 to unlock'), findsOneWidget);
    await press('Double Take');
    expect(find.text('DOUBLE TAKE'), findsOneWidget);
    expect(find.byTooltip('Enable sound'), findsOneWidget);
    await press('START RUN');
    await press('PAUSE');
    await press('Main menu');
    expect(find.text('LEVEL 03'), findsOneWidget);
    await press('PLAY');
    expect(find.text('DOUBLE TAKE'), findsOneWidget);
  });

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('Play, pause, finish and switch missions at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({
        'audio': false,
        'trained': true,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(NightRun(prefs, intro: false));
      await tester.tap(find.text('PLAY'));
      await settle(tester, 400);
      await tester.tap(find.text('START RUN'));
      await tester.pump();
      await tester.tap(find.text('PAUSE'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('PAUSED'), findsOneWidget);
      await tester.tap(find.text('RESUME'));
      await tester.pump();
      for (int i = 0; i < 80; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.tap(find.bySemanticsLabel('Signal 1, vertical green'));
      for (int i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('ESCAPED'), findsOneWidget);
      expect(prefs.getDouble('best0'), lessThan(18));
      expect(prefs.getInt('coins'), greaterThanOrEqualTo(30));
      await tester.tap(find.text('NEXT MISSION'));
      await tester.pump();
      expect(find.text('CROSS TRAFFIC'), findsOneWidget);
      await tester.tap(find.byTooltip('Missions'));
      await settle(tester);
      await tester.ensureVisible(find.text('Double Take'));
      await tester.pump();
      await tester.tap(find.text('Double Take'));
      await settle(tester);
      expect(find.text('DOUBLE TAKE'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('A new player trains first and earns the training prize', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'audio': false});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(NightRun(prefs, intro: false));
    await tester.tap(find.text('PLAY'));
    await settle(tester, 400);
    expect(find.text('LESSON 1 / 4'), findsOneWidget);

    Future<void> drive(String until, [int limit = 300]) async {
      for (int i = 0; i < limit && find.text(until).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(until), findsOneWidget);
    }

    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await tester.pump();
    }

    // Lesson 1: read, start, arrive.
    await press('GOT IT');
    await press('START RUN');
    await drive('LESSON CLEAR');
    await press('NEXT LESSON');
    // Lesson 2: start, wait at red, switch the signal.
    await press('START RUN');
    await drive('Tap the signal to swing the green arrows to your lane.');
    await tester.tap(find.bySemanticsLabel(RegExp('Signal 1')));
    await drive('LESSON CLEAR');
    await press('NEXT LESSON');
    // Lesson 3: let the patrol pass first.
    await press('GOT IT');
    await press('START RUN');
    await drive('The road is clear. Tap the signal now!');
    await tester.tap(find.bySemanticsLabel(RegExp('Signal 1')));
    await drive('LESSON CLEAR');
    await press('NEXT LESSON');
    // Lesson 4: hold the patrol at red before starting.
    await press('GOT IT');
    await tester.tap(find.bySemanticsLabel(RegExp('Signal 1')));
    await tester.pump();
    await press('START RUN');
    await drive('TRAINING DONE');
    expect(prefs.getBool('trained'), isTrue);
    expect(prefs.getInt('coins'), 100);
    await press('PLAY MISSIONS');
    await settle(tester);
    expect(find.text('FIRST SHIFT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Buy a paint job and a gadget, then use it on a run', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({
      'audio': false,
      'trained': true,
      'coins': 500,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(NightRun(prefs, intro: false));
    await tester.tap(find.text('GARAGE'));
    await settle(tester);
    expect(find.text('EQUIPPED'), findsOneWidget);
    await tester.tap(find.text('200'));
    await tester.pump();
    expect(prefs.getString('paint'), 'crimson');
    expect(prefs.getInt('coins'), 300);
    await tester.ensureVisible(find.bySemanticsLabel('Buy Overtime'));
    await tester.tap(find.bySemanticsLabel('Buy Overtime'));
    await tester.pump();
    expect(prefs.getInt('gadget.overtime'), 1);
    expect(prefs.getInt('coins'), 240);
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    await tester.tap(find.text('PLAY'));
    await settle(tester);
    expect(find.text('00:23'), findsOneWidget);
    await tester.tap(find.byTooltip('Arm Overtime'));
    await tester.pump();
    await tester.tap(find.text('START RUN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('00:28'), findsOneWidget);
    expect(prefs.getInt('gadget.overtime'), 0);
    expect(tester.takeException(), isNull);
  });
}
