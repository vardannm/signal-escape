import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';
import 'package:night_run/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // The same level files the game loads from its assets.
  missions = parseLevels({
    for (final file in Directory('assets/levels').listSync().whereType<File>())
      if (file.path.endsWith('.json'))
        file.path.replaceAll('\\', '/'): file.readAsStringSync(),
  });

  // Press the road action once in range, leaving room for reaction time.
  void handleObstacle(Run run) {
    final event = run.encounter;
    if (event != null && event.gap <= 80 && event.actionable) {
      expect(event.activate(), isTrue);
    }
  }

  Run replay(Mission mission, List<(double, int)> taps, [double offset = 0]) {
    final run = Run(mission)..phase = Phase.driving;
    void advance(double until) {
      while (run.phase == Phase.driving && until - run.elapsed > 1e-6) {
        run.tick(math.min(1 / 60, until - run.elapsed));
        handleObstacle(run);
      }
    }

    for (final (at, id) in taps) {
      final when = math.max(0.0, at + offset);
      advance(when);
      run.toggle(id);
    }
    advance(40);
    return run;
  }

  test(
    'Every extra street can be cleared within its clock and switch allowance',
    () {
      for (final (i, m) in missions.indexed) {
        for (final route in [m, ?m.heist]) {
          expect(
            route.stages.length,
            i < 2
                ? 0
                : i >= 25 || i % 5 == 4
                ? 2
                : 1,
          );
          for (final street in route.stages) {
            expect(street.obstacle!.kind, route.obstacle!.kind);
            expect(street.path.nodes, isNot(route.path.nodes));
            expect(
              street.switchLimit,
              greaterThanOrEqualTo(street.solution.length),
            );
            for (final shift in [-.25, 0.0, .25]) {
              final result = replay(street, street.solution, shift);
              expect(
                result.phase,
                Phase.won,
                reason: '${m.name} ${street.stageIndex} $shift',
              );
              if (shift == 0)
                expect(result.elapsed, lessThanOrEqualTo(street.par));
            }
            expect(replay(street, []).phase, isNot(Phase.won));
            final setup = Run(street);
            for (int j = 0; j < street.switchLimit! + 1; j++) setup.toggle(0);
            expect(setup.switchesLeft, 0);
          }
        }
      }
    },
  );

  test(
    'Old records preserve unlocks without beating new chase times',
    () async {
      SharedPreferences.setMockInitialValues({
        'best45': 12.0,
        'heistBest45': 18.0,
        'allLevels': false,
      });
      final p = Progress(await SharedPreferences.getInstance());
      expect(p.unlocked(46), true);
      expect(p.stars(45), 3);
      expect(p.best(45), isNull);
      expect(p.escape(45, 44).record, true);
      expect(p.best(45), 44);
      expect(p.escape(45, 47, heist: true).firstHeist, false);
    },
  );

  test('Every district is full and every level has a solution', () {
    expect(missions.length, districts.length * perDistrict);
    for (final m in missions) {
      expect(m.solution, isNotEmpty, reason: m.name);
      for (final (_, signal) in m.solution) {
        expect(
          signal,
          inInclusiveRange(0, m.lights.length - 1),
          reason: m.name,
        );
      }
    }
  });
  for (final (level, mission) in missions.indexed) {
    test('${mission.name} is playable with early and late inputs', () {
      // The first five allow half a second, the rest a quarter.
      final slack = level < 5 ? .5 : .25;
      for (final offset in [-slack, 0.0, slack]) {
        final run = replay(mission, mission.solution, offset);
        expect(run.phase, Phase.won, reason: 'shift $offset');
        expect(run.elapsed, lessThanOrEqualTo(mission.seconds));
      }
      // Waiting for the lights alone never gets the car through.
      expect(replay(mission, []).phase, isNot(Phase.won));
      // Par is a fair target: at least the time it takes to drive the route.
      expect(
        mission.par,
        greaterThan(mission.path.length / mission.path.speed),
      );
      expect(mission.par, lessThan(mission.seconds));
    });
  }
  test(
    'Linked lights change as one and a timed switch flips back in game time',
    () {
      final pair = Run(missions[2]);
      final start = pair.signals.map((s) => s.vertical).toList();
      pair.toggle(0);
      expect(pair.changes, 1);
      expect(pair.signals.map((s) => s.vertical), [
        !start[0],
        start[1],
        !start[2],
      ]);
      pair.toggle(2);
      expect(pair.signals.map((s) => s.vertical), start);

      final run = Run(missions[3])..slowMotion = true;
      final signal = run.signals[3];
      final initial = signal.vertical;
      run.toggle(3);
      run.tick(5);
      expect(signal.timer, 3);
      run.phase = Phase.driving;
      run.tick(4);
      expect(signal.vertical, !initial);
      expect(signal.timer, closeTo(.4, .0001));
      run.phase = Phase.paused;
      run.tick(2);
      expect(signal.timer, closeTo(.4, .0001));
      run.phase = Phase.driving;
      run.tick(.7);
      expect(signal.vertical, initial);
      run.toggle(3);
      run.toggle(3);
      expect(signal.timer, 0);
      expect(signal.vertical, initial);
    },
  );

  test('Each district has a distinct heist and valid special signals', () {
    for (final (index, level) in missions.indexed) {
      expect(level.heist != null, index % perDistrict == 0);
      for (final m in [level, ?level.heist]) {
        final spec = m.obstacle!;
        expect(spec.kind, Hazard.values[districtOf(index)], reason: m.name);
        if (spec.kind != Hazard.surge) {
          expect(
            spec.at,
            inInclusiveRange(65, m.path.length - 60),
            reason: m.name,
          );
          final spot = m.path.sample(spec.at).at;
          for (final signal in m.lights.keys) {
            expect((signal - spot).distance, greaterThan(50), reason: m.name);
          }
          if (m.pickup != null)
            expect((m.pickup! - spec.at).abs(), greaterThan(105));
        }
        if (spec.kind == Hazard.firewall) {
          expect(spec.control, inInclusiveRange(0, m.lights.length - 1));
        }
        expect(m.linked.length, anyOf(0, 2), reason: m.name);
        for (final i in [...m.linked, ...m.timers.keys]) {
          expect(i, inInclusiveRange(0, m.lights.length - 1));
        }
        expect(m.linked.intersection(m.timers.keys.toSet()), isEmpty);
        if (m.pickup != null) {
          expect(m.path.nodes, isNot(equals(level.path.nodes)));
          expect(m.path.nodes.first, level.path.nodes.first);
          expect(m.path.nodes.last, level.path.nodes.last);
          expect(
            m.pickup!,
            inInclusiveRange(
              Run.pickupRadius,
              m.path.length - Run.pickupRadius,
            ),
          );
          expect(replay(m, m.solution).phase, Phase.missed, reason: m.name);
        }
      }
    }
  });

  for (final mission in missions.map((level) => level.heist).nonNulls) {
    test('${mission.name} works with early and late taps and pickups', () {
      for (final offset in [-.25, 0.0, .25]) {
        for (final threshold in [47.0, 0.0, -44.0]) {
          final run = Run(mission)..phase = Phase.driving;
          void advance(double time) {
            while (run.phase == Phase.driving && time - run.elapsed > 1e-6) {
              run.tick(math.min(1 / 60, time - run.elapsed));
              handleObstacle(run);
              if (!run.carrying && run.toPickup <= threshold) {
                expect(run.grab(), isTrue);
                expect(run.grab(), isFalse);
                expect(run.radar, greaterThan(Run.detection));
              }
            }
          }

          for (final (at, index) in mission.solution) {
            advance(at + offset);
            run.toggle(index);
          }
          advance(mission.seconds + 1);
          expect(
            run.phase,
            Phase.won,
            reason: 'shift $offset, grab $threshold',
          );
          expect(run.carrying, isTrue);
          if (offset == 0) expect(run.elapsed, lessThanOrEqualTo(mission.par));
        }
      }
    });
  }

  test('Close passes pay once per patrol, only on a successful run', () async {
    final run = Run(missions[1])..phase = Phase.driving;
    run.tick(5);
    expect(run.closeCalls, 0);
    run.tick(3);
    expect(run.closeCalls, 1);
    run.toggle(0);
    run.tick(6);
    run.toggle(1);
    run.tick(20);
    expect(run.phase, Phase.won);
    expect(run.closeCalls, 1);
    SharedPreferences.setMockInitialValues({'testShop': false});
    final p = Progress(await SharedPreferences.getInstance());
    final result = p.escape(1, run.elapsed, closeCalls: run.closeCalls);
    expect(
      p.coins,
      basePrize(run.mission) + result.stars * 20 + closeCallPrize,
    );
  });

  test('Heist bonus pays once and cannot bypass the campaign', () async {
    SharedPreferences.setMockInitialValues({
      'testShop': false,
      'allLevels': false,
    });
    final p = Progress(await SharedPreferences.getInstance());
    final first = p.escape(0, 16, heist: true);
    final repeat = p.escape(0, 15.8, heist: true);
    expect(first.prize - repeat.prize, heistPrize);
    expect(first.firstHeist, isTrue);
    expect(repeat.firstHeist, isFalse);
    expect(p.heistBest(0), 15.8);
    expect(p.best(0), isNull);
    expect(p.totalStars, 0);
    expect(p.cleared, 0);
    expect(p.coins, first.prize + repeat.prize);
  });

  test('Red light protects the car until timeout', () {
    final run = Run(missions.first)..phase = Phase.driving;
    run.tick(9);
    expect(run.player.stopped, isTrue);
    run.tick(20);
    expect(run.phase, Phase.timeout);
  });
  test('Crossing beside a stopped patrol triggers detection', () {
    final run = Run(missions.first)
      ..toggle(0)
      ..phase = Phase.driving;
    run.tick(12);
    expect(run.phase, Phase.caught);
    expect(run.cops.first.stopped, isTrue);
  });
  test('A jammer lets the car slip past a patrol waiting at red', () {
    final run = Run(missions.first)
      ..toggle(0)
      ..radar = jammedRadar
      ..phase = Phase.driving;
    run.tick(30);
    expect(run.phase, Phase.won);
  });
  test('Slow Motion scales the clock and movement together', () {
    final slow = Run(missions.first)
      ..slowMotion = true
      ..phase = Phase.driving;
    final normal = Run(missions.first)..phase = Phase.driving;
    slow.tick(1);
    normal.tick(.65);
    expect(slow.elapsed, closeTo(.65, .0001));
    expect(slow.player.distance, closeTo(normal.player.distance, .0001));
    expect(slow.remaining, closeTo(normal.remaining, .0001));
  });

  test('Test coins and purchases stay separate from earned rewards', () async {
    SharedPreferences.setMockInitialValues({
      'coins': 83,
      'gadget.overtime': 2,
      'paints': ['crimson'],
      'paint': 'crimson',
    });
    final prefs = await SharedPreferences.getInstance();
    final p = Progress(prefs);
    expect(p.testShop, Progress.preview);
    if (Progress.preview) {
      expect(p.coins, 10000);
      for (final paint in carPaints.skip(1)) {
        expect(p.buyPaint(paint), isTrue);
      }
      for (final kit in lightKits) {
        expect(p.selectKit(kit), isTrue);
      }
      for (final gadget in gadgets) {
        expect(p.buyGadget(gadget), isTrue);
        expect(p.use(gadget), isTrue);
      }
      expect(Progress(prefs).coins, 10000 - 2050 - 475 - 225);
    }
    final prize = p.escape(0, missions[0].par).prize;
    await prefs.setBool('testShop', false);
    expect(p.coins, 83 + prize);
    expect(p.paint.id, 'crimson');
    expect(p.owned, {'gold', 'crimson'});
    expect(p.kit, isNull);
    expect(p.lights, isEmpty);
    expect(p.stock(overtime), 2);
  });

  test('Neon kits persist and only charge once', () async {
    SharedPreferences.setMockInitialValues({'testShop': false});
    final p = Progress(await SharedPreferences.getInstance());
    final kit = lightKits.first;
    expect(p.selectKit(kit), false);
    p.coins = kit.price;
    expect(p.selectKit(kit), true);
    expect(Progress(p.prefs).kit, kit);
    expect(p.coins, 0);
    expect(p.selectKit(kit), true);
    expect(p.kit, isNull);
    expect(p.selectKit(kit), true);
    expect(p.kit, kit);
  });

  test('Overtime adds to the clock', () {
    final run = Run(missions.first)
      ..bonus = overtimeSeconds
      ..phase = Phase.driving;
    run.tick(26);
    expect(run.phase, Phase.driving);
    expect(run.remaining, closeTo(2, .01));
  });
  test('Stars follow the par time', () {
    final m = missions.first;
    expect(m.stars(null), 0);
    expect(m.stars(m.par), 3);
    expect(m.stars(m.par + .1), 2);
    expect(m.stars((m.par + m.seconds) / 2 + .1), 1);
  });
  test(
    'Escapes pay coins, open the next mission and buy garage items',
    () async {
      SharedPreferences.setMockInitialValues({'testShop': false});
      final p = Progress(await SharedPreferences.getInstance());
      expect(p.unlocked(missions.length - 1), Progress.preview);
      expect(p.cleared, 0);
      expect(p.totalStars, 0);
      p.current = missions.length - 1;
      await p.prefs.setBool('allLevels', false);
      expect(p.current, 0);
      expect(p.unlocked(2), isTrue);
      expect(p.unlocked(3), isFalse);
      final first = p.escape(2, missions[2].par);
      expect(first.stars, 3);
      expect(first.prize, basePrize(missions[2]) + 60);
      expect(p.unlocked(3), isTrue);
      // A slower escape pays only the base prize and keeps the best time.
      final again = p.escape(2, missions[2].par + 3);
      expect(again.prize, basePrize(missions[2]));
      expect(again.record, isFalse);
      expect(p.best(2), missions[2].par);
      p.coins = 250;
      expect(p.buyPaint(carPaints[1]), isTrue);
      expect(p.paint.id, carPaints[1].id);
      expect(p.coins, 50);
      expect(p.buyPaint(carPaints[2]), isFalse);
      expect(p.buyGadget(overtime), isFalse);
      p.coins = 200;
      expect(p.buyGadget(overtime), isTrue);
      expect(p.stock(overtime), 1);
      expect(p.use(overtime), isTrue);
      expect(p.use(overtime), isFalse);
      expect(p.finishTraining(), trainingPrize);
      expect(p.finishTraining(), 0);
    },
  );
}
