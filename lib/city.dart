import 'dart:math' as math;
import 'dart:ui' show ClipOp;
import 'package:flutter/material.dart';
import 'engine.dart';

part 'street_events.dart';
part 'districts.dart';
part 'riverfront.dart';
part 'landmarks.dart';
part 'crossings.dart';

const gold = Color(0xffffd037),
    mint = Color(0xff54efab),
    danger = Color(0xffff516a),
    ink = Color(0xff0b0e18),
    panel = Color(0xff191e2e),
    cool = Color(0xffa9b1c9);
const board = Size(360, 468);

const districtAccents = [
  Color(0xff8dbbff),
  Color(0xff3fd8c4),
  Color(0xffe46ad8),
  Color(0xffffc163),
  Color(0xffff8a5c),
  Color(0xff6fe08f),
  Color(0xff5cc0ff),
  Color(0xffffb077),
  Color(0xffff5d74),
  Color(0xff75edff),
];

Paint fill(Color c) => Paint()..color = c;
Paint stroke(Color c, double w) => fill(c)
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;
void box(Canvas canvas, Rect r, double radius, Color color) => canvas.drawRRect(
  RRect.fromRectAndRadius(r, Radius.circular(radius)),
  fill(color),
);
void halo(Canvas canvas, Offset point, double radius, Color color) {
  final rect = Rect.fromCircle(center: point, radius: radius);
  canvas.drawCircle(
    point,
    radius,
    Paint()
      ..shader = RadialGradient(
        colors: [color, color.withAlpha(0)],
      ).createShader(rect),
  );
}

void paintCar(
  Canvas canvas,
  Offset p,
  double angle,
  bool police,
  double time, [
  Color body = gold,
  Color trim = const Color(0xffefa31b),
]) {
  canvas.save();
  canvas.translate(p.dx, p.dy);
  canvas.rotate(angle + math.pi / 2);
  final color = police ? const Color(0xffeef3ff) : body;
  void rect(double x, double y, double w, double h, double r, Color c) =>
      box(canvas, Rect.fromLTWH(x, y, w, h), r, c);
  final beam = Path()
    ..moveTo(-7, -11)
    ..lineTo(-15, -45)
    ..lineTo(15, -45)
    ..lineTo(7, -11)
    ..close();
  canvas.drawPath(
    beam,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(0), color.withAlpha(80)],
      ).createShader(beam.getBounds()),
  );
  rect(-10, -16, 20, 35, 6, const Color(0x99000000));
  for (double x in [-10, 7]) {
    rect(x, -10, 3, 6, 1, ink);
    rect(x, 6, 3, 6, 1, ink);
  }
  rect(-8.5, -16, 17, 32, 5, color);
  rect(-7, -15, 14, 29, 4, police ? ink : trim);
  rect(-6, -14, 12, 8, 2, police ? panel : body);
  rect(-7, -8, 14, 19, 3, const Color(0xff101929));
  rect(-5, -7, 10, 4, 1, const Color(0xff344763));
  rect(-5, -2, 10, 9, 1.5, color);
  for (double x in [-6.5, 3.0]) {
    rect(x, -15, 3.5, 2, 1, Colors.white);
    rect(x, 13, 3.5, 2, .6, danger);
  }
  if (police) {
    for (final s in [-1, 1]) {
      final c = s < 0 ? danger : const Color(0xff448bff);
      final active = (time * 4).floor().isEven == (s < 0);
      halo(
        canvas,
        Offset(s * 7, 1),
        active ? 24 : 14,
        c.withAlpha(active ? 220 : 120),
      );
      rect(s * 4 - 4, -1.5, 8, 5, 1, c);
      rect(s * 4 - 2, 0, 4, 2, .5, Colors.white);
    }
  }
  canvas.restore();
}

typedef LightKit = ({
  String id,
  String name,
  Color glow,
  Color tail,
  int price,
});

// Sample the driven route so the light fades around corners with the car.
void paintLights(Canvas canvas, LightKit kit, RouteLine road, double distance) {
  final car = road.sample(distance);
  halo(canvas, car.at, 36, kit.glow.withAlpha(205));
  final brush = Paint()..strokeCap = StrokeCap.round;
  for (final side in [-5.0, 5.0]) {
    Offset? last;
    for (int i = 0; i <= 16; i++) {
      final d = distance - 10 - i * 3;
      if (d < 0) break;
      final point = road.sample(d);
      final pos = point.at + Offset(-point.heading.dy, point.heading.dx) * side;
      if (last != null) {
        final t = (i - 1) / 16;
        final color = Color.lerp(kit.glow, kit.tail, t)!;
        canvas.drawLine(
          last,
          pos,
          brush
            ..strokeWidth = 8
            ..color = color.withValues(alpha: .24 * (1 - t)),
        );
        canvas.drawLine(
          last,
          pos,
          brush
            ..strokeWidth = 2.6
            ..color = color.withValues(alpha: 1 - t),
        );
      }
      last = pos;
    }
  }
}

class OverlayMap extends CustomPainter {
  final Run run;
  final double time;
  final Color body, trim;
  final LightKit? kit;
  OverlayMap(
    this.run,
    this.time, [
    this.body = gold,
    this.trim = const Color(0xffefa31b),
    this.kit,
  ]);
  void tag(Canvas canvas, Offset center, String name) {
    canvas.drawCircle(center, 15, fill(ink));
    canvas.drawCircle(center, 12, fill(gold));
    final text = TextPainter(
      text: TextSpan(
        text: name,
        style: const TextStyle(
          color: ink,
          fontFamily: 'Barlow',
          fontSize: 18,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, center - Offset(text.width / 2, text.height / 2));
    text.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 468);
    final road = run.player.road;
    final onRiver = run.encounter?.kind == Hazard.firewall;
    final route = Path()..addPolygon(road.nodes, false);
    canvas.drawPath(route, stroke(gold.withAlpha(40), 11));
    canvas.drawPath(route, stroke(gold, 3.4));
    void arrows(RouteLine line, double spacing, Color color) {
      for (double x = 38; x < line.length - 22; x += spacing) {
        final loc = line.sample(x);
        if (run.signals.any((s) => (s.at - loc.at).distance < 30)) continue;
        canvas.save();
        canvas.translate(loc.at.dx, loc.at.dy);
        canvas.rotate(loc.heading.direction);
        final mark = Path()
          ..moveTo(-3, -4)
          ..lineTo(2, 0)
          ..lineTo(-3, 4);
        canvas.drawPath(mark, stroke(ink, 4.5));
        canvas.drawPath(mark, stroke(color, 2.5));
        canvas.restore();
      }
    }

    arrows(road, 60, gold);
    if (run.mission.pickup != null && !run.carrying) {
      _pickupZone(canvas, run, time);
    }
    if (kit != null) paintLights(canvas, kit!, road, run.player.distance);
    if (onRiver) _patrolLanes(canvas, run);
    for (final cop in run.cops) {
      if (!onRiver) {
        for (double i = 0; i < cop.road.length; i += 12) {
          canvas.drawLine(
            cop.road.sample(i).at,
            cop.road.sample(i + 5).at,
            stroke(danger.withAlpha(180), 2),
          );
        }
        arrows(cop.road, 74, danger);
      }
      final near =
          (run.player.at - cop.at).distance <= run.radar + Run.nearBand;
      canvas.drawCircle(
        cop.at,
        run.radar,
        fill(danger.withAlpha(near ? 78 : 42)),
      );
      canvas.drawCircle(cop.at, run.radar, stroke(danger.withAlpha(185), 1.4));
    }
    final event = run.encounter;
    if (event != null) _Crossing(canvas, event, time).paint();
    for (final signal in run.signals) {
      canvas.save();
      canvas.translate(signal.at.dx, signal.at.dy);
      if (signal.vertical) canvas.rotate(math.pi / 2);
      if ((!onRiver && run.phase == Phase.ready) ||
          (run.player.stopped && (signal.at - run.player.at).distance < 53)) {
        canvas.drawCircle(
          Offset.zero,
          26 + 2 * math.sin(time * 4),
          stroke(Colors.white.withAlpha(110), 1.4),
        );
      }
      canvas.drawCircle(Offset.zero, 22, fill(ink));
      canvas.drawCircle(Offset.zero, 21, stroke(const Color(0xff8695b0), 1.4));
      canvas.drawLine(
        const Offset(-12, 0),
        const Offset(12, 0),
        stroke(mint, 3),
      );
      for (int i = 0; i < 2; i++) {
        canvas.drawPath(
          Path()
            ..moveTo(7, -5)
            ..lineTo(12, 0)
            ..lineTo(7, 5),
          stroke(mint, 3),
        );
        canvas.drawLine(
          const Offset(-6, -13),
          const Offset(6, -13),
          stroke(danger, 3.5),
        );
        canvas.rotate(math.pi);
      }
      canvas.restore();
      _signalBadge(canvas, signal);
      if (event != null) _districtSignal(canvas, event, signal);
    }
    tag(canvas, road.nodes.last, 'B');
    final start = road.nodes.first;
    // The A tag sits beside the start, away from the road.
    final across = road.sample(0).heading.dx == 0;
    tag(
      canvas,
      start +
          (across
              ? Offset(start.dx > 180 ? -32 : 32, 0)
              : Offset(0, start.dy > 400 ? -32 : 32)),
      'A',
    );
    for (final unit in [...run.cops, run.player]) {
      if (!unit.cop) halo(canvas, unit.at, 31, body.withAlpha(92));
      paintCar(
        canvas,
        unit.at,
        unit.heading.direction,
        unit.cop,
        time,
        body,
        trim,
      );
    }
    if (run.carrying) {
      _diamond(canvas, run.player.at, .62);
    }
  }

  @override
  bool shouldRepaint(OverlayMap old) => true;
}
