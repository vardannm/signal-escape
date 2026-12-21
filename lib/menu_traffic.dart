part of 'main.dart';

// The selected mission determines the first view. Browsing the background
// never changes the Play destination or writes to the player's save.
class _LivingCity extends StatefulWidget {
  final int initial;
  final bool wide, reduced;
  final CarPaint paint;
  const _LivingCity({
    super.key,
    required this.initial,
    required this.wide,
    required this.paint,
    required this.reduced,
  });
  @override
  State<_LivingCity> createState() => _LivingCityState();
}

class _LivingCityState extends State<_LivingCity>
    with SingleTickerProviderStateMixin {
  final seconds = ValueNotifier<double>(0);
  late final Ticker ticker;
  late MenuTraffic view = MenuTraffic(widget.initial);
  Duration? last;
  double sinceChange = 0;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(tick);
    if (!widget.reduced) ticker.start();
  }

  @override
  void didUpdateWidget(_LivingCity old) {
    super.didUpdateWidget(old);
    if (old.initial != widget.initial) {
      view = MenuTraffic(widget.initial);
      sinceChange = 0;
    }
    if (old.reduced != widget.reduced) {
      last = null;
      if (widget.reduced) {
        ticker.stop();
      } else {
        ticker.start();
      }
    }
  }

  void tick(Duration elapsed) {
    final dt = ((elapsed - (last ?? elapsed)).inMicroseconds / 1e6).clamp(
      0.0,
      .1,
    );
    last = elapsed;
    seconds.value += dt;
    sinceChange += dt;
    if (sinceChange >= 13) next(1);
  }

  void next(int step) {
    sinceChange = 0;
    setState(() => view = MenuTraffic((view.district + step) % districtCount));
  }

  @override
  void dispose() {
    ticker.dispose();
    seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final w = bounds.maxWidth, h = bounds.maxHeight;
      final wide = widget.wide;
      // The title sits lower on phones with a notch or a short display.
      final titleEdge =
          (.195 + MediaQuery.paddingOf(context).top / h + (h < 680 ? .055 : 0))
              .clamp(.195, .28);
      final scale = wide
          ? math.max(w * .65 / board.width, h / board.height)
          : math.max(w * 1.06 / board.width, h * .72 / board.height);
      final center = Offset(w * (wide ? .75 : .5), h * (wide ? .5 : .425));
      final width = scale * board.width, height = scale * board.height;
      final scene = _TrafficView(
        key: ValueKey(view.district),
        view: view,
        seconds: seconds,
        paint: widget.paint,
      );
      return Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: ink),
          Positioned(
            left: center.dx - width / 2,
            top: center.dy - height / 2,
            width: width,
            height: height,
            child: widget.reduced
                ? scene
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 750),
                    switchInCurve: Curves.easeInOut,
                    switchOutCurve: Curves.easeInOut,
                    child: scene,
                  ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: wide
                  ? const LinearGradient(
                      colors: [ink, ink, Colors.transparent],
                      stops: [0, .43, .63],
                    )
                  : LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [
                        ink,
                        ink,
                        Color(0xdc0b0e18),
                        Color(0x140b0e18),
                        Colors.transparent,
                        Color(0x600b0e18),
                        ink,
                        ink,
                      ],
                      stops: [
                        0,
                        .07,
                        titleEdge,
                        titleEdge + .115,
                        .47,
                        .58,
                        .735,
                        1,
                      ],
                    ),
            ),
          ),
        ],
      );
    },
  );
}

// The buildings and street network are cached independently of the traffic.
class _TrafficView extends StatelessWidget {
  final MenuTraffic view;
  final ValueNotifier<double> seconds;
  final CarPaint paint;
  const _TrafficView({
    super.key,
    required this.view,
    required this.seconds,
    required this.paint,
  });
  @override
  Widget build(BuildContext context) {
    final level = view.district * perDistrict;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: CustomPaint(painter: District(level, view.streets)),
          ),
          RepaintBoundary(
            child: CustomPaint(painter: _PassingCars(view, seconds, paint)),
          ),
        ],
      ),
    );
  }
}

class _PassingCars extends CustomPainter {
  final MenuTraffic view;
  final ValueNotifier<double> seconds;
  final CarPaint paintColor;
  _PassingCars(this.view, this.seconds, this.paintColor)
    : super(repaint: seconds);

  @override
  void paint(Canvas canvas, Size size) {
    final time = seconds.value;
    if (view.district == 9)
      RiverTraffic(
        view.district * perDistrict,
        view.streets,
        time,
      ).paint(canvas, size);
    canvas.scale(size.width / board.width, size.height / board.height);
    for (final car in view.cars(time)) {
      final color = car.paint < 0 ? paintColor : carPaints[car.paint];
      paintCar(
        canvas,
        car.at,
        car.angle,
        car.police,
        time,
        color.body,
        color.trim,
      );
    }
  }

  @override
  bool shouldRepaint(_PassingCars old) =>
      old.view != view ||
      old.seconds != seconds ||
      old.paintColor != paintColor;
}
