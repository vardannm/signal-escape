part of 'city.dart';

// Paint the non-moving layers once per route. Each district has its own
// materials, skyline, lane markings and palette. Street geometry comes from
// the actual lanes driven by the player and patrols, including heist detours.
class District extends CustomPainter {
  final int index;
  final Mission mission;
  const District(this.index, this.mission);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / board.width, size.height / board.height);
    _City(canvas, index, mission).draw();
  }

  @override
  bool shouldRepaint(District old) =>
      index != old.index || mission != old.mission;
}

const _materials = [
  // Ground, asphalt, curb, lane width
  (0xff162135, 0xff29364c, 0xff6d85a0, 38.0),
  (0xff083e50, 0xff243844, 0xff80a1a0, 34.0),
  (0xff150e2d, 0xff251d3c, 0xff963fb8, 36.0),
  (0xff593f37, 0xff423843, 0xffad8a66, 32.0),
  (0xff433530, 0xff353036, 0xff8a7163, 36.0),
  (0xff19462f, 0xff24373b, 0xff859570, 31.0),
  (0xff304358, 0xff1b293e, 0xff7c93a8, 41.0),
  (0xff302338, 0xff302639, 0xffac7b66, 42.0),
  (0xff351f29, 0xff2b2530, 0xff915364, 36.0),
  (0xff1c4737, 0xff26393b, 0xff99a38c, 32.0),
];

class _Drawing {
  final Canvas surface;
  _Drawing(this.surface);
  void at(
    double x,
    double y,
    VoidCallback paint, {
    double angle = 0,
    double scale = 1,
  }) {
    surface.save();
    surface.translate(x, y);
    surface.rotate(angle);
    surface.scale(scale);
    paint();
    surface.restore();
  }

  void rect(
    double x,
    double y,
    double w,
    double h,
    int color, [
    double radius = 0,
  ]) => box(surface, Rect.fromLTWH(x, y, w, h), radius, Color(color));
  void line(
    double x,
    double y,
    double x2,
    double y2,
    int color, [
    double width = 1,
  ]) => surface.drawLine(
    Offset(x, y),
    Offset(x2, y2),
    stroke(Color(color), width),
  );
  void dot(double x, double y, double radius, int color) =>
      surface.drawCircle(Offset(x, y), radius, fill(Color(color)));
  void ring(double x, double y, double radius, int color, [double width = 1]) =>
      surface.drawCircle(Offset(x, y), radius, stroke(Color(color), width));
  void poly(List<double> coords, int color) {
    final p = Path()..moveTo(coords[0], coords[1]);
    for (int i = 2; i < coords.length; i += 2)
      p.lineTo(coords[i], coords[i + 1]);
    surface.drawPath(p..close(), fill(Color(color)));
  }

  void lamp(double x, double y, int color, [double radius = 12]) {
    halo(surface, Offset(x, y), radius, Color(color).withAlpha(105));
    dot(x, y, 1.25, color);
  }

  void word(String s, double size, int color) {
    final text = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: 'Barlow',
          fontSize: size,
          color: Color(color),
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    text.paint(surface, Offset(-text.width / 2, -text.height / 2));
    text.dispose();
  }
}

class _City extends _Drawing {
  final int index;
  final Mission mission;
  final int zone;
  final math.Random random;
  _City(super.surface, this.index, this.mission)
    : zone = districtOf(index) % _materials.length,
      random = math.Random(
        mission.stageIndex * 317 +
            (index + 3) * 71 +
            (mission.pickup == null ? 0 : 877),
      );
  Color get accent => districtAccents[zone];
  double rand(double range) => random.nextDouble() * range;
  void draw() {
    final bounds = Offset.zero & board;
    surface.clipRect(bounds);
    surface.drawColor(Color(_materials[zone].$1), BlendMode.src);
    if (zone == 9) {
      riverfront();
      streetNetwork(surface, mission);
      surface.drawRect(
        bounds,
        Paint()
          ..shader = const RadialGradient(
            radius: .77,
            colors: [Color(0x00061419), Color(0x18061419), Color(0x8d020818)],
            stops: [0, .56, 1],
          ).createShader(bounds),
      );
      return;
    }
    background();
    // Each of the five escapes and the heist has its own central layout.
    const layouts = [
      [0, 1, 2, 3],
      [2, 0, 3, 1],
      [1, 3, 0, 2],
      [3, 2, 1, 0],
      [3, 0, 2, 1],
      [1, 2, 3, 0],
    ];
    final layout =
        layouts[mission.pickup == null
            ? (index + mission.stageIndex * 2) % perDistrict
            : 5];
    final perimeter = [for (int i = 0; i < 12; i++) 4 + i % 6]..shuffle(random);
    for (int row = 0; row < 4; row++) {
      for (int col = 0; col < 4; col++) {
        final inside = (row == 1 || row == 2) && (col == 1 || col == 2);
        final style = inside
            ? layout[(row - 1) * 2 + col - 1]
            : perimeter.removeLast();
        at(9.0 + 114 * col, 33.0 + 134 * row, () => lot(style));
      }
    }
    streetNetwork(surface, mission);
    surface.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          radius: .76,
          colors: [Color(0x0000050f), Color(0x14060916), Color(0x8a010614)],
          stops: [0, .56, 1],
        ).createShader(bounds),
    );
  }

  void streetNetwork(Canvas surface, Mission mission) {
    final (_, road, kerb, w) = _materials[zone];
    final streets = Path();
    final paths = [mission.path, for (final p in mission.patrols) p.road];
    final segments = <(Offset, Offset)>{};
    for (final path in paths) {
      final points = [...path.nodes];
      // Carry every entrance and exit to the edge of the board.
      points[0] -= path.sample(0).heading * 65;
      points.last += path.sample(path.length).heading * 65;
      streets.addPolygon(points, false);
      for (int i = 1; i < points.length; i++)
        segments.add((points[i - 1], points[i]));
    }
    if (zone == 9) {
      expressway(streets);
      return;
    }
    surface.drawPath(
      streets.shift(const Offset(2, 4)),
      stroke(const Color(0x77000812), w + 10),
    );
    if (zone == 2)
      surface.drawPath(streets, stroke(accent.withAlpha(40), w + 12));
    surface.drawPath(streets, stroke(const Color(0xff0c1321), w + 6));
    surface.drawPath(streets, stroke(Color(kerb), w + 3));
    surface.drawPath(streets, stroke(Color(road), w));
    surface.drawPath(streets, stroke(const Color(0x24020713), w - 5));
    surface.drawPath(streets, stroke(Color(road), w - 9));
    for (final (a, b) in segments) {
      final length = (b - a).distance;
      at(a.dx, a.dy, () {
        if (zone == 3) {
          for (double x = 0; x < length; x += 5) {
            line(x, -15, x, 15, 0x33000000, .7);
            for (double y = -12 + rand(4); y < 12; y += 8)
              line(x, y, x + 4, y, 0x26000000, .5);
          }
        }
        for (double x = 0; x < length; x += 14) {
          line(x, 0, x + 6, 0, 0x3cffffff, 1.3);
          for (final side in [-1, 1]) {
            final y = side * (w / 2 - 3);
            final p = Offset(
              a.dx +
                  x * math.cos((b - a).direction) -
                  y * math.sin((b - a).direction),
              a.dy +
                  x * math.sin((b - a).direction) +
                  y * math.cos((b - a).direction),
            );
            if ([66, 180, 294].any((v) => (v - p.dx).abs() < 23) &&
                [100, 234, 368].any((v) => (v - p.dy).abs() < 23))
              continue;
            switch (zone) {
              case 0:
              case 7:
              case 3:
                line(x, y, x + 13, y, zone == 7 ? 0x7ad9a458 : 0x38f6eed5, 1);
              case 1:
                line(x, y, x + 7, y, 0xff9c8658, 2);
                if (x % 42 == 0) lamp(x, y + side * 3, 0xff8aeacf, 7);
              case 2:
                line(x, y, x + 9, y, side > 0 ? 0xa8fb3bdb : 0xab21e9ff, 1.3);
              case 4:
              case 8:
                line(
                  x,
                  y,
                  x + 4,
                  y - side * 3,
                  zone == 4 ? 0x8cfaba65 : 0x9ef43d54,
                  2,
                );
              case 5:
                dot(x, y, 1.2, 0x66e8dca0);
              case 6:
                line(x, y, x + 13, y, 0x92dfbf69);
                lamp(x, y + side * 3, 0xff9ecfff, 6);
            }
          }
        }
      }, angle: (b - a).direction);
    }
    for (final p in mission.lights.keys) {
      if (zone == 0 || zone == 7 || zone == 5) {
        at(p.dx, p.dy, () {
          for (int side = 0; side < 4; side++) {
            for (int j = -3; j <= 3; j++) rect(j * 4 - 1, 22, 2, 5, 0x47ecebd3);
            surface.rotate(math.pi / 2);
          }
        });
      }
    }
  }
}
