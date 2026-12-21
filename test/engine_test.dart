import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';
import 'package:night_run/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  // A tap list that escapes each mission: (seconds, signal).
  final solutions = <List<(double, int)>>[
    [(8, 0)],
    [(8, 0), (14, 1)],
    [(3.25, 0), (9, 1), (12.25, 2), (14, 2)],
    [(0, 0), (0, 1), (5.7, 1), (8.5, 2), (10.25, 3), (13.75, 3)],
    [
      (0.75, 0),
      (3.25, 1),
      (6.5, 0),
      (11.25, 2),
      (11.25, 4),
      (13.5, 2),
      (16.25, 3),
      (17.5, 4),
    ],
    [(2.75, 0), (4.75, 2), (13.25, 2)],
    [(0.5, 0), (3.75, 2), (8.75, 0)],
    [(2.75, 0), (3.25, 1), (5.0, 1), (15.75, 2)],
    [(2.25, 1), (3.25, 1), (6.0, 0), (8.75, 0)],
    [(0.0, 1), (2.0, 2), (5.5, 3), (8.75, 1)],
    [(5.25, 1), (5.75, 0), (8.25, 0)],
    [(2.75, 1), (6.25, 3), (7.5, 0), (13.0, 0)],
    [(0.0, 1), (0.0, 2), (2.25, 0), (6.5, 1)],
    [(0.0, 0), (0.0, 3), (2.5, 2), (4.5, 1), (7.0, 1)],
    [(3.25, 1), (4.5, 0), (6.25, 0), (7.25, 2), (12.0, 3)],
    [(2.50, 2), (4.75, 0), (5.75, 0)],
    [(2.50, 1), (5.00, 0), (10.50, 0)],
    [(0.00, 2), (2.75, 0), (12.00, 0)],
    [(1.75, 0), (7.00, 3), (9.00, 3)],
    [(1.25, 0), (3.00, 1), (5.75, 0)],
    [(1.50, 0), (2.75, 0), (5.75, 1), (7.50, 1)],
    [(3.25, 0), (6.50, 2), (7.00, 1)],
    [(0.00, 0), (4.00, 2), (4.75, 3)],
    [(0.00, 0), (0.00, 1), (2.50, 2)],
    [(2.50, 0), (5.25, 1), (8.00, 2), (12.50, 2)],
    [(0.25, 2), (1.25, 0), (2.50, 0), (4.00, 1)],
    [(0.00, 0), (0.00, 3), (2.25, 2), (4.75, 2)],
    [(0.25, 1), (2.50, 2), (5.00, 0)],
    [(0.00, 3), (2.50, 4), (3.00, 1), (4.75, 4)],
    [(0.25, 3), (2.25, 2), (5.50, 1), (7.00, 1)],
    [(0.00, 3), (11.25, 1), (14.00, 3), (15.25, 0)],
    [(2.25, 2), (6.00, 2), (6.50, 0), (8.75, 0)],
    [(1.50, 0), (3.00, 0), (9.50, 1), (13.75, 1)],
    [(3.00, 1), (5.00, 1), (5.75, 3), (6.75, 2), (8.25, 2)],
    [(0.25, 1), (1.25, 0), (4.50, 2), (5.75, 2)],
    [(0.00, 0), (2.50, 2), (4.25, 1), (7.50, 1)],
    [(0.75, 3), (2.25, 2), (4.50, 1), (6.75, 3)],
    [(0.00, 0), (1.50, 1), (3.00, 1), (4.25, 2)],
    [(1.25, 0), (7.75, 1), (8.50, 1), (11.75, 2)],
    [(0.00, 1), (1.00, 2), (8.00, 3), (15.25, 2)],
    [(0.00, 1), (0.00, 2), (10.25, 0), (11.75, 0)],
    [(0.00, 0), (0.00, 2), (2.00, 1), (6.75, 3)],
    [(0.25, 4), (1.75, 0), (8.25, 3), (10.50, 1)],
    [(3.00, 1), (5.00, 2), (8.50, 2), (11.75, 0), (13.50, 0)],
    [(8.25, 1), (10.25, 2), (13.50, 3), (14.00, 0)],
    [(0.25, 3), (2.25, 1), (4.75, 3), (6.50, 2), (7.50, 2)],
    [(0.00, 2), (2.00, 3), (4.25, 0), (14.00, 0)],
    [(0.00, 0), (2.75, 1), (8.25, 2), (9.00, 3), (11.00, 3)],
    [(2.00, 2), (2.50, 2), (3.00, 3), (7.75, 1), (8.50, 0), (10.75, 0)],
    [(0.00, 0), (2.50, 2), (5.75, 3), (10.25, 1), (13.50, 0), (19.25, 2), (21.50, 0), (22.50, 0)],
  ];
  Run replay(Mission mission, List<(double, int)> taps, [double offset = 0]) {
    final run = Run(mission)..phase = Phase.driving;
    for (final (at, id) in taps) {
      final when = math.max(0.0, at + offset);
      if (when > run.elapsed) run.tick(when - run.elapsed);
      run.toggle(id);
    }
    run.tick(40);
    return run;
  }

  test('There are three districts of five missions', () {
    expect(missions.length, districts.length * perDistrict);
    expect(solutions.length, missions.length);
  });
  for (final (level, mission) in missions.indexed) {
    test('${mission.name} is playable with early and late inputs', () {
      // The first five allow half a second, the rest a quarter.
      final slack = level < 5 ? .5 : .25;
      for (final offset in [-slack, 0.0, slack]) {
        final run = replay(mission, solutions[level], offset);
        expect(run.phase, Phase.won, reason: 'shift $offset');
        expect(run.elapsed, lessThanOrEqualTo(mission.seconds));
      }
      // Waiting for the lights alone never gets the car through.
      expect(replay(mission, []).phase, isNot(Phase.won));
      // Par is a fair target: at least the time it takes to drive the route.
      expect(mission.par, greaterThan(mission.path.length / mission.path.speed));
      expect(mission.par, lessThan(mission.seconds));
    });
  }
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
  test('Escapes pay coins, open the next mission and buy garage items', () async {
    SharedPreferences.setMockInitialValues({});
    final p = Progress(await SharedPreferences.getInstance());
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
  });
}
