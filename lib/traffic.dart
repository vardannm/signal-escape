import 'dart:math' as math;
import 'dart:ui';

import 'engine.dart';

// A car's position and heading on the menu streets. A negative paint index
// selects the player's own car. The simulation never starts a mission.
typedef PassingCar = ({Offset at, double angle, bool police, int paint});

class MenuTraffic {
  final int district;
  late final Mission streets;
  late final PathMetric _avenue;
  late final double _center;
  late final List<double> _crossings;
  late final double _speed;
  late final int _direction;

  MenuTraffic(this.district) {
    // Each side of the avenue either continues across the edge of the map
    // or curves onto one of the north/south streets.
    const ends = [
      (0, 0),
      (-1, 0),
      (0, 1),
      (1, -1),
      (0, -1),
      (1, 0),
      (0, 0),
      (-1, 1),
      (0, 1),
      (0, 0),
    ];
    final (left, right) = ends[district % ends.length];
    _direction = district.isEven ? 1 : -1;
    _speed = 65 + district % 4 * 3;
    final start = left == 0
        ? const Offset(-62, 234)
        : Offset(66, left < 0 ? -62 : 530);
    final end = right == 0
        ? const Offset(422, 234)
        : Offset(294, right < 0 ? -62 : 530);
    final line = RouteLine([
      start,
      if (left != 0) d,
      if (right != 0) f,
      end,
    ], _speed);
    _crossings = [if (left == 0) 66, 180, if (right == 0) 294];
    streets = Mission(
      '',
      '',
      0,
      '',
      line,
      {for (final x in _crossings) Offset(x, 234): true},
      [
        for (final x in _crossings)
          patrol(Offset(x, -62), Offset(x, 530), 58, 0),
      ],
      par: 0,
      // In The Grid the river passes under the avenue at x=123.
      obstacle: district == 9
          ? const Obstacle(Hazard.firewall, 185, control: 0)
          : null,
    );
    // Split the path at the central junction. Its exact arc length gives
    // us a common time reference for every car, including through turns.
    final path = Path()..moveTo(start.dx, start.dy);
    if (left != 0) {
      path
        ..lineTo(66, 234 + left * 24)
        ..quadraticBezierTo(66, 234, 90, 234);
    }
    path.lineTo(180, 234);
    _center = path.computeMetrics().first.length;
    if (right != 0) {
      path
        ..lineTo(270, 234)
        ..quadraticBezierTo(294, 234, 294, 234 + right * 24);
    }
    path.lineTo(end.dx, end.dy);
    _avenue = path.computeMetrics().first;
  }

  // Stagger cross traffic between pairs of passing cars. All distances are
  // relative to the junction, so vehicles enter and leave beyond the screen
  // and never jump when the animation repeats or drops frames.
  Iterable<PassingCar> cars(double seconds) sync* {
    const period = 4.6;
    final now = seconds + .72;
    final cycle = (now / period).floor();
    for (int wave = cycle - 2; wave <= cycle + 2; wave++) {
      final dt = now - wave * period;
      for (int car = 0; car < 2; car++) {
        final distance = _center + _direction * (dt - car * 1.38) * _speed;
        if (distance < 0 || distance > _avenue.length) continue;
        final t = _avenue.getTangentForOffset(distance)!;
        yield (
          at: t.position,
          angle: t.vector.direction + (_direction < 0 ? math.pi : 0),
          police: car == 1,
          paint: wave.isEven ? -1 : (wave + district) % 5 + 1,
        );
      }
      for (final x in _crossings) {
        final lane = ((x - 66) / 114).round();
        final sign = (lane + district).isEven ? 1 : -1;
        final junction = _direction * (x - 180) / _speed;
        final speed = 53.0 + (lane + district) % 4 * 4;
        for (int n = 0; n < 2; n++) {
          // The second vehicle is present only on some approaches.
          if (n == 1 && (wave + lane + district) % 3 != 0) continue;
          final y = 234 + sign * speed * (dt - junction - 2.55 - n * 1.05);
          if (y < -62 || y > 530) continue;
          yield (
            at: Offset(x, y),
            angle: sign * math.pi / 2,
            police: n == 0 && (wave + lane + district) % 4 == 1,
            paint: 1 + (wave + lane * 2 + district + n) % 5,
          );
        }
      }
    }
  }
}
