part of 'city.dart';

const _power = Color(0xffff77de);
const _grid = Color(0xff76f1ff);

// The two identical chips give the switch and its distant barrier a shared
// symbol. This arrow stays in screen coordinates even on a vertical street.
void _chip(Canvas canvas, Offset pos, bool vertical) {
  canvas.save();
  canvas.translate(pos.dx, pos.dy);
  if (vertical) canvas.rotate(math.pi / 2);
  box(canvas, const Rect.fromLTWH(-12, -12, 24, 24), 6, ink);
  box(canvas, const Rect.fromLTWH(-10, -10, 20, 20), 4, _grid);
  final arrow = stroke(ink, 2.1);
  canvas.drawLine(const Offset(-6, 0), const Offset(6, 0), arrow);
  for (int i = 0; i < 2; i++) {
    canvas.drawPath(
      Path()
        ..moveTo(3, -3.5)
        ..lineTo(6.5, 0)
        ..lineTo(3, 3.5),
      arrow,
    );
    canvas.rotate(math.pi);
  }
  canvas.restore();
}

void _districtSignal(Canvas canvas, Encounter event, Signal signal) {
  final center = signal.at - const Offset(18, 18);
  if (event.kind == Hazard.firewall &&
      event.run.signals[event.spec.control!] == signal) {
    if (!event.committed) {
      canvas.drawCircle(signal.at, 26, stroke(_grid, 2));
      _chip(canvas, center, event.spec.vertical);
    }
  } else if (event.kind == Hazard.surge) {
    final cooling = signal.cooldown > 0;
    if (cooling) {
      canvas.drawCircle(signal.at, 27, stroke(ink, 4));
      canvas.drawArc(
        Rect.fromCircle(center: signal.at, radius: 27),
        -math.pi / 2,
        math.pi * 2 * signal.cooldown / Encounter.recharge,
        false,
        stroke(_power, 3.5),
      );
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.drawCircle(Offset.zero, 10.5, fill(ink));
    canvas.drawCircle(Offset.zero, 8.8, fill(cooling ? ink : _power));
    canvas.drawPath(
      Path()
        ..moveTo(1, -6)
        ..lineTo(-4, 1)
        ..lineTo(-.5, 1)
        ..lineTo(-2, 6)
        ..lineTo(4, -1)
        ..lineTo(1, -1)
        ..lineTo(3, -6)
        ..close(),
      fill(cooling ? _power : ink),
    );
    canvas.restore();
  }
}

// Draw in road coordinates with the player approaching from the left.
// Movement that affects gameplay always follows the simulation clock.
class _Crossing extends _Drawing {
  final Encounter event;
  final double time;
  _Crossing(super.surface, this.event, this.time);

  bool get blocked => event.closed && !event.committed;
  Color get state => blocked ? danger : mint;
  double get released => event.cleared
      ? ((event.run.elapsed - event.clearedAt!) * 3).clamp(0, 1)
      : 0;

  void paint() {
    if (event.kind == Hazard.surge) return;
    final spot = event.run.player.road.sample(event.spec.at);
    at(spot.at.dx, spot.at.dy, () {
      switch (event.kind) {
        case Hazard.works:
          roadworks();
        case Hazard.bridge:
          drawbridge();
        case Hazard.surge:
          break;
        case Hazard.gate:
          gate();
        case Hazard.freight:
          train();
        case Hazard.ducks:
          crossing();
        case Hazard.scanner:
          scanner();
        case Hazard.taxi:
          cab();
        case Hazard.spikes:
          strip();
        case Hazard.firewall:
          barrier();
      }
    }, angle: spot.heading.direction);
    if (event.kind == Hazard.firewall && !event.committed) {
      final side = Offset(-spot.heading.dy, spot.heading.dx);
      _chip(surface, spot.at + side * 29, event.spec.vertical);
    }
  }

  void beacon(double x, double y, Color color) {
    dot(x, y, 5, 0xff0c1423);
    halo(
      surface,
      Offset(x, y),
      blocked ? 16 + math.sin(time * 6) * 2 : 11,
      color.withAlpha(190),
    );
    surface.drawCircle(Offset(x, y), 3.2, fill(color));
    dot(x - .7, y - .6, 1.3, 0xfffff4de);
  }

  void roadworks() {
    for (final side in [-1.0, 1.0]) {
      rect(-23, side * 16 - 3, 46, 6, 0xff1f1d2e, 1);
      for (double x = -21; x < 20; x += 7) {
        line(x, side * 18, x + 3, side * 14, 0xffffb233, 2.5);
      }
      for (final x in [-17.0, 0.0, 17.0]) {
        at(x, side * (x == 0 ? 9.5 : 12.5), () {
          rect(-5, -5, 10, 10, 0xff2b1720, 2);
          rect(-4, -4, 8, 8, 0xffff681b, 1);
          dot(0, 0, 3, 0xfffff1cc);
          dot(0, 0, 1.65, 0xffff6c24);
        }, angle: .28);
      }
    }
  }

  void drawbridge() {
    rect(-19, -21, 38, 42, 0xff073344);
    for (double y = -18; y < 20; y += 7) line(-9, y, 6, y, 0xff10627a, 1.5);
    final lift = blocked
        ? math.min(
            1.0,
            math.min(event.cycle, event.spec.activeFor - event.cycle) * 5,
          )
        : 0.0;
    for (final side in [-1.0, 1.0]) {
      at(0, 0, () {
        final x = lift * 11;
        rect(x, -17, 20 - x, 34, 0xff455966);
        for (double i = x + 1; i < 20; i += 4)
          line(i, -16, i, 16, 0xff233346, 1.5);
        line(x, 0, 20, 0, 0xffffd037, 3.4);
        rect(x, -16, 2, 32, 0xffd3d4b9);
        for (double y = -16; y < 16; y += 8) rect(x, y, 2, 4, 0xff132339);
        for (final y in [-18.0, 18.0]) {
          rect(x, y - 2, 21 - x, 4, 0xff91c3cc, 1);
          line(x, y, 20, y, 0xff396175, 1.5);
          rect(17, y - 4, 6, 8, 0xff132535, 1);
          if (y > 0) beacon(20, y, state);
        }
      }, angle: side > 0 ? 0 : math.pi);
    }
  }

  void gate() {
    for (final y in [-19.0, 19.0]) {
      rect(-8, y - 6, 16, 12, 0xff3a2428, 3);
      rect(-7, y - 5, 14, 10, 0xffc58450, 2);
      rect(-5, y - 4, 10, 8, 0xff825139, 2);
      beacon(0, y, state);
    }
    for (double y = -10; y <= 10; y += 10) {
      dot(0, y, 4.6, 0xff302127);
      dot(0, y, 3.8, 0xff6a5654);
      if (released < 1) {
        dot(-2, y, 4 * (1 - released), 0xffffb55d);
        dot(-2.5, y, 2.8 * (1 - released), 0xffa95532);
        dot(-3.5, y, 1.6 * (1 - released), 0xffffddb1);
      }
    }
  }

  void train() {
    surface.save();
    surface.clipRect(const Rect.fromLTWH(-22, -60, 44, 120));
    for (double i = -60; i < 60; i += 6) rect(-12, i, 24, 4, 0xff46312c);
    for (final x in [-7.0, 7.0]) {
      line(x, -60, x, 60, 0xff171620, 4);
      line(x, -60, x, 60, 0xffa4a3a6, 1.7);
    }
    line(-13, 0, 13, 0, 0xffffd037, 3.4);
    if (blocked) {
      final t = event.cycle / event.spec.activeFor;
      final nose = -28 + t * 150;
      for (int i = 0; i < 3; i++) {
        final y = nose - i * 32;
        rect(-11, y - 32, 22, 33, 0xff191c27, 2);
        rect(-10, y - 30, 20, 29, [0xffffa33d, 0xffb14a38, 0xff3c8096][i], 2);
        if (i == 0) {
          rect(-9, y - 7, 18, 5, 0xff172936, 1);
          for (final side in [-7.0, 7.0]) lamp(side, y - 1, 0xffffdf95);
        }
        for (double n = -27; n < (i == 0 ? -8 : -3); n += 4)
          line(-8, y + n, 8, y + n, 0x680b1526, 2);
      }
    }
    surface.restore();
    for (final s in [-1.0, 1.0]) {
      at(0, 0, () {
        rect(-19, -22, 4, blocked ? 21 : 6, 0xffffe7ce, 1);
        if (blocked)
          for (double y = -15; y < -1; y += 7) rect(-19, y, 4, 3, 0xffe23d46);
        beacon(-17, -20, state);
      }, angle: s == 1 ? 0 : math.pi);
    }
  }

  void crossing() {
    for (double y = -13; y <= 14; y += 5) rect(-11, y, 22, 2.6, 0x82def4d2);
    for (final side in [-1.0, 1.0]) {
      rect(-13, side * 15 - 1.5, 26, 3, 0x88f0e489);
    }
    final progress = event.cleared ? released : event.duckProgress;
    for (int i = 0; i < 3; i++) {
      final y = 7 - i * 10 + progress * 43;
      at(
        i == 1 ? -3 : 2,
        y,
        () {
          dot(0, 0, 7, 0xff322629);
          dot(0, -1, 5.5, 0xffffbd2f);
          dot(0, 2.6, 4.7, 0xffffe47a);
          rect(-2.3, 6, 4.6, 3, 0xffff7f30, 1.2);
          dot(-2, 3.5, .9, 0xff402637);
          dot(2, 3.5, .9, 0xff402637);
          dot(-2, -2, 2.5, 0xffffdd5d);
        },
        angle: .16 * math.sin(time * 5 + i),
        scale: i == 0 ? 1 : .68,
      );
    }
  }

  void scanner() {
    final color = event.scannedAt != null ? danger : state;
    final x = 5 * math.sin(time * 5);
    surface.drawRect(
      const Rect.fromLTWH(-9, -19, 18, 38),
      fill(color.withAlpha(65)),
    );
    for (final y in [-19.0, 19.0]) {
      rect(-13, y - 4, 26, 8, 0xff12213b, 2);
      rect(-12, y - 3, 24, 6, 0xff70889d, 2);
      rect(-10, y - 2, 20, 4, 0xff1d314b);
      beacon(x, y, color);
    }
    surface.drawLine(
      Offset(x, -18),
      Offset(x, 18),
      stroke(color.withAlpha(85), 8),
    );
    surface.drawLine(Offset(x, -18), Offset(x, 18), stroke(color, 3.5));
    line(x, -17, x, 17, 0xeaffffff, 1.1);
    // A shrinking meter shows how long the current color will last.
    if (!event.committed) {
      final duration = blocked
          ? event.spec.activeFor
          : event.spec.period - event.spec.activeFor;
      final left =
          (blocked ? event.spec.activeFor : event.spec.period) - event.cycle;
      surface.drawLine(
        const Offset(-11, -26),
        Offset(-11 + 22 * left / duration, -26),
        stroke(color, 2.5),
      );
    }
  }

  void cab() {
    // The taxi edges over to the kerb as the driver catches up with it.
    final move = ((30 - event.gap) / 60).clamp(0.0, 1.0);
    final pull = math.max(released, (move * 2.6).clamp(0.0, 1.0));
    at(13 * move, 3 + 20 * pull, () {
      rect(-15, -9, 30, 18, 0xff231729, 5);
      rect(-14, -8, 28, 16, 0xffff9322, 4);
      rect(-10, -7, 17, 14, 0xff1c2636, 2);
      rect(-6, -6, 9, 12, 0xffffbd3c, 2);
      for (int i = 0; i < 6; i++) {
        rect(-4 + (i % 2) * 2, -6 + i * 2, 2, 2, 0xff131829);
        rect(-2 - (i % 2) * 2, -6 + i * 2, 2, 2, 0xfffff5cb);
      }
      for (final s in [-1.0, 1.0]) {
        rect(11, s * 5 - 1.5, 3, 3, 0xfffff3c6, 1);
        rect(-14, s * 5 - 1.5, 2, 3, 0xffdb322b, 1);
      }
    }, angle: .38 * math.sin(pull * math.pi));
  }

  void strip() {
    rect(-4, -19, 9, 38, 0xff180f1f, 2);
    for (double y = -15; y <= 15; y += 6) {
      poly([3, y - 2.7, 3, y + 2.7, -10 + released * 12, y], 0xfffd5a66);
      poly([1, y - 1.8, 1, y + 1.8, -8 + released * 9, y], 0xffffebcf);
    }
    for (final y in [-19.0, 19.0]) beacon(0, y, state);
  }

  void barrier() {
    if (blocked) {
      rect(-5, -16, 10, 32, 0xff241c28, 2);
      rect(-3.5, -16, 7, 32, 0xffd63d43);
      for (double y = -15; y <= 10; y += 8) {
        poly([-3.5, y + 3, 3.5, y, 3.5, y + 4, -3.5, y + 7], 0xffffebbd);
      }
    }
    for (final side in [-1.0, 1.0]) {
      rect(-9, side * 17 - 4, 18, 8, 0xff437c9a, 2);
      rect(-8, side * 17 - 3, 16, 6, 0xff071225, 2);
      beacon(0, side * 16, state);
    }
  }
}
