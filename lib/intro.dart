part of 'main.dart';

// The opening, as fractions of the intro animation. A traffic light counts
// down red, amber, green; the car launches in a burst of light streaks, the
// title slams in, sirens sweep past and the menu rises.
abstract final class Opening {
  static const duration = Duration(milliseconds: 4300);
  static const red = .09, amber = .19, green = .29;
  static double at(double value, double begin, double end, [Curve? curve]) =>
      (curve ?? Curves.easeOutCubic).transform(
        ((value - begin) / (end - begin)).clamp(0.0, 1.0),
      );
}

class IntroPainter extends CustomPainter {
  final Animation<double> opening;
  // Where the traffic light stands, as a fraction of the screen.
  final Offset focus;
  IntroPainter(this.opening, this.focus) : super(repaint: opening);

  @override
  void paint(Canvas canvas, Size size) {
    final v = opening.value;
    if (v >= 1) return;
    double stage(double begin, double end, [Curve? curve]) =>
        Opening.at(v, begin, end, curve);
    Color alpha(Color c, double f) =>
        c.withValues(alpha: c.a * f.clamp(0.0, 1.0));
    final full = Offset.zero & size;

    // Night: the screen starts black and the city wakes up behind it.
    final veil = 1 - stage(.0, .36, Curves.easeIn);
    if (veil > 0) canvas.drawRect(full, fill(alpha(ink, veil)));

    // The start light.
    final scale = math.min(size.width / 390, size.height / 700).clamp(.7, 1.4);
    final appear = stage(.0, .08, Curves.easeOutBack);
    final leave = stage(.34, .44, Curves.easeIn);
    if (appear > 0 && leave < 1) {
      final center = Offset(size.width * focus.dx, size.height * focus.dy);
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(scale * (.7 + .3 * appear) * (1 + .5 * leave));
      final shown = (appear * (1 - leave)).clamp(0.0, 1.0);
      // Pole and housing.
      canvas.drawRect(
        const Rect.fromLTWH(-4, 92, 8, 400),
        fill(alpha(const Color(0xff141a2a), shown)),
      );
      final housing = RRect.fromRectAndRadius(
        const Rect.fromLTWH(-44, -118, 88, 214),
        const Radius.circular(24),
      );
      canvas.drawRRect(
        housing.shift(const Offset(0, 6)),
        fill(alpha(const Color(0xaa000000), shown)),
      );
      canvas.drawRRect(housing, fill(alpha(const Color(0xff1b2133), shown)));
      canvas.drawRRect(
        housing,
        stroke(alpha(const Color(0xff4a5574), shown), 2),
      );
      final lamps = [
        (Opening.red, danger, -66.0),
        (Opening.amber, const Color(0xffffa928), -10.0),
        (Opening.green, mint, 46.0),
      ];
      for (final (time, color, y) in lamps) {
        final on = v >= time;
        final flare = on ? 1 - stage(time, time + .06) : 0.0;
        final spot = Offset(0, y);
        // Visor above each lamp.
        canvas.drawArc(
          Rect.fromCircle(center: spot, radius: 30),
          math.pi,
          math.pi,
          false,
          stroke(alpha(const Color(0xff0c101c), shown), 6),
        );
        if (on) {
          halo(canvas, spot, 70 + 50 * flare, alpha(color, .55 * shown));
        }
        canvas.drawCircle(
          spot,
          23,
          fill(alpha(on ? color : const Color(0xff0d1120), shown)),
        );
        if (on) {
          canvas.drawCircle(
            spot - const Offset(6, 6),
            7,
            fill(alpha(Colors.white, .55 * shown)),
          );
        } else {
          canvas.drawCircle(
            spot,
            23,
            stroke(alpha(color.withAlpha(60), shown), 1.5),
          );
        }
      }
      canvas.restore();
    }

    // Green: a flash and the car launches in a rush of light.
    if (v >= Opening.green) {
      final flash = 1 - stage(Opening.green, Opening.green + .1);
      if (flash > 0) {
        canvas.drawRect(
          full,
          fill(alpha(const Color(0xffe9fff4), .22 * flash)),
        );
      }
      final rush = stage(Opening.green, .62, Curves.easeOut);
      if (rush < 1) {
        final rng = math.Random(4);
        const colors = [gold, Color(0xffff5d6c), Colors.white, Color(0xff7fb3ff)];
        for (int i = 0; i < 34; i++) {
          final y = size.height * (.12 + .8 * rng.nextDouble());
          final length = (90 + rng.nextDouble() * 260) * scale;
          final speed = 1.6 + rng.nextDouble() * 1.8;
          final delay = rng.nextDouble() * .3;
          final t = ((rush - delay) / (1 - delay)).clamp(0.0, 1.0);
          if (t <= 0 || t >= 1) continue;
          final x = size.width * (1.2 - t * speed) + rng.nextDouble() * 80;
          final color = colors[i % colors.length];
          final fade = math.sin(t * math.pi);
          canvas.drawLine(
            Offset(x, y),
            Offset(x + length, y),
            Paint()
              ..strokeWidth = (1 + rng.nextDouble() * 2.4) * scale
              ..strokeCap = StrokeCap.round
              ..shader = LinearGradient(
                colors: [alpha(color, .95 * fade), alpha(color, 0)],
              ).createShader(Rect.fromLTWH(x, y - 2, length, 4)),
          );
        }
      }
    }

    // Sirens sweep past the bottom corners.
    final sirens = stage(.46, .9, Curves.linear);
    if (sirens > 0 && sirens < 1) {
      final envelope = math.sin(sirens * math.pi);
      final beat = (sirens * 7).floor().isEven;
      final pulse = math.pow(math.sin((sirens * 7 % 1) * math.pi), 2);
      final glow = envelope * pulse;
      final side = beat ? 0.0 : size.width;
      final color = beat ? danger : const Color(0xff448bff);
      final at = Offset(side, size.height * .86);
      halo(canvas, at, size.width * .9, alpha(color, .42 * glow));
    }
  }

  @override
  bool shouldRepaint(IntroPainter old) => old.opening != opening;
}

// Fades and slides a part of the menu in between begin and end of the
// opening. It ignores taps until it is mostly visible.
class Rise extends StatelessWidget {
  final Animation<double> opening;
  final double begin, end;
  final Offset from;
  final Curve curve;
  final Widget child;
  const Rise(
    this.opening,
    this.begin,
    this.end, {
    this.from = const Offset(0, 24),
    this.curve = Curves.easeOutCubic,
    required this.child,
    super.key,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: opening,
    child: child,
    builder: (context, child) {
      final t = Opening.at(opening.value, begin, end, curve);
      if (t >= 1) return child!;
      return IgnorePointer(
        ignoring: t < .6,
        child: Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(offset: from * (1 - t), child: child),
        ),
      );
    },
  );
}

// A band of light crosses the title as the opening ends.
class Shimmer extends StatelessWidget {
  final Animation<double> opening;
  final double begin, end;
  final Widget child;
  const Shimmer(
    this.opening,
    this.begin,
    this.end, {
    required this.child,
    super.key,
  });
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: opening,
    child: child,
    builder: (context, child) {
      final t = Opening.at(opening.value, begin, end, Curves.easeInOut);
      if (t <= 0 || t >= 1) return child!;
      final x = -.3 + 1.6 * t;
      return ShaderMask(
        blendMode: BlendMode.srcATop,
        shaderCallback: (bounds) => LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: const [
            Colors.transparent,
            Color(0xccffffff),
            Colors.transparent,
          ],
          stops: [
            (x - .12).clamp(0.0, 1.0),
            x.clamp(0.0, 1.0),
            (x + .12).clamp(0.0, 1.0),
          ],
        ).createShader(bounds),
        child: child,
      );
    },
  );
}
