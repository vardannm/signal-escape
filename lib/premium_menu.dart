part of 'main.dart';

class MainMenu extends StatefulWidget {
  final SharedPreferences prefs;
  // Play the opening, which shows only at launch.
  final bool intro;
  const MainMenu(this.prefs, {this.intro = false, super.key});
  @override
  State<MainMenu> createState() => _MainMenuState();
}

class _MainMenuState extends State<MainMenu> with TickerProviderStateMixin {
  SharedPreferences get prefs => widget.prefs;
  late final progress = Progress(prefs);
  late final opening = AnimationController(
    vsync: this,
    duration: Opening.duration,
    value: widget.intro ? 0 : 1,
  );
  // Drives the light sweep on Play and the distant sirens.
  late final ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );
  AudioPlayer? player;
  int lamp = 0;
  bool get reduced =>
      MediaQuery.disableAnimationsOf(context) ||
      (prefs.getBool('reduceMotion') ?? false);

  @override
  void initState() {
    super.initState();
    if (widget.intro) {
      opening.addListener(cue);
      opening.forward();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    motion();
  }

  // Follows the reduce motion setting.
  void motion() {
    if (reduced) {
      opening.value = 1;
      ambient.stop();
    } else if (!ambient.isAnimating) {
      ambient.repeat();
    }
  }

  // Each lamp of the start light clicks; green plays the go cue.
  void cue() {
    final passed = [
      Opening.red,
      Opening.amber,
      Opening.green,
    ].where((t) => opening.value >= t).length;
    if (passed == lamp) return;
    lamp = passed;
    if (prefs.getBool('vibration') ?? true) {
      passed == 3 ? HapticFeedback.mediumImpact() : HapticFeedback.selectionClick();
    }
    if (passed == 3 && (prefs.getBool('audio') ?? true)) {
      try {
        player ??= AudioPlayer();
        player!.play(AssetSource('go.wav')).catchError((_) {});
      } catch (_) {}
    }
  }

  // A tap during the opening hurries it to the end.
  void hurry() {
    if (!opening.isAnimating || opening.value > .9) return;
    opening.animateTo(
      1,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    opening.dispose();
    ambient.dispose();
    player?.dispose();
    super.dispose();
  }

  Future<void> openGame(int index, {bool training = false}) async {
    if (!training) progress.current = index;
    if (prefs.getBool('vibration') ?? true) HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration(milliseconds: reduced ? 0 : 260),
        reverseTransitionDuration: Duration(milliseconds: reduced ? 0 : 200),
        pageBuilder: (_, animation, secondary) =>
            GameScreen(prefs, training: training),
        transitionsBuilder: (_, animation, secondary, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
    if (mounted) setState(() {});
  }

  // A new player's first Play goes through training.
  Future<void> play() {
    final fresh =
        !progress.trained &&
        progress.cleared == 0 &&
        !(prefs.getBool('offered') ?? false);
    if (fresh) prefs.setBool('offered', true);
    return openGame(progress.current, training: fresh);
  }

  Future<void> pick() async {
    final index = await chooseLevel(context, progress, progress.current);
    if (index != null && mounted) await openGame(index);
  }

  Future<void> garage() async {
    await openGarage(context, progress);
    if (mounted) setState(() {});
  }

  void settings() {
    showPanel<void>(
      context,
      'SETTINGS',
      StatefulBuilder(
        builder: (sheet, update) {
          Widget option(
            IconData icon,
            String name,
            String subtitle,
            String key,
            bool fallback,
          ) {
            final enabled = prefs.getBool(key) ?? fallback;
            return SwitchListTile(
              value: enabled,
              activeThumbColor: ink,
              activeTrackColor: gold,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 4,
                vertical: 6,
              ),
              secondary: Icon(icon, color: enabled ? gold : cool),
              title: Text(
                name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                subtitle,
                style: const TextStyle(color: cool, fontSize: 13),
              ),
              onChanged: (value) {
                prefs.setBool(key, value);
                update(() {});
                setState(motion);
                if (key == 'vibration' && value) {
                  HapticFeedback.selectionClick();
                }
              },
            );
          }

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              option(
                Icons.volume_up_rounded,
                'Sound effects',
                'Signals and escape alerts',
                'audio',
                true,
              ),
              const Divider(color: Colors.white12),
              option(
                Icons.vibration_rounded,
                'Vibration',
                'Touch feedback on supported phones',
                'vibration',
                true,
              ),
              const Divider(color: Colors.white12),
              option(
                Icons.motion_photos_off_outlined,
                'Reduce motion',
                'Turn off the opening, rain, pulses and flashing lights',
                'reduceMotion',
                false,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget topBar() {
    Widget chip(Widget child, String tip, VoidCallback tap) => Tooltip(
      message: tip,
      child: Material(
        color: const Color(0xcc141a2b),
        shape: const StadiumBorder(side: BorderSide(color: Color(0xff3a4360))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 13, 6),
            child: child,
          ),
        ),
      ),
    );
    return Row(
      children: [
        chip(Coins(progress.coins, size: 15), 'Garage', garage),
        const SizedBox(width: 8),
        chip(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded, color: gold, size: 21),
              const SizedBox(width: 4),
              Text(
                '${progress.totalStars}',
                style: display(19.5),
              ),
              Text(
                ' / ${missions.length * 3}',
                style: display(15, cool),
              ),
            ],
          ),
          'Stars',
          pick,
        ),
        const Spacer(),
        IconButton.filled(
          tooltip: 'Settings',
          onPressed: settings,
          icon: const Icon(Icons.settings_rounded, size: 21),
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xcc141a2b),
            foregroundColor: Colors.white,
            side: const BorderSide(color: Color(0xff3a4360)),
            fixedSize: const Size(42, 42),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = progress.current;
    final affordable = carPaints.any(
      (p) => !progress.owned.contains(p.id) && p.price <= progress.coins,
    );
    final controls = _Controls(
      opening: opening,
      ambient: ambient,
      current: current,
      progress: progress,
      play: play,
      choose: pick,
      garage: garage,
      training: () => openGame(0, training: true),
      alert: affordable,
      trained: progress.trained,
    );
    return Scaffold(
      body: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) => hurry(),
        child: LayoutBuilder(
          builder: (context, limits) {
            final wide =
                limits.maxWidth >= limits.maxHeight && limits.maxWidth >= 580;
            return Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: opening,
                  child: _Cover(wide: wide),
                  builder: (context, child) => Transform.scale(
                    scale:
                        1.12 -
                        .12 * Opening.at(opening.value, 0, .8, Curves.easeOut),
                    alignment: const Alignment(0, .2),
                    child: child,
                  ),
                ),
                if (!reduced)
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: CustomPaint(painter: _Siren(ambient)),
                    ),
                  ),
                if (!reduced)
                  IgnorePointer(
                    child: RepaintBoundary(
                      child: FadeTransition(
                        opacity: CurvedAnimation(
                          parent: opening,
                          curve: const Interval(.25, .6),
                        ),
                        child: const _Rain(),
                      ),
                    ),
                  ),
                IgnorePointer(
                  child: CustomPaint(
                    painter: IntroPainter(
                      opening,
                      Offset(wide ? .27 : .5, wide ? .4 : .27),
                    ),
                  ),
                ),
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, area) {
                      final h = area.maxHeight, w = area.maxWidth;
                      final side = wide ? w * .065 : math.min(24.0, w * .06);
                      final width = wide
                          ? math.min(w * .41, 460.0)
                          : math.min(w - side * 2, 460.0);
                      return Align(
                        alignment: wide
                            ? Alignment.centerLeft
                            : Alignment.topCenter,
                        child: Padding(
                          padding: EdgeInsets.symmetric(horizontal: side),
                          child: SizedBox(
                            width: width,
                            child: SingleChildScrollView(
                              physics: const ClampingScrollPhysics(),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(minHeight: h),
                                child: IntrinsicHeight(
                                  child: Column(
                                    children: [
                                      const SizedBox(height: 10),
                                      Rise(
                                        opening,
                                        .72,
                                        .9,
                                        from: const Offset(0, -18),
                                        child: topBar(),
                                      ),
                                      SizedBox(
                                        height: wide ? h * .08 : h * .045,
                                      ),
                                      ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxHeight: h * .19,
                                        ),
                                        child: _Wordmark(opening),
                                      ),
                                      const Spacer(),
                                      SizedBox(height: wide ? 12 : h * .14),
                                      controls,
                                      SizedBox(
                                        height: (wide ? h * .07 : h * .035)
                                            .clamp(12, 40),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  final Animation<double> opening;
  const _Wordmark(this.opening);
  @override
  Widget build(BuildContext context) {
    const shadow = [
      Shadow(color: Color(0x99000000), offset: Offset(0, 5), blurRadius: 15),
    ];
    double at(double begin, double end, [Curve? curve]) =>
        Opening.at(opening.value, begin, end, curve);
    // A word slams in from the side, leaning into the motion.
    Widget slam(Widget child, double begin, double from) => AnimatedBuilder(
      animation: opening,
      child: child,
      builder: (context, child) {
        final t = at(begin, begin + .14, Curves.easeOutBack);
        final lean = at(begin, begin + .1);
        if (t >= 1 && lean >= 1) return child!;
        return Opacity(
          opacity: at(begin, begin + .05),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.translationValues(from * (1 - t), 0, 0)
              ..multiply(Matrix4.skewX(-.45 * (1 - lean) * from.sign)),
            child: child,
          ),
        );
      },
    );
    return Semantics(
      header: true,
      label: 'Night Run',
      excludeSemantics: true,
      child: Shimmer(
        opening,
        .8,
        1,
        child: FittedBox(
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Transform(
                    transform: Matrix4.skewX(-.28),
                    alignment: Alignment.center,
                    child: Row(
                      children: [
                        for (final (i, opacity) in [125, 195, 255].indexed)
                          slam(
                            Container(
                              margin: const EdgeInsets.only(right: 5),
                              color: gold.withAlpha(opacity),
                              width: 10,
                              height: 75,
                            ),
                            .33 + i * .03,
                            -260,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  for (final (word, color, begin, from) in [
                    ('NIGHT', Colors.white, .36, -420.0),
                    ('RUN', gold, .42, 420.0),
                  ])
                    slam(
                      Padding(
                        padding: const EdgeInsets.only(right: 11),
                        child: Text(
                          word,
                          style: display(
                            110,
                            color,
                          ).copyWith(letterSpacing: -2.5, shadows: shadow),
                        ),
                      ),
                      begin,
                      from,
                    ),
                ],
              ),
              const SizedBox(height: 11),
              AnimatedBuilder(
                animation: opening,
                builder: (context, _) {
                  final t = at(.52, .72);
                  return Opacity(
                    opacity: t,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final first in [true, false]) ...[
                          if (!first)
                            Text(
                              'TRAFFIC CONTROL',
                              style: TextStyle(
                                fontSize: 16,
                                letterSpacing: 7.0 + 14 * (1 - t),
                                fontWeight: FontWeight.w800,
                                shadows: shadow,
                              ),
                            ),
                          Container(
                            width: 54 * t,
                            height: 2,
                            margin: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: first
                                    ? [Colors.transparent, gold]
                                    : [gold, Colors.transparent],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  final bool wide;
  const _Cover({required this.wide});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = box.maxWidth, h = box.maxHeight;
      final height = wide ? h : math.min(h * .86, w * 1.64);
      final top = wide ? 0.0 : math.max(0.0, h * .45 - height * .59);
      return Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: 0,
            top: top,
            width: wide ? math.min(w * .62, h * 1.13) : w,
            height: height,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) =>
                  (wide
                          ? const LinearGradient(
                              colors: [
                                Colors.transparent,
                                Colors.white,
                                Colors.white,
                              ],
                              stops: [0, .24, 1],
                            )
                          : LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                if (top > 0)
                                  Colors.transparent
                                else
                                  Colors.white,
                                Colors.white,
                                Colors.white,
                                Colors.transparent,
                              ],
                              stops: const [0, .14, .78, 1],
                            ))
                      .createShader(rect),
              child: Image.asset(
                'assets/night-city.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0, .25),
                excludeFromSemantics: true,
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: wide
                  ? const LinearGradient(
                      colors: [
                        ink,
                        Color(0xf00b0e18),
                        Color(0x100b0e18),
                        Colors.transparent,
                      ],
                      stops: [0, .34, .57, 1],
                    )
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x66030814),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0xd90b0e18),
                        ink,
                      ],
                      stops: [0, .22, .5, .74, 1],
                    ),
            ),
          ),
        ],
      );
    },
  );
}

// A patrol somewhere in the distance: red and blue glows flicker low on
// the screen for a moment in each cycle.
class _Siren extends CustomPainter {
  final Animation<double> clock;
  _Siren(this.clock) : super(repaint: clock);
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value;
    if (t < .55 || t > .8) return;
    final local = (t - .55) / .25;
    final envelope = math.sin(local * math.pi);
    final beat = (local * 8).floor().isEven;
    final at = Offset(
      size.width * (beat ? .12 : .88),
      size.height * .62,
    );
    halo(
      canvas,
      at,
      size.width * .55,
      (beat ? danger : const Color(0xff448bff)).withValues(
        alpha: .16 * envelope,
      ),
    );
  }

  @override
  bool shouldRepaint(_Siren old) => old.clock != clock;
}

class _Rain extends StatefulWidget {
  const _Rain();
  @override
  State<_Rain> createState() => _RainState();
}

class _RainState extends State<_Rain> with SingleTickerProviderStateMixin {
  late final clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();
  @override
  void dispose() {
    clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RainPainter(clock));
}

class _RainPainter extends CustomPainter {
  final Animation<double> clock;
  _RainPainter(this.clock) : super(repaint: clock);
  @override
  void paint(Canvas canvas, Size size) {
    final brush = Paint()..strokeWidth = .8;
    for (var i = 0; i < 86; i++) {
      final y =
          ((i * .38637 + clock.value * (2 + i % 3)) % 1) * (size.height + 40) -
          20;
      final x = (i * .61803 % 1) * (size.width + size.height * .18) - y * .18;
      brush.color = const Color(0xffcfdeff).withAlpha(19 + i % 5 * 7);
      final start = Offset(x, y);
      canvas.drawLine(
        start,
        start + Offset(-.18, 1) * (6 + i % 11).toDouble(),
        brush,
      );
    }
  }

  @override
  bool shouldRepaint(_RainPainter old) => old.clock != clock;
}

class _Controls extends StatelessWidget {
  final Animation<double> opening, ambient;
  final int current;
  final Progress progress;
  final VoidCallback play, choose, garage, training;
  final bool alert, trained;
  const _Controls({
    required this.opening,
    required this.ambient,
    required this.current,
    required this.progress,
    required this.play,
    required this.choose,
    required this.garage,
    required this.training,
    required this.alert,
    required this.trained,
  });
  @override
  Widget build(BuildContext context) {
    final small = MediaQuery.sizeOf(context).height < 680;
    final gap = small ? 10.0 : 14.0;
    final m = missions[current];
    Widget tile(
      String title,
      IconData icon,
      VoidCallback onPressed, {
      bool dot = false,
    }) => Expanded(
      child: SizedBox(
        height: small ? 62 : 74,
        child: OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            backgroundColor: const Color(0xe61c2235),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            side: const BorderSide(color: Color(0xff424c67)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Badge(
                isLabelVisible: dot,
                backgroundColor: mint,
                smallSize: 9,
                child: Icon(icon, size: small ? 22 : 25, color: gold),
              ),
              SizedBox(height: small ? 4 : 6),
              FittedBox(child: Text(title, style: display(small ? 17 : 19))),
            ],
          ),
        ),
      ),
    );
    final stars = progress.stars(current);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Rise(
          opening,
          .66,
          .84,
          child: Container(
            height: small ? 68 : 82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(19),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x30ffbb0e),
                  blurRadius: 26,
                  offset: Offset(0, 6),
                ),
                BoxShadow(color: Color(0xffbb7805), offset: Offset(0, 3)),
              ],
              gradient: const LinearGradient(
                colors: [Color(0xffffdf59), gold, Color(0xffffb81e)],
              ),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(19),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: play,
                splashColor: Colors.white38,
                child: Stack(
                  children: [
                    Positioned(
                      right: -8,
                      top: -12,
                      bottom: -12,
                      child: Transform(
                        transform: Matrix4.skewX(-.32),
                        child: Row(
                          children: [
                            for (var i = 0; i < 3; i++)
                              Container(
                                width: 7,
                                margin: const EdgeInsets.only(left: 6),
                                color: const Color(0x180d0e22),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(painter: _Sheen(ambient)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 16, right: 38),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.play_arrow_rounded,
                            color: ink,
                            size: 40,
                          ),
                          Text('PLAY', style: display(36, ink)),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'LEVEL ${number(current + 1)}',
                                          style: label(
                                            const Color(0xff664607),
                                            10,
                                          ),
                                        ),
                                        if (stars > 0) ...[
                                          const SizedBox(width: 6),
                                          for (int i = 0; i < 3; i++)
                                            Icon(
                                              Icons.star_rounded,
                                              size: 12,
                                              color: i < stars
                                                  ? ink
                                                  : const Color(0x55664607),
                                            ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      m.name.toUpperCase(),
                                      style: display(22, ink),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: gap),
        Rise(
          opening,
          .72,
          .9,
          child: Row(
            children: [
              tile('MISSIONS', Icons.grid_view_rounded, choose),
              SizedBox(width: gap - 2),
              tile('GARAGE', Icons.garage_rounded, garage, dot: alert),
              SizedBox(width: gap - 2),
              tile(
                'TRAINING',
                Icons.school_rounded,
                training,
                dot: !trained,
              ),
            ],
          ),
        ),
        SizedBox(height: small ? 16 : 24),
        Rise(
          opening,
          .78,
          .96,
          child: _Progress(progress),
        ),
      ],
    );
  }
}

// The current district's five missions, and a dot for every district.
class _Progress extends StatelessWidget {
  final Progress progress;
  const _Progress(this.progress);
  @override
  Widget build(BuildContext context) {
    final cleared = progress.cleared;
    final d = districtOf(progress.current);
    final accent = districtAccents[d % districtAccents.length];
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 4,
              height: 12,
              color: accent,
              margin: const EdgeInsets.only(right: 7),
            ),
            Flexible(
              child: Text(
                '${districtName(d)}  ·  $cleared / ${missions.length} CLEARED',
                style: label(cool, 10),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 10),
            for (
              int i = d * perDistrict;
              i < math.min(missions.length, (d + 1) * perDistrict);
              i++
            )
              Container(
                margin: const EdgeInsets.only(left: 3),
                height: 5,
                width: 13,
                decoration: BoxDecoration(
                  color: progress.best(i) != null
                      ? gold
                      : progress.unlocked(i)
                      ? const Color(0xff5a6585)
                      : const Color(0xff2c3347),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        ),
        const SizedBox(height: 9),
        Semantics(
          label: 'District ${d + 1} of $districtCount',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int k = 0; k < districtCount; k++)
                Tooltip(
                  message: districtName(k),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: k == d ? 16 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(3),
                      color: progress.districtCleared(k)
                          ? districtAccents[k % districtAccents.length]
                          : k == d
                          ? accent.withAlpha(150)
                          : const Color(0xff2c3347),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// A band of light glides over the Play button now and then.
class _Sheen extends CustomPainter {
  final Animation<double> clock;
  _Sheen(this.clock) : super(repaint: clock);
  @override
  void paint(Canvas canvas, Size size) {
    final t = clock.value / .22;
    if (t >= 1) return;
    final x = -size.width * .3 + size.width * 1.6 * Curves.easeInOut.transform(t);
    final band = Path()
      ..moveTo(x, 0)
      ..lineTo(x + 46, 0)
      ..lineTo(x + 16, size.height)
      ..lineTo(x - 30, size.height)
      ..close();
    canvas.drawPath(
      band,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withAlpha(0),
            Colors.white.withAlpha(110),
            Colors.white.withAlpha(0),
          ],
        ).createShader(band.getBounds()),
    );
  }

  @override
  bool shouldRepaint(_Sheen old) => old.clock != clock;
}

Future<T?> showPanel<T>(BuildContext context, String title, Widget content) =>
    showModalBottomSheet<T>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xff101523),
      barrierColor: const Color(0xbc050815),
      constraints: const BoxConstraints(maxWidth: 520),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: Color(0xff36405b)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 44,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: Text(title, style: display(34))),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              content,
            ],
          ),
        ),
      ),
    );

Future<int?> chooseLevel(
  BuildContext context,
  Progress progress,
  int current,
) => showPanel<int>(
  context,
  'MISSIONS',
  Builder(
    builder: (sheet) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int d = 0; d < districtCount; d++) ...[
          Padding(
            padding: EdgeInsets.fromLTRB(4, d == 0 ? 0 : 14, 4, 10),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 18,
                  color: districtAccents[d % districtAccents.length],
                ),
                const SizedBox(width: 9),
                Text(
                  '${number(d + 1)}  ${districtName(d)}',
                  style: label(Colors.white, 12),
                ),
                const Spacer(),
                const Icon(Icons.star_rounded, color: gold, size: 16),
                const SizedBox(width: 3),
                Text(
                  '${progress.districtStars(d)} / ${perDistrict * 3}',
                  style: label(cool, 11),
                ),
              ],
            ),
          ),
          if (!progress.unlocked(d * perDistrict))
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xff141a29),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xff262e44)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.lock_rounded, color: cool, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '$perDistrict missions. Escape mission '
                      '${number(d * perDistrict)} to open this district.',
                      style: const TextStyle(color: cool, fontSize: 13),
                    ),
                  ),
                ],
              ),
            )
          else
            for (
              int index = d * perDistrict;
              index < math.min(missions.length, (d + 1) * perDistrict);
              index++
            )
              _LevelRow(
                index: index,
                current: index == current,
                progress: progress,
                pick: () => Navigator.pop(sheet, index),
              ),
        ],
      ],
    ),
  ),
);

// Scrolls the current mission into view when the list opens.
class _Reveal extends StatefulWidget {
  final Widget child;
  const _Reveal({required this.child});
  @override
  State<_Reveal> createState() => _RevealState();
}

class _RevealState extends State<_Reveal> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: .35);
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _LevelRow extends StatelessWidget {
  final int index;
  final bool current;
  final Progress progress;
  final VoidCallback pick;
  const _LevelRow({
    required this.index,
    required this.current,
    required this.progress,
    required this.pick,
  });
  @override
  Widget build(BuildContext context) {
    final m = missions[index];
    final open = progress.unlocked(index);
    final best = progress.best(index);
    final row = Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Opacity(
        opacity: open ? 1 : .55,
        child: Material(
          color: current ? const Color(0xff292837) : panel,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: current ? gold : const Color(0xff30394f),
            ),
          ),
          child: InkWell(
            onTap: open ? pick : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Text(
                    number(index + 1),
                    style: display(24, current ? gold : cool),
                  ),
                  const SizedBox(width: 10),
                  CustomPaint(
                    size: const Size(40, 48),
                    painter: _RoutePreview(m, open),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        open
                            ? Text(
                                m.difficulty.toUpperCase(),
                                style: label(rank(m), 10),
                              )
                            : Text(
                                'Escape mission ${number(index)} to unlock',
                                style: const TextStyle(
                                  color: cool,
                                  fontSize: 12,
                                ),
                              ),
                      ],
                    ),
                  ),
                  if (!open)
                    const Icon(Icons.lock_rounded, color: cool, size: 20)
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Stars(progress.stars(index), size: 15),
                        const SizedBox(height: 3),
                        Text(
                          best == null
                              ? 'Par ${m.par.toStringAsFixed(1)} s'
                              : '${best.toStringAsFixed(1)} s',
                          style: TextStyle(
                            fontSize: 12,
                            color: best == null ? cool : mint,
                          ),
                        ),
                      ],
                    ),
                  if (open)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: cool,
                      size: 20,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return current ? _Reveal(child: row) : row;
  }
}

class _RoutePreview extends CustomPainter {
  final Mission mission;
  final bool open;
  const _RoutePreview(this.mission, this.open);
  @override
  void paint(Canvas canvas, Size size) {
    box(canvas, Offset.zero & size, 7, ink);
    canvas.translate(3, 3);
    canvas.scale(
      (size.width - 6) / board.width,
      (size.height - 6) / board.height,
    );
    final road = stroke(const Color(0xff353f59), 18);
    for (final x in [66.0, 180.0, 294.0]) {
      canvas.drawLine(Offset(x, 0), Offset(x, 468), road);
    }
    for (final y in [100.0, 234.0, 368.0]) {
      canvas.drawLine(Offset(0, y), Offset(360, y), road);
    }
    if (!open) return;
    for (final p in mission.patrols) {
      canvas.drawPath(
        Path()..addPolygon(p.road.nodes, false),
        stroke(danger.withAlpha(120), 12),
      );
    }
    final points = mission.path.nodes;
    canvas.drawPath(Path()..addPolygon(points, false), stroke(gold, 22));
    canvas.drawCircle(points.first, 25, fill(Colors.white));
    canvas.drawCircle(points.last, 26, fill(gold));
  }

  @override
  bool shouldRepaint(_RoutePreview old) =>
      old.mission != mission || old.open != open;
}
