import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'engine.dart';

const gold = Color(0xffffd037),
    mint = Color(0xff54efab),
    danger = Color(0xffff516a),
    ink = Color(0xff0b0e18),
    panel = Color(0xff191e2e),
    cool = Color(0xffa9b1c9);
const board = Size(360, 468);

// A colour wash over each district's map, and its accent in menus.
const districtTints = <Color?>[
  null,
  Color(0x5520c0b0),
  Color(0x55d040c8),
  Color(0x55e0a040),
  Color(0x55d06a3a),
  Color(0x5540c070),
  Color(0x5540a0ff),
  Color(0x557a50ff),
  Color(0x55ff3050),
  Color(0x55a0e0ff),
];
const districtAccents = [
  Color(0xff7fa7ff),
  Color(0xff3fd8c4),
  Color(0xffe46ad8),
  Color(0xffffc163),
  Color(0xffff8a5c),
  Color(0xff6fe08f),
  Color(0xff5cc0ff),
  Color(0xffa98bff),
  Color(0xffff5d74),
  Color(0xffc9f1ff),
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

class District extends CustomPainter {
  final int index;
  District(this.index);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 468);
    canvas.drawColor(const Color(0xff222b41), BlendMode.src);
    final rng = math.Random(index + 45);
    final roofs = [
      const Color(0xff303952),
      const Color(0xff343954),
      const Color(0xff283249),
      const Color(0xff2f354a),
    ];
    final lit = [
      const Color(0xffecad5d),
      const Color(0xff7fa7cf),
      const Color(0xffab86eb),
      const Color(0xff65cdce),
    ];
    // Draw raised blocks with rim highlights, windows and roof equipment.
    void roof(Rect r) {
      final tone = roofs[rng.nextInt(roofs.length)];
      final light = lit[rng.nextInt(lit.length)];
      box(canvas, r.translate(3, 6).inflate(1), 3, const Color(0xff0e1220));
      box(canvas, r.translate(0, 4), 2, const Color(0xff181d2d));
      for (double x = r.left + 3; x < r.right - 3; x += 5) {
        if (rng.nextDouble() < .48)
          canvas.drawRect(
            Rect.fromLTWH(x, r.bottom + 1, 2.5, 1.6),
            fill(light.withAlpha(170)),
          );
      }
      box(canvas, r, 2, Color.lerp(tone, Colors.white, .09)!);
      box(canvas, r.deflate(1), 1, tone);
      box(canvas, r.deflate(3), 1, const Color(0x44151b2d));
      if (r.width > 23 && r.height > 23) {
        final v = r.topLeft + const Offset(6, 6);
        box(canvas, v & const Size(12, 10), 1, const Color(0xff1b2234));
        box(canvas, v & const Size(10, 8), 1, const Color(0xff485169));
        for (int i = 0; i < 3; i++)
          canvas.drawLine(
            v + Offset(2, 2.0 + i * 2),
            v + Offset(8, 2.0 + i * 2),
            stroke(const Color(0xff232a40), 1),
          );
        if (r.height > 32 && rng.nextBool()) {
          final spot = r.bottomRight - const Offset(10, 10);
          canvas.drawCircle(spot, 5, fill(const Color(0xff151c2d)));
          canvas.drawCircle(
            spot - const Offset(1, 1),
            4,
            fill(const Color(0xff424962)),
          );
          canvas.drawCircle(
            spot - const Offset(1, 1),
            2,
            fill(const Color(0xff22293b)),
          );
        }
      }
    }

    void tree(Offset p) {
      canvas.drawCircle(
        p + const Offset(2, 2),
        5.5,
        fill(const Color(0xff101627)),
      );
      canvas.drawCircle(p, 5, fill(const Color(0xff1b3941)));
      canvas.drawCircle(
        p - const Offset(1, 1),
        3.6,
        fill(const Color(0xff25505a)),
      );
      canvas.drawCircle(
        p - const Offset(2, 2),
        1.7,
        fill(const Color(0xff32636a)),
      );
    }

    for (double x = 66; x <= 294; x += 114) {
      for (double y = 0; y < 468; y += 13) {
        canvas.drawRect(
          Rect.fromLTWH(x - .6, y, 1.2, 6),
          fill(const Color(0xff596078)),
        );
      }
    }
    for (double y = 100; y <= 368; y += 134) {
      for (double x = 0; x < 360; x += 13) {
        canvas.drawRect(
          Rect.fromLTWH(x, y - .6, 6, 1.2),
          fill(const Color(0xff596078)),
        );
      }
      for (double x = 66; x <= 294; x += 114) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, y), width: 38, height: 38),
          fill(const Color(0xff222b41)),
        );
        canvas.save();
        canvas.translate(x, y);
        for (int k = 0; k < 4; k++) {
          for (int z = -3; z <= 3; z++)
            canvas.drawRect(
              Rect.fromLTWH(z * 4 - 1, 19, 2, 5),
              fill(const Color(0xff48516a)),
            );
          canvas.rotate(math.pi / 2);
        }
        canvas.restore();
      }
    }
    for (double x = -48; x < 360; x += 114) {
      for (double y = -34; y < 468; y += 134) {
        final block = Rect.fromLTWH(x + 19, y + 19, 76, 96);
        box(canvas, block, 10, const Color(0xff444d66));
        box(canvas, block.deflate(1), 9, const Color(0xff2d344b));
        box(canvas, block.deflate(5), 6, const Color(0xff141b2b));
        final area = block.deflate(10);
        if (rng.nextInt(5) == 0) {
          for (int n = 0; n < 6; n++) {
            final start = area.topLeft + Offset(0, 12.0 * n);
            canvas.drawLine(
              start,
              start + const Offset(16, 0),
              stroke(const Color(0xff3b4050), 1),
            );
            if (n < 5 && rng.nextBool())
              box(
                canvas,
                (start + const Offset(1, 2)) & const Size(13, 7),
                2,
                roofs[n % 4],
              );
          }
          roof(
            Rect.fromLTRB(
              area.left + 23,
              area.top,
              area.right,
              area.bottom - 5,
            ),
          );
        } else {
          final split = area.top + 25 + rng.nextInt(18);
          roof(Rect.fromLTRB(area.left, area.top, area.right, split));
          roof(
            Rect.fromLTRB(area.left, split + 10, area.right, area.bottom - 3),
          );
        }
        final side = rng.nextBool() ? block.left + 5 : block.right - 5;
        for (int n = 0; n < 3; n++) tree(Offset(side, block.top + 19 + n * 14));
        final lamp = Offset(block.left + 10, block.bottom - 3);
        halo(canvas, lamp, 23, const Color(0x44ffb467));
        canvas.drawCircle(lamp, 1.5, fill(const Color(0xffe8b775)));
        final led = Offset(block.right - 12, block.top + 3);
        halo(canvas, led, 16, const Color(0x4469adff));
        canvas.drawCircle(led, 1.2, fill(const Color(0xff88b7ff)));
      }
    }
    final bounds = Offset.zero & board;
    // Each district has its own colour, from blue downtown to the icy grid.
    final tint = districtTints[districtOf(index) % districtTints.length];
    if (tint != null) {
      canvas.drawRect(bounds, Paint()
        ..color = tint
        ..blendMode = BlendMode.color);
      canvas.drawRect(bounds, Paint()
        ..color = tint.withAlpha(18)
        ..blendMode = BlendMode.screen);
    }
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          radius: .78,
          colors: [Color(0x00141628), Color(0x80101320)],
        ).createShader(bounds),
    );
  }

  @override
  bool shouldRepaint(District old) => index != old.index;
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

class OverlayMap extends CustomPainter {
  final Run run;
  final double time;
  final Color body, trim;
  OverlayMap(
    this.run,
    this.time, [
    this.body = gold,
    this.trim = const Color(0xffefa31b),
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
    for (final cop in run.cops) {
      for (double i = 0; i < cop.road.length; i += 12) {
        canvas.drawLine(
          cop.road.sample(i).at,
          cop.road.sample(i + 5).at,
          stroke(danger.withAlpha(180), 2),
        );
      }
      arrows(cop.road, 74, danger);
      canvas.drawCircle(cop.at, run.radar, fill(danger.withAlpha(42)));
      canvas.drawCircle(
        cop.at,
        run.radar,
        stroke(danger.withAlpha(185), 1.4),
      );
    }
    for (final signal in run.signals) {
      canvas.save();
      canvas.translate(signal.at.dx, signal.at.dy);
      if (signal.vertical) canvas.rotate(math.pi / 2);
      if (run.phase == Phase.ready ||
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
  }

  @override
  bool shouldRepaint(OverlayMap old) => true;
}
