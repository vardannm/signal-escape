// Searches random city layouts for fair missions and prints them as code.
// scripts/flutter.ps1 test .tools/gen_test.dart --dart-define=SEED=1
//   --dart-define=TAPS=3 --dart-define=COPS=2 --dart-define=COUNT=6
import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';
import 'bfs_test.dart' as bfs;

const xs = [66.0, 180.0, 294.0], ys = [100.0, 234.0, 368.0];
String o(Offset p) => switch (p) {
  a => 'a',
  b => 'b',
  c => 'c',
  d => 'd',
  e => 'e',
  f => 'f',
  g => 'g',
  h => 'h',
  j => 'j',
  _ => 'const Offset(${p.dx.toStringAsFixed(0)}, ${p.dy.toStringAsFixed(0)})',
};

// The point where a road along a line enters or leaves the map.
Offset edge(Offset at, Offset dir, bool player) {
  final out = player ? 36.0 : -18.0;
  if (dir.dx > 0) return Offset(player ? 332 : 378, at.dy);
  if (dir.dx < 0) return Offset(player ? 28 : -18, at.dy);
  if (dir.dy > 0) return Offset(at.dx, player ? 432 : 486);
  return Offset(at.dx, out);
}

List<Offset>? walk(math.Random rng, int turns, bool player) {
  // Start at an edge facing inwards.
  final side = rng.nextInt(4);
  final lane = rng.nextInt(3);
  Offset dir;
  Offset at;
  switch (side) {
    case 0:
      dir = const Offset(0, -1);
      at = Offset(xs[lane], ys[2]);
    case 1:
      dir = const Offset(0, 1);
      at = Offset(xs[lane], ys[0]);
    case 2:
      dir = const Offset(1, 0);
      at = Offset(xs[0], ys[lane]);
    default:
      dir = const Offset(-1, 0);
      at = Offset(xs[2], ys[lane]);
  }
  final nodes = [edge(at, -dir, player)];
  final seen = <Offset>{at};
  int made = 0;
  while (true) {
    // Either turn here or carry on to the next crossing.
    final next = at + Offset(dir.dx * 114, dir.dy * 134);
    final inside = next.dx > 0 && next.dx < 360 && next.dy > 0 && next.dy < 468;
    if (made < turns && (rng.nextDouble() < .55 || !inside)) {
      final options = [Offset(dir.dy, dir.dx), Offset(-dir.dy, -dir.dx)];
      final turn = options[rng.nextInt(2)];
      final step = at + Offset(turn.dx * 114, turn.dy * 134);
      final ok = step.dx > 0 && step.dx < 360 && step.dy > 0 && step.dy < 468;
      if (ok && !seen.contains(step)) {
        nodes.add(at);
        dir = turn;
        made++;
        at = step;
        seen.add(at);
        continue;
      }
    }
    if (!inside) break;
    if (seen.contains(next)) return null;
    at = next;
    seen.add(at);
  }
  if (made < turns) return null;
  nodes.add(edge(at, dir, player));
  return nodes;
}

Iterable<Offset> crossings(List<Offset> nodes) sync* {
  for (int i = 1; i < nodes.length; i++) {
    for (final x in xs) {
      for (final y in ys) {
        final p = Offset(x, y);
        final u = nodes[i - 1], v = nodes[i];
        final on = (u.dx == v.dx && u.dx == x && (y - u.dy) * (y - v.dy) <= 0) ||
            (u.dy == v.dy && u.dy == y && (x - u.dx) * (x - v.dx) <= 0);
        if (on) yield p;
      }
    }
  }
}

void main() {
  test('generate', () {
    const seed = int.fromEnvironment('SEED', defaultValue: 1);
    const minTaps = int.fromEnvironment('TAPS', defaultValue: 3);
    const maxTaps = int.fromEnvironment('MAXTAPS', defaultValue: 99);
    const copMin = int.fromEnvironment('COPS', defaultValue: 2);
    const copMax = int.fromEnvironment('MAXCOPS', defaultValue: copMin);
    const minSignals = int.fromEnvironment('MINSIG', defaultValue: 2);
    const turnsMax = int.fromEnvironment('TURNS', defaultValue: 3);
    final seenRoutes = <String>{};
    const count = int.fromEnvironment('COUNT', defaultValue: 5);
    const tries = int.fromEnvironment('TRIES', defaultValue: 400);
    final rng = math.Random(seed);
    int found = 0;
    for (int attempt = 0; attempt < tries && found < count; attempt++) {
      final copCount = copMin + rng.nextInt(copMax - copMin + 1);
      final path = walk(rng, 1 + rng.nextInt(turnsMax), true);
      if (path == null) continue;
      final pathCross = crossings(path).toSet().toList();
      if (pathCross.length < 3) continue;
      final speed = 40.0 + rng.nextInt(15);
      final patrols = <({RouteLine road, double start})>[];
      for (int k = 0; k < copCount; k++) {
        final roll = rng.nextDouble();
        final route = walk(rng, roll < .55 ? 0 : roll < .88 ? 1 : 2, false);
        if (route == null) continue;
        final road = RouteLine(route, 30.0 + rng.nextInt(28));
        // Patrols must cross the getaway route.
        final cross = crossings(route).toSet();
        if (!cross.any(pathCross.contains)) continue;
        patrols.add((road: road, start: rng.nextDouble() * road.length));
      }
      if (patrols.length < copCount) continue;
      // Lights on the crossings the car uses, up to five.
      final lights = <Offset, bool>{};
      final shared = pathCross.toList()..shuffle(rng);
      for (final p in shared.take(math.min(5, 2 + rng.nextInt(3)))) {
        lights[p] = rng.nextBool();
      }
      // Sometimes a light only a patrol uses, to hold it far away.
      if (rng.nextDouble() < .35) {
        final away = [
          for (final p in patrols) ...crossings(p.road.nodes),
        ].where((p) => !lights.containsKey(p)).toList();
        if (away.isNotEmpty && lights.length < 6) {
          lights[away[rng.nextInt(away.length)]] = rng.nextBool();
        }
      }
      final route = RouteLine(path, speed);
      final probe = Mission('?', 'Hard', 40, '', route, lights, patrols, par: 0);
      // Do not start inside a radar.
      final start = Run(probe);
      if (start.cops.any((cop) => (cop.at - start.player.at).distance < 90)) {
        continue;
      }
      if (bfs.play(probe, []) > 0) continue;
      final solved = bfs.solve(probe, beam: 900);
      if (solved == null) continue;
      final (best, taps) = solved;
      for (int k = taps.length - 1; k >= 0; k--) {
        final fewer = [...taps]..removeAt(k);
        if (bfs.play(probe, fewer) > 0) taps.removeAt(k);
      }
      // Drop pairs of taps on one signal that cancel out.
      for (int k = taps.length - 1; k > 0; k--) {
        if (k >= taps.length) continue;
        for (int l = k - 1; l >= 0; l--) {
          if (taps[l].$2 != taps[k].$2) continue;
          final fewer = [...taps]
            ..removeAt(k)
            ..removeAt(l);
          if (bfs.play(probe, fewer) > 0) {
            taps
              ..removeAt(k)
              ..removeAt(l);
            break;
          }
        }
      }
      // Quick double taps are hard for people: every tap needs a gap.
      final rushed = [
        for (int k = 1; k < taps.length; k++)
          if (taps[k].$1 > 0 && taps[k].$1 - taps[k - 1].$1 < .5) k,
      ];
      if (rushed.isNotEmpty) continue;
      if (taps.length < minTaps || taps.length > maxTaps) continue;
      if (taps.map((t) => t.$2).toSet().length < minSignals) continue;
      final signature = path.map(o).join();
      if (!seenRoutes.add(signature)) continue;
      final robust = taps.indexed.every(
        (t) =>
            bfs.play(probe, taps, -.25, t.$1) > 0 &&
            bfs.play(probe, taps, .25, t.$1) > 0,
      );
      final slide = [-.25, .25].every((s) => bfs.play(probe, taps, s) > 0);
      if (!robust || !slide) continue;
      final clock = (best + 5.5).ceil();
      final par = ((best + 1.25) * 2).ceil() / 2;
      // Check the shorter clock still allows the solution.
      final real = Mission('?', 'Hard', clock, '', route, lights, patrols,
          par: par);
      if (bfs.play(real, taps) < 0) continue;
      found++;
      String pt(Offset p) => '[${p.dx.round()},${p.dy.round()}]';
      print('@@{"best":${best.toStringAsFixed(2)},"clock":$clock,"par":$par,'
          '"speed":$speed,"path":[${path.map(pt).join(",")}],'
          '"lights":[${lights.entries.map((e) => "[${e.key.dx.round()},${e.key.dy.round()},${e.value}]").join(",")}],'
          '"patrols":[${patrols.map((p) => "{\"nodes\":[${p.road.nodes.map(pt).join(",")}],\"speed\":${p.road.speed},\"start\":${p.start.round()}}").join(",")}],'
          '"taps":[${taps.map((t) => "[${t.$1},${t.$2}]").join(",")}]}');
      print('// seed $seed #$attempt best ${best.toStringAsFixed(2)} '
          'drive ${(route.length / speed).toStringAsFixed(1)} '
          'taps ${taps.length} $taps');
      print('  Mission(\n    \'NAME\',\n    \'DIFF\',\n    $clock,\n    \'TIP\',');
      print('    RouteLine([${path.map(o).join(', ')}], $speed),');
      print('    {${lights.entries.map((e) => '${o(e.key)}: ${e.value}').join(', ')}},');
      print('    [');
      for (final p in patrols) {
        final n = p.road.nodes;
        if (n.length == 2) {
          print('      patrol(${o(n[0])}, ${o(n[1])}, ${p.road.speed}, ${p.start.toStringAsFixed(0)}),');
        } else {
          print('      turning([${n.map(o).join(', ')}], ${p.road.speed}, ${p.start.toStringAsFixed(0)}),');
        }
      }
      print('    ],\n    par: $par,\n  ),');
    }
    print('done: $found found');
  }, timeout: const Timeout(Duration(minutes: 90)));
}
