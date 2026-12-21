part of 'city.dart';

const diamond = Color(0xff57edff);
const linkedColor = Color(0xffce95ff);
const timerColor = Color(0xff63adff);

// A faceted stone with a dark outline stays visible over the lane markings.
void _diamond(Canvas canvas, Offset center, double scale) {
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.scale(scale);
  final stone = Path()
    ..moveTo(-14, -4)
    ..lineTo(-8, -11)
    ..lineTo(8, -11)
    ..lineTo(14, -4)
    ..lineTo(0, 12)
    ..close();
  canvas.drawPath(stone, stroke(ink, 5));
  canvas.drawPath(stone, fill(const Color(0xff268be7)));
  canvas.drawPath(
    Path()
      ..moveTo(-14, -4)
      ..lineTo(-8, -11)
      ..lineTo(8, -11)
      ..lineTo(14, -4)
      ..close(),
    fill(diamond),
  );
  canvas.drawPath(
    Path()
      ..moveTo(-6, -4)
      ..lineTo(0, -11)
      ..lineTo(6, -4)
      ..lineTo(0, 12)
      ..close(),
    fill(const Color(0xffaffaff)),
  );
  canvas.drawPath(stone, stroke(Colors.white, 1.4));
  canvas.drawLine(
    const Offset(-13, -4),
    const Offset(13, -4),
    stroke(Colors.white, 1.2),
  );
  canvas.restore();
}

void _pickupZone(Canvas canvas, Run run, double time) {
  final road = run.player.road;
  final target = run.mission.pickup!;
  final zone = Path();
  for (int i = -12; i <= 12; i++) {
    final p = road.sample(target + i * Run.pickupRadius / 12).at;
    if (i == -12) {
      zone.moveTo(p.dx, p.dy);
    } else {
      zone.lineTo(p.dx, p.dy);
    }
  }
  canvas.drawPath(
    zone,
    stroke(diamond.withAlpha(run.canGrab ? 98 : 48), 28)
      ..strokeCap = StrokeCap.butt,
  );
  for (final edge in [-1, 1]) {
    final s = road.sample(target + edge * Run.pickupRadius);
    final across = Offset(-s.heading.dy, s.heading.dx) * 14;
    canvas.drawLine(s.at - across, s.at + across, stroke(diamond, 2.5));
  }
  final center = road.sample(target).at;
  halo(canvas, center, 38 + 4 * math.sin(time * 4), diamond.withAlpha(190));
  canvas.drawCircle(center, 19, fill(const Color(0xff102339)));
  canvas.drawCircle(center, 19, stroke(diamond, 1.8));
  _diamond(canvas, center, 1);
}

// A chain or clock tag identifies each special switch without relying on hue.
void _signalBadge(Canvas canvas, Signal signal) {
  if (!signal.linked && signal.duration == null) return;
  final color = signal.linked ? linkedColor : timerColor;
  final active = signal.timer > 0;
  final ring = Rect.fromCircle(center: signal.at, radius: 23);
  canvas.drawCircle(signal.at, 23, stroke(active ? ink : color, 3.5));
  if (active) {
    canvas.drawArc(
      ring,
      -math.pi / 2,
      math.pi * 2 * signal.timer / signal.duration!,
      false,
      stroke(color, 4),
    );
  }
  canvas.save();
  canvas.translate(signal.at.dx + 17, signal.at.dy - 18);
  canvas.drawCircle(Offset.zero, 11, fill(ink));
  canvas.drawCircle(Offset.zero, 9.5, fill(color));
  if (signal.linked) {
    canvas.rotate(-math.pi / 4);
    for (final side in [-3.4, 3.4]) {
      final rect = Rect.fromCenter(
        center: Offset(side, 0),
        width: 7,
        height: 5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        stroke(ink, 1.7),
      );
    }
    canvas.drawLine(const Offset(-3, 0), const Offset(3, 0), stroke(ink, 1.6));
  } else {
    final seconds = (active ? signal.timer : signal.duration!).ceil();
    final text = TextPainter(
      text: TextSpan(
        text: '${seconds}s',
        style: const TextStyle(
          fontFamily: "Barlow",
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: ink,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
    text.dispose();
  }
  canvas.restore();
}
