part of 'city.dart';

// Water passes directly below the firewall. Work in coordinates along the
// current so the same banks and boats follow a north or east flowing river.
class _River {
  final Offset gate;
  final bool across;
  final int style;
  _River(Mission mission, int level)
    : gate = mission.path.sample(mission.obstacle!.at).at,
      across = mission.path.sample(mission.obstacle!.at).heading.dx == 0,
      style =
          (level + mission.stageIndex * 2 + (mission.pickup == null ? 0 : 3)) %
          5;

  double get length => across ? 360 : 468;
  double get center => across ? gate.dy : gate.dx;
  double get crossing => across ? gate.dx : gate.dy;
  double get radius => across ? 39 : 33;
  double bend(double s) {
    final v = (s - crossing) / (42 + style * 6);
    return center +
        (style.isEven ? 1 : -1) * (across ? 19 : 14) * math.sin(v) +
        3 * math.sin(2 * v);
  }

  Offset point(double s, [double side = 0]) =>
      across ? Offset(s, bend(s) + side) : Offset(bend(s) + side, s);
  double angle(double s) => (point(s + 1) - point(s - 1)).direction;
  Path get contour => Path()
    ..addPolygon([
      for (double s = -32; s < length + 40; s += 5) point(s),
    ], false);
}

extension _Riverfront on _City {
  void riverfront() {
    final river = _River(mission, index);
    final water = river.contour;
    void stripe(double width, int tint) {
      surface.drawPath(water, stroke(Color(tint), width));
    }

    // Lawn, paths and the service roads behind the power station.
    rect(0, 0, 360, 468, 0xff1c4737);
    for (int i = 0; i < 800; i++) {
      dot(
        rand(360),
        rand(468),
        2 + rand(8),
        i.isEven ? 0x27296e4f : 0x300d322d,
      );
    }
    for (double x = 25; x <= 370; x += 152) {
      final path = Path()
        ..moveTo(x, -12)
        ..relativeCubicTo(-87, 130, 100, 235, -9, 504);
      surface.drawPath(path, stroke(const Color(0xff4e6246), 6));
    }
    for (final y in [40.0, 200.0, 390.0]) {
      final path = Path()
        ..moveTo(-10, y)
        ..relativeCubicTo(156, -110, 255, 133, 394, 5);
      surface.drawPath(path, stroke(const Color(0xff53654a), 5));
    }
    // Groves fill the actual gaps between the roads. Leave room along the
    // two banks for the towpath and for the water-facing facades.
    for (int k = 0; k < 82; k++) {
      final x = rand(360), y = rand(468);
      if ((river.bend(river.across ? x : y) - (river.across ? y : x)).abs() <
          river.radius + 12)
        continue;
      for (int i = 0; i < 6; i++) canopy(x + rand(36) - 18, y + rand(32) - 16);
    }

    for (final x in [9.0, 123.0, 237.0, 351.0]) {
      for (final y in [33.0, 167.0, 301.0, 435.0]) {
        if ((river.center - (river.across ? y : x)).abs() < 55) continue;
        if ((x < 50 || x > 310 || y < 70 || y > 400) && rand(1) < .36) {
          at(x, y, () => lodge(false));
        }
      }
    }
    final inn = river.inn;
    at(inn.dx, inn.dy, () => lodge(true));
    at(river.plant.dx, river.plant.dy, () {
      if (river.style == 0 || river.style == 3) {
        station();
      } else if (river.style == 1 || river.style == 4) {
        court();
      } else {
        park(3);
      }
    });
    final w = river.radius * 2;
    stripe(w + 27, 0xff274638);
    stripe(w + 23, 0xff756d50);
    stripe(w + 19, 0xff958056);
    stripe(w + 10, 0xff514d40);
    stripe(w + 7, 0xff768474);
    stripe(w + 3, 0xff122f32);
    stripe(w, 0xff296e68);
    stripe(w - 6, 0xff146163);
    stripe(w - 18, 0xff11555d);
    stripe(w - 38, 0xff104c58);
    for (int i = 0; i < 205; i++) {
      final s = rand(river.length), side = (rand(2) - 1) * (river.radius - 4);
      surface.drawLine(
        river.point(s, side),
        river.point(s + rand(10) + 1, side),
        stroke(Color(i.isEven ? 0x4053b697 : 0x3b062633), rand(1) + .4),
      );
    }
    for (final sign in [-1.0, 1.0]) {
      for (double s = 0; s < river.length; s += 9 + rand(8)) {
        final p = river.point(s, sign * (river.radius + 16 + rand(5)));
        if (rand(1) < .8) canopy(p.dx, p.dy);
        if (rand(1) < .42) {
          for (int i = 0; i < 3; i++) {
            final pad = river.point(
              s + rand(6),
              sign * (river.radius - rand(5) - 1),
            );
            dot(pad.dx, pad.dy, rand(2) + 1, 0xff3e8160);
          }
        }
      }
      for (double s = 17; s < river.length; s += 44) {
        final p = river.point(s, sign * (river.radius + 6));
        dot(p.dx, p.dy, 2.8, 0xff473a2a);
        lamp(p.dx, p.dy, 0xffffcc69, 16);
      }
    }
    // Small timber landings between the real bridge spans.
    for (int i = 0; i < 2; i++) {
      final s = river.across ? [123.0, 237.0][i] : [167.0, 301.0][i];
      final sign = (i + river.style).isEven ? 1.0 : -1.0;
      final p = river.point(s, sign * (river.radius + 3));
      at(p.dx, p.dy, () {
        rect(-8, -16, 18, 24, 0x7c062331, 1);
        rect(-9, -18, 18, 22, 0xff66422a);
        for (double v = -17; v < 4; v += 4) rect(-9, v, 18, 3, 0xffbb8352);
        for (final x in [-8.0, 8.0]) {
          dot(x, -16, 2.2, 0xff593c2e);
          dot(x, -16, 1.1, 0xffedc384);
        }
        lamp(7, 3, 0xffffbe65, 13);
      }, angle: river.angle(s) + (river.across == (sign > 0) ? 0 : math.pi));
    }
  }

  void canopy(double x, double y) {
    final scale = .76 + rand(1.04);
    tree(x, y, scale);
    if (rand(1) > .87) {
      dot(x - 2, y - 2, 4.8 * scale, 0xff995758);
      dot(x + 1, y - 4, 3.7 * scale, 0xffcb7871);
      dot(x - 3, y - 5, 2.6 * scale, 0xffeea08a);
    }
  }

  // A stepped tile roof, brass ridge, lanterns and courtyard.
  void lodge(bool large) {
    rect(-30, -37, 62, 82, 0xff182f2d, 5);
    rect(-31, -39, 61, 80, 0xff887358, 4);
    for (double y = -32; y < 38; y += 7) line(-29, y, 27, y, 0xff786348, .8);
    void roof(double y, double width, double height) {
      final w = width / 2, h = height / 2;
      rect(-w + 3, y - h + 5, width, height, 0x93091620, 3);
      for (double x = -w + 4; x < w - 3; x += 7)
        rect(x, y + h, 4, 3, 0xffffb759, 1);
      rect(-w - 1, y - h - 1, width + 2, height + 2, 0xff4c302b, 2);
      rect(-w, y - h, width, height, 0xffb26041, 2);
      poly([-w, y + h, -w + 9, y, w - 9, y, w, y + h], 0xff854738);
      poly([-w, y + h, -w, y - h, -w + 9, y], 0xffcd7d4b);
      poly([w, y + h, w, y - h, w - 9, y], 0xff683e31);
      for (double x = -w + 9; x < w - 8; x += 3.5)
        line(x, y - h, x, y + h, 0x5f522e27);
      line(-w + 8, y, w - 8, y, 0xffedaa60, 2);
      for (final side in [-1.0, 1.0]) lamp(w * side, y + h, 0xffffbb5b, 15);
    }

    roof(-17, large ? 56 : 48, 32);
    roof(17, large ? 39 : 49, 23);
    for (final x in [-28.0, 26.0]) {
      canopy(x, 16);
      canopy(x, 33);
    }
    lamp(0, 37, 0xffffc771, 22);
  }

  void station() {
    rect(-28, -42, 56, 84, 0xff132e2a, 5);
    rect(-26, -40, 52, 78, 0xff607365, 4);
    for (final y in [-18.0, 18.0]) {
      dot(1, y + 2, 16, 0xff182a2b);
      ring(0, y, 15, 0xffbd9159, 2);
      dot(0, y, 13, 0xff223d42);
    }
    for (final x in [-23.0, 23.0]) {
      line(x, -32, x, 32, 0xffa87041, 3);
      for (final y in [-32.0, 32.0]) lamp(x, y, 0xffffc569, 11);
    }
  }

  void court() {
    rect(-27, -43, 54, 86, 0xff192e27, 4);
    rect(-25, -41, 50, 82, 0xff59765d, 2);
    rect(-20, -35, 40, 70, 0xff2a6263, 1);
    surface.drawRect(
      const Rect.fromLTWH(-20, -35, 40, 70),
      stroke(const Color(0xccbfd6b8), 1),
    );
    surface.drawRect(
      const Rect.fromLTWH(-15, -21, 30, 42),
      stroke(const Color(0xccbfd6b8), 1),
    );
    line(0, -21, 0, 21, 0xccbfd6b8);
    line(-24, 1, 24, 1, 0xff153634, 3);
    line(-24, 0, 24, 0, 0xffd7d1aa, 1.3);
    for (final y in [-35.0, 35.0]) {
      for (final x in [-20.0, 20.0]) lamp(x, y, 0xffffc469, 15);
    }
  }
}

// The river, bridge piers, and launch all use the same projected street spans.
extension on _River {
  double along(Offset p) => across ? p.dx : p.dy;
  double lateral(Offset p) => across ? p.dy : p.dx;
  Set<double> spans(Mission mission) {
    final crossings = <double>{};
    for (final road in [
      mission.path,
      for (final p in mission.patrols) p.road,
    ]) {
      for (int i = 1; i < road.nodes.length; i++) {
        final a = road.nodes[i - 1], b = road.nodes[i];
        if (along(a) != along(b)) continue;
        if ((lateral(a) - center) * (lateral(b) - center) < 0)
          crossings.add(along(a));
      }
    }
    return crossings;
  }

  Offset get inn => across
      ? Offset(360 - plant.dx, plant.dy)
      : Offset(plant.dx, 468 - plant.dy);
  Offset get plant {
    final bank = (across ? center < 234 : center < 180)
        ? (across ? 301.0 : 237.0)
        : (across ? 167.0 : 123.0);
    return across
        ? Offset(style.isOdd ? 123 : 237, bank)
        : Offset(bank, style.isOdd ? 167 : 301);
  }
}

extension _RiverRoads on _City {
  void expressway(Path streets) {
    final river = _River(mission, index);
    void deck(double width, int color, [Offset delta = Offset.zero]) {
      surface.drawPath(streets.shift(delta), stroke(Color(color), width));
    }

    deck(42, 0x69061119, const Offset(2, 5));
    deck(38, 0xff0b1a22);
    deck(35, 0xff90a089);
    deck(32, 0xff314545);
    deck(28, 0xff223439);
    for (final s in river.spans(mission)) {
      final p = river.point(s);
      at(p.dx, p.dy, () {
        final half = river.radius + 6;
        for (final side in [-1.0, 1.0]) {
          final y = side * 16;
          rect(-half, y - 2.5, half * 2, 5, 0xff182c31);
          line(-half, y, half, y, 0xffa67c51, 3.5);
          for (double x = -half; x < half; x += 7)
            line(x, y - 1.5, x + 2, y + 1.5, 0xff624730, 1.5);
          for (final x in [-half, half]) {
            rect(x - 3.5, y - 3.5, 7, 7, 0xff222d30, 1);
            rect(x - 2, y - 2, 4, 4, 0xffd89a50, 1);
            lamp(x, y, 0xffffdc92, 13);
          }
        }
      }, angle: river.across ? math.pi / 2 : 0);
    }
  }
}

class RiverTraffic extends CustomPainter {
  final int index;
  final Mission mission;
  final double time;
  const RiverTraffic(this.index, this.mission, this.time);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / board.width, size.height / board.height);
    final r = _River(mission, index);
    final pen = _Drawing(canvas);
    if (r.style == 0 || r.style == 3) pen.turbines(r.plant, time);
    // Hide moving water under the actual road deck, never the whole row.
    for (final s in r.spans(mission)) {
      canvas.clipRect(
        Rect.fromCenter(
          center: r.point(s),
          width: r.across ? 38 : 112,
          height: r.across ? 112 : 38,
        ),
        clipOp: ClipOp.difference,
      );
    }
    for (int i = 0; i < 64; i++) {
      final s = (i * 89.0 + time * (9 + i % 5)) % r.length;
      final side = math.sin(i * 3.7) * (r.radius - 6);
      final intensity = (48 + 38 * math.sin(i + time * 2)).round();
      canvas.drawLine(
        r.point(s, side),
        r.point(s + 3 + i % 8, side),
        stroke(const Color(0xff86c9b3).withAlpha(intensity), 1.1),
      );
    }
    final cycle = r.length + 90;
    final phase = r.across ? 123.0 : 167.0;
    final s = (phase + 45 + time * 18) % cycle - 45;
    pen.at(
      r.point(s, 7).dx,
      r.point(s, 7).dy,
      () => pen.launch(time),
      angle: r.angle(s),
    );
    final t = (phase + (r.across ? 159 : 179) + cycle - time * 12) % cycle - 45;
    pen.at(
      r.point(t, -8).dx,
      r.point(t, -8).dy,
      () => pen.kayak(time),
      angle: r.angle(t) + math.pi,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(RiverTraffic old) =>
      time != old.time || mission != old.mission || index != old.index;
}

extension on _Drawing {
  void turbines(Offset center, double time) {
    for (final sign in [-1.0, 1.0]) {
      at(center.dx, center.dy + 18 * sign, () {
        for (int i = 0; i < 6; i++) {
          poly([1, -2, 7, -5, 12, -4, 11, 1, 6, 1], 0xff648f85);
          surface.rotate(math.pi / 3);
        }
        dot(0, 0, 4.3, 0xff142930);
        dot(0, 0, 2.8, 0xffcbac70);
      }, angle: sign * time * .9);
    }
  }

  void wake(double time, double width) {
    for (final side in [-1.0, 1.0]) {
      for (int j = 0; j < 9; j++) {
        final d = (j * 3.0 + time * 13) % 27;
        final p = Offset(
          -d,
          side * (width + d * .17 + math.sin(time * 4 + j) * .5),
        );
        surface.drawLine(
          p,
          p + Offset(-1.7, .3 * side),
          stroke(Color.fromARGB((152 - 5 * d).round(), 159, 224, 205), 1.3),
        );
      }
    }
  }

  void launch(double time) {
    wake(time, 6);
    rect(-15, -6, 32, 16, 0x8806242f, 7);
    poly([-16, -7, 6, -7, 14, -4, 19, 0, 14, 4, 6, 7, -16, 7], 0xffeddfb8);
    poly([-14, -5, 6, -5, 15, 0, 6, 5, -14, 5], 0xff92523b);
    rect(-8, -6, 16, 12, 0xff173845, 3);
    rect(-6, -5, 10, 10, 0xffd3c5a1, 2);
    rect(-4, -4, 7, 8, 0xffb25c36, 1);
    line(6, -3, 6, 3, 0xff548a8a, 1.6);
    lamp(13, 0, 0xffffe6a1, 10);
    dot(-12, 0, 1.3, 0xff5e3528);
  }

  void kayak(double time) {
    wake(time, 3);
    poly([-12, 0, -5, -3, 6, -3, 14, 0, 6, 3, -5, 3], 0xffd38b49);
    dot(0, 0, 2.5, 0xff15363b);
    at(1, 0, () {
      line(0, -6, 0, 6, 0xff452f24, 1.3);
      for (final side in [-1.0, 1.0])
        line(0, side * 5, 0, side * 7, 0xfff5cd88, 2);
    }, angle: .58 * math.sin(time * 3));
  }
}

// Direction arrows are anchored to the street, so two patrols sharing it
// leave just one set of marks. Keep the center clear for the escape route.
void _patrolLanes(Canvas canvas, Run run) {
  final marked = <(Offset, Offset)>{};
  for (final patrol in run.cops) {
    final nodes = patrol.road.nodes;
    for (int i = 1; i < nodes.length; i++) {
      final a = nodes[i - 1], b = nodes[i];
      final horizontal = a.dy == b.dy;
      final heading = (b - a) / (b - a).distance;
      final side = Offset(-heading.dy, heading.dx);
      final start = horizontal ? math.min(a.dx, b.dx) : math.min(a.dy, b.dy);
      final end = horizontal ? math.max(a.dx, b.dx) : math.max(a.dy, b.dy);
      for (int n = (start / 12).ceil(); n * 12 < end; n++) {
        final pos = horizontal ? Offset(n * 12, a.dy) : Offset(a.dx, n * 12);
        if (!marked.add((pos, heading))) continue;
        final point = pos + side * 8;
        if (run.signals.any((s) => (point - s.at).distance < 26)) continue;
        if (n % 5 == 0) {
          canvas.drawPath(
            Path()
              ..moveTo((point - side * 3).dx, (point - side * 3).dy)
              ..lineTo((point + heading * 3).dx, (point + heading * 3).dy)
              ..lineTo((point + side * 3).dx, (point + side * 3).dy),
            stroke(danger, 2),
          );
        } else {
          canvas.drawLine(
            point - heading * 2.5,
            point + heading * 2.5,
            stroke(danger.withAlpha(198), 1.7),
          );
        }
      }
    }
  }
}
