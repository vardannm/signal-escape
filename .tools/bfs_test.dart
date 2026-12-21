// Breadth-first search over signal switches. For each mission it prints the
// fastest escape, a short tap list that wins, and how much timing slack each
// tap has. Run with: scripts/flutter.ps1 test .tools/bfs_test.dart
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';

Run copy(Run r) {
  final n = Run(r.mission)
    ..phase = r.phase
    ..elapsed = r.elapsed
    ..changes = r.changes;
  n.player.distance = r.player.distance;
  for (int i = 0; i < r.cops.length; i++) {
    n.cops[i].distance = r.cops[i].distance;
  }
  for (int i = 0; i < r.signals.length; i++) {
    n.signals[i].vertical = r.signals[i].vertical;
  }
  return n;
}

typedef Taps = List<(double, int)>;

bool relevant(Run run, int k, double step) {
  final light = run.signals[k].at;
  for (final v in [run.player, ...run.cops]) {
    final s = v.road.sample(v.distance);
    final delta = light - s.at;
    final ahead = delta.dx * s.heading.dx + delta.dy * s.heading.dy;
    if ((delta - s.heading * ahead).distance > .01) continue;
    final gap = v.cop ? 32.0 : 51.0;
    if (ahead > gap - .01 && ahead < gap + v.road.speed * step * 2.2) {
      return true;
    }
  }
  return false;
}

double play(Mission m, Taps taps, [double shift = 0, int? only]) {
  final run = Run(m)..phase = Phase.driving;
  for (final (i, (t, id)) in taps.indexed) {
    final at = math.max(0.0, t + (only == null || only == i ? shift : 0));
    if (at > run.elapsed) run.tick(at - run.elapsed);
    if (run.phase != Phase.driving) break;
    run.toggle(id);
  }
  run.tick(60);
  return run.phase == Phase.won ? run.elapsed : -1;
}

(double, Taps)? solve(Mission m, {double step = .25, int beam = 1500}) {
  final rng = math.Random(9);
  var frontier = <String, (Run, Taps)>{};
  final n = m.lights.length;
  for (int c = 0; c < 1 << n; c++) {
    final r = Run(m)..phase = Phase.driving;
    final taps = <(double, int)>[];
    for (int i = 0; i < n; i++) {
      if ((c >> i & 1) == 1) {
        r.toggle(i);
        taps.add((0, i));
      }
    }
    frontier['$c'] = (r, taps);
  }
  for (double t = 0; t < m.seconds + .01; t += step) {
    final next = <String, (Run, Taps)>{};
    (double, Taps)? best;
    for (final (run, taps) in frontier.values) {
      // Toggle at most one signal per step, and only a signal that a car is
      // about to reach or waiting at: switching others changes nothing yet.
      for (int k = -1; k < n; k++) {
        if (k >= 0 && !relevant(run, k, step)) continue;
        final r = copy(run);
        final tt = [...taps];
        if (k >= 0 && t > 0) {
          r.toggle(k);
          tt.add((t, k));
        } else if (k >= 0) {
          continue;
        }
        r.tick(step);
        if (r.phase == Phase.won) {
          if (best == null || r.elapsed < best.$1) best = (r.elapsed, tt);
          continue;
        }
        if (r.phase != Phase.driving) continue;
        final left = (r.player.road.length - r.player.distance) /
            r.player.road.speed;
        if (left > r.remaining + .01) continue;
        final key = StringBuffer();
        for (final s in r.signals) {
          key.write(s.vertical ? '1' : '0');
        }
        key.write('|${r.player.distance.toStringAsFixed(1)}');
        for (final c in r.cops) {
          key.write('|${c.distance.toStringAsFixed(1)}');
        }
        next.putIfAbsent(key.toString(), () => (r, tt));
      }
    }
    if (best != null) return best;
    if (next.length > beam) {
      // Keep the cars furthest along, plus a random spread of the rest.
      final all = next.entries.toList()
        ..sort(
          (x, y) =>
              y.value.$1.player.distance.compareTo(x.value.$1.player.distance),
        );
      final keep = all.take(beam ~/ 2).toList();
      final rest = all.skip(beam ~/ 2).toList()..shuffle(rng);
      keep.addAll(rest.take(beam ~/ 2));
      next
        ..clear()
        ..addEntries(keep);
    }
    frontier = next;
    if (frontier.isEmpty) return null;
  }
  return null;
}

void main() {
  missions = parseLevels({
    for (final file in Directory('assets/levels').listSync().whereType<File>())
      if (file.path.endsWith('.json'))
        file.path.replaceAll('\\', '/'): file.readAsStringSync(),
  });
  test('solve missions', () {
    const only = String.fromEnvironment('ONLY');
    for (final (i, m) in missions.indexed) {
      if (only.isNotEmpty && !only.split(',').contains('${i + 1}')) continue;
      final watch = Stopwatch()..start();
      final result = solve(m);
      if (result == null) {
        print('${i + 1} ${m.name}: UNSOLVABLE (${watch.elapsed.inSeconds}s)');
        continue;
      }
      final (time, taps) = result;
      // Drop taps that are not needed.
      for (int k = taps.length - 1; k >= 0; k--) {
        final fewer = [...taps]..removeAt(k);
        if (play(m, fewer) > 0) taps.removeAt(k);
      }
      final nothing = play(m, []);
      final slack = [
        for (final (k, _) in taps.indexed)
          [
            for (final s in [-1.0, -.75, -.5, -.25, .25, .5, .75, 1.0])
              if (play(m, taps, s, k) > 0) s,
          ],
      ];
      final shiftAll = [
        for (final s in [-.5, -.25, .25, .5])
          if (play(m, taps, s) > 0) s,
      ];
      print(
        '${i + 1} ${m.name}: best ${time.toStringAsFixed(2)} '
        'par ${m.par} clock ${m.seconds} '
        'drive ${(m.path.length / m.path.speed).toStringAsFixed(1)} '
        'idle ${nothing.toStringAsFixed(1)} taps $taps slack $slack '
        'all $shiftAll (${watch.elapsed.inMilliseconds}ms)',
      );
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
