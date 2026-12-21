import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart' show CustomPaint, MaterialApp;
import 'package:night_run/city.dart' show District, RiverTraffic;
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

  testWidgets(
    'The live Greenlight Getaway menu tours districts without changing the mission',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({
        'audio': false,
        'trained': true,
        'mission': 25,
        'best24': 16.0,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(SignalEscape(prefs, intro: false));
      expect(find.text('GREENLIGHT'), findsOneWidget);
      expect(find.text('GETAWAY'), findsOneWidget);
      int visibleDistrict() =>
          tester
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .map((item) => item.painter)
              .whereType<District>()
              .single
              .index ~/
          perDistrict;
      expect(visibleDistrict(), 5);
      for (int i = 0; i < 145; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(visibleDistrict(), 6);
      await tester.flingFrom(const Offset(60, 345), const Offset(240, 0), 800);
      await settle(tester, 900);
      expect(visibleDistrict(), 5);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      await tester.ensureVisible(find.text('Reduce motion'));
      await tester.tap(find.text('Reduce motion'));
      await tester.pump();
      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      for (int i = 0; i < 145; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(visibleDistrict(), 5);
      await tester.flingFrom(
        const Offset(325, 345),
        const Offset(-240, 0),
        800,
      );
      await settle(tester);
      expect(visibleDistrict(), 6);
      expect(prefs.getInt('mission'), 25);
      await tester.tap(find.text('PLAY'));
      await settle(tester);
      expect(find.text('GREENWAY'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Greenlight Getaway title fits a narrow portrait screen', (
    tester,
  ) async {
    const width = 320.0;
    tester.view.physicalSize = const Size(width, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'audio': false});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Greenlight Getaway',
    );
    final first = tester.getRect(find.text('GREENLIGHT'));
    final second = tester.getRect(find.text('GETAWAY'));
    expect(first.left, greaterThanOrEqualTo(0));
    expect(second.left, greaterThan(first.right));
    expect(second.right, lessThanOrEqualTo(width));
    expect(first.height, greaterThan(24));

    await tester.tap(find.text('PLAY'));
    await settle(tester);
    expect(find.text('LESSON 1 / 4'), findsOneWidget);
    expect(find.text('GREENLIGHT '), findsOneWidget);
    expect(find.text('GETAWAY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final reduced in [false, true]) {
    testWidgets('River traffic follows Reduce Motion ($reduced) and pause', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 760);
      tester.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({
        'trained': true,
        'audio': false,
        'mission': 45,
        'best44': 12.0,
        'reduceMotion': reduced,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(SignalEscape(prefs, intro: false));
      await tester.tap(find.text('PLAY'));
      await settle(tester);
      double riverTime() => tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((widget) => widget.painter)
          .whereType<RiverTraffic>()
          .single
          .time;
      final before = riverTime();
      await tester.pump(const Duration(milliseconds: 90));
      expect(riverTime(), reduced ? equals(before) : greaterThan(before));
      await tester.tap(find.text('START RUN'));
      await tester.pump();
      await tester.tap(find.text('PAUSE'));
      await tester.pump();
      final stopped = riverTime();
      await tester.pump(const Duration(milliseconds: 200));
      expect(riverTime(), stopped);
    });
  }

  testWidgets('The Grid saves one result after all three streets', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({
      'trained': true,
      'audio': false,
      'mission': 45,
      'best44': 12.0,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
    await tester.tap(find.text('PLAY'));
    await settle(tester);
    final m = missions[45];
    for (final street in [m, ...m.stages]) {
      final index = street.stageIndex;
      expect(find.text('STAGE ${index + 1}/3'), findsOneWidget);
      expect(prefs.getDouble('chase.best45'), isNull);
      if (index > 0) {
        await tester.tap(find.bySemanticsLabel(RegExp('Signal 1,')));
        await tester.pump();
        await tester.tap(find.byTooltip('Reset signals'));
        await tester.pump();
        expect(
          find.text('${street.switchLimit} SWITCHES LEFT'),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.text(index == 0 ? 'START RUN' : 'DRIVE STAGE ${index + 1}'),
      );
      await tester.pump();
      int ms = 0;
      Future<void> advance(int until) async {
        while (ms < until) {
          final step = (until - ms).clamp(1, 100);
          await tester.pump(Duration(milliseconds: step));
          ms += step;
        }
      }

      for (final (at, id) in street.solution) {
        await advance((at * 1000).round());
        await tester.tap(find.bySemanticsLabel(RegExp('Signal ${id + 1},')));
        await tester.pump();
      }
      await advance(street.seconds * 1000);
    }
    expect(prefs.getDouble('chase.best45'), inInclusiveRange(40, 46));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'The Old Quarter guide freezes the clock and the gate action keeps the map still',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      SharedPreferences.setMockInitialValues({
        'trained': true,
        'audio': false,
        'mission': 15,
        'best14': 12.0,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(SignalEscape(prefs, intro: false));
      await tester.tap(find.text('PLAY'));
      await settle(tester);
      await tester.tap(find.text('HEIST +100'));
      await tester.pump();
      final light = find.bySemanticsLabel(RegExp('Signal 1,'));
      final point = tester.getCenter(light);
      await tester.tap(find.text('START RUN'));
      await tester.pump();
      expect(tester.getCenter(light), point);
      expect(find.text('OPEN GATE'), findsOneWidget);
      await tester.tap(find.text('City gate'));
      await settle(tester);
      expect(find.text(Hazard.gate.hint), findsOneWidget);
      for (int i = 0; i < 14; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('00:20'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await settle(tester);
      await tester.tap(find.text('OPEN GATE'));
      await tester.pump();
      expect(find.text('OPEN GATE'), findsNothing);
      expect(find.textContaining('Gate open'), findsOneWidget);
      expect(tester.getCenter(light), point);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('The opening plays, and a tap hurries it to the menu', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'audio': false, 'offered': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs));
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
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
    Future<void> press(String text) async {
      await tester.tap(find.text(text));
      await settle(tester);
    }

    expect(
      find.textContaining('1 / ${missions.length} CLEARED'),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Settings'));
    await settle(tester);
    await press('Music');
    expect(prefs.getBool('music'), false);
    await press('Game sound');
    await press('Vibration');
    if (Progress.preview) {
      await press('Test shop');
      expect(prefs.getBool('testShop'), false);
      await press('Unlock all levels');
    }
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
      SharedPreferences.setMockInitialValues({'audio': false, 'trained': true});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(SignalEscape(prefs, intro: false));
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

  testWidgets('Miss, retry and deliver the Glass Vault diamond', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({
      'trained': true,
      'audio': false,
      'reduceMotion': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
    await tester.tap(find.text('PLAY'));
    await settle(tester);
    await tester.tap(find.text('HEIST +100'));
    await tester.pump();
    expect(find.text('GLASS VAULT'), findsOneWidget);
    Future<void> drive(int frames) async {
      for (var i = 0; i < frames; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('START RUN'));
    await tester.pump();
    await drive(82);
    expect(find.text('MISSED PICKUP'), findsOneWidget);
    expect(prefs.getInt('coins'), isNull);
    await tester.tap(find.text('RETRY'));
    await tester.pump();
    expect(find.text('GLASS VAULT'), findsOneWidget);
    await tester.tap(find.text('START RUN'));
    await tester.pump();
    await drive(40);
    await tester.tap(find.bySemanticsLabel('Signal 1, horizontal green'));
    await drive(25);
    expect(find.text('GRAB NOW'), findsOneWidget);
    await tester.tap(find.text('GRAB'));
    await tester.pump();
    expect(find.text('DIAMOND SECURED'), findsOneWidget);
    await drive(30);
    await tester.tap(find.bySemanticsLabel('Signal 1, vertical green'));
    await drive(70);
    expect(find.text('HEIST COMPLETE'), findsOneWidget);
    expect(prefs.getDouble('heistBest0'), isNotNull);
    expect(prefs.getDouble('best0'), isNull);
    expect(prefs.getInt('coins'), greaterThanOrEqualTo(heistPrize));
    await tester.tap(find.text('PLAY ESCAPE'));
    await tester.pump();
    expect(find.text('FIRST SHIFT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pick a heist directly from the menu and from a mission', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({
      'audio': false,
      'trained': true,
      'heistBest0': 16.1,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
    await tester.tap(find.text('MISSIONS'));
    await settle(tester);
    expect(find.text('1 / 10 HEISTS'), findsOneWidget);
    expect(find.text('16.1 s'), findsOneWidget);
    await tester.tap(find.text('Glass Vault'));
    await settle(tester);
    expect(find.text('GLASS VAULT'), findsOneWidget);
    await tester.tap(find.text('ESCAPE'));
    await tester.pump();
    expect(find.text('FIRST SHIFT'), findsOneWidget);
    await tester.tap(find.byTooltip('Missions'));
    await settle(tester);
    await tester.tap(find.text('Glass Vault'));
    await settle(tester);
    expect(find.text('GLASS VAULT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A new player trains first and earns the training prize', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({'audio': false});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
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
      'testShop': false,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(SignalEscape(prefs, intro: false));
    await tester.tap(find.text('GARAGE'));
    await settle(tester);
    expect(find.text('EQUIPPED'), findsOneWidget);
    await tester.tap(find.text('200'));
    await tester.pump();
    expect(prefs.getString('paint'), 'crimson');
    expect(prefs.getInt('coins'), 300);
    await tester.ensureVisible(find.text('75'));
    await tester.tap(find.text('75'));
    await tester.pump();
    expect(prefs.getString('kit'), 'ice');
    await tester.ensureVisible(find.bySemanticsLabel('Buy Slow Motion'));
    await tester.tap(find.bySemanticsLabel('Buy Slow Motion'));
    await tester.pump();
    await tester.ensureVisible(find.bySemanticsLabel('Buy Overtime'));
    await tester.tap(find.bySemanticsLabel('Buy Overtime'));
    await tester.pump();
    expect(prefs.getInt('gadget.overtime'), 1);
    expect(prefs.getInt('coins'), 120);
    await tester.ensureVisible(find.byTooltip('Close'));
    await tester.tap(find.byTooltip('Close'));
    await settle(tester);
    await tester.tap(find.text('PLAY'));
    await settle(tester);
    expect(find.text('00:23'), findsOneWidget);
    await tester.tap(find.byTooltip('Arm Slow Motion'));
    await tester.tap(find.byTooltip('Arm Overtime'));
    await tester.pump();
    await tester.tap(find.text('START RUN'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('00:28'), findsOneWidget);
    expect(prefs.getInt('gadget.overtime'), 0);
    expect(prefs.getInt('gadget.focus'), 0);
    expect(tester.takeException(), isNull);
  });
}
