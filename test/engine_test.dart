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

  test('Every district is full and every level has a solution', () {
    expect(missions.length, districts.length * perDistrict);
    for (final m in missions) {
      expect(m.solution, isNotEmpty, reason: m.name);
      for (final (_, signal) in m.solution) {
        expect(signal, inInclusiveRange(0, m.lights.length - 1), reason: m.name);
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
