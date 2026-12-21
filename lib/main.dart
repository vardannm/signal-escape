import 'dart:math' as math;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'city.dart';
import 'engine.dart';
import 'traffic.dart';

part 'intro.dart';
part 'mission_controls.dart';
part 'premium_menu.dart';
part 'menu_traffic.dart';
part 'progress.dart';
part 'shop.dart';
part 'tutorial.dart';

const _brandFirst = 'Greenlight';
const _brandSecond = 'Getaway';
const _gameName = '$_brandFirst $_brandSecond';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  await loadMissions();
  runApp(SignalEscape(prefs));
}

// Loads every JSON file in assets/levels. Drop in a file to add a level.
Future<void> loadMissions([AssetBundle? bundle]) async {
  final assets = bundle ?? rootBundle;
  final manifest = await AssetManifest.loadFromAssetBundle(assets);
  final paths = manifest.listAssets().where(
    (p) => p.startsWith('assets/levels/') && p.endsWith('.json'),
  );
  missions = parseLevels({
    for (final p in paths) p: await assets.loadString(p),
  });
}

class SignalEscape extends StatelessWidget {
  final SharedPreferences prefs;
  // Play the opening when the app starts.
  final bool intro;
  const SignalEscape(this.prefs, {this.intro = true, super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: _gameName,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: gold,
        brightness: Brightness.dark,
        surface: panel,
      ),
    ),
    home: MainMenu(prefs, intro: intro),
  );
}

String number(int n) => n.toString().padLeft(2, '0');
TextStyle display(double size, [Color color = Colors.white]) =>
    TextStyle(fontFamily: 'Barlow', height: 1, fontSize: size, color: color);
TextStyle label(Color color, [double size = 11]) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.5,
);
Color rank(Mission m) => switch (m.difficulty) {
  'Easy' => mint,
  'Medium' => gold,
  'Hard' => const Color(0xffff9657),
  'Training' => const Color(0xff7fc4ff),
  'Master' => const Color(0xffc38bff),
  _ => danger,
};

class Stars extends StatelessWidget {
  final int count;
  final double size;
  // Stars pop in one after another.
  final bool animate;
  const Stars(this.count, {this.size = 16, this.animate = false, super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count of 3 stars',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < 3; i++)
          if (animate && i < count)
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: Duration(milliseconds: 420 + i * 260),
              curve: Interval(i * .3, 1, curve: Curves.elasticOut),
              builder: (context, t, child) =>
                  Transform.scale(scale: math.max(0, t), child: child),
              child: Icon(Icons.star_rounded, color: gold, size: size),
            )
          else
            Icon(
              i < count ? Icons.star_rounded : Icons.star_outline_rounded,
              color: i < count ? gold : const Color(0xff4b5573),
              size: size,
            ),
      ],
    ),
  );
}

class Coins extends StatelessWidget {
  final int value;
  final bool plus;
  final double size;
  const Coins(this.value, {this.plus = false, this.size = 16, super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${plus ? "plus " : ""}$value coins',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size + 4,
          height: size + 4,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xffffe98a), gold, Color(0xffd99a0b)],
            ),
          ),
          child: Icon(
            Icons.attach_money_rounded,
            color: const Color(0xff6b4706),
            size: size,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          '${plus ? "+" : ""}$value',
          style: display(size * 1.3, plus ? gold : Colors.white),
        ),
      ],
    ),
  );
}

class GameScreen extends StatefulWidget {
  final SharedPreferences prefs;
  // Training plays the lessons with a coach instead of the missions.
  final bool training;
  final bool startHeist;
  final VoidCallback? onAudioChanged;
  const GameScreen(
    this.prefs, {
    this.training = false,
    this.startHeist = false,
    this.onAudioChanged,
    super.key,
  });
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker ticker;
  late final progress = Progress(widget.prefs);
  bool get training => widget.training;
  List<Mission> get pool =>
      training ? [for (final l in lessons) l.mission] : missions;
  late int level = training ? 0 : progress.current;
  late Run run = Run(widget.startHeist ? pool[level].heist! : pool[level]);
  late bool audio = widget.prefs.getBool('audio') ?? true;
  late final bool vibration = widget.prefs.getBool('vibration') ?? true;
  late final bool reducedMotion = widget.prefs.getBool('reduceMotion') ?? false;
  AudioPlayer? player;
  double time = 0;
  Duration? last;
  // Gadgets the player armed for the next run.
  final armedGadgets = <Gadget>{};
  RunResult? outcome;
  late Mission chase = run.mission;
  int get stage => run.mission.stageIndex;
  bool get heist => chase.pickup != null;
  bool get collecting => run.mission.pickup != null;
  double previousTime = 0;
  int previousChanges = 0, previousPasses = 0;
  double get raceTime => previousTime + run.elapsed;
  int get racePasses => previousPasses + run.closeCalls;

  void beginChase(Mission mission) {
    chase = mission;
    run = Run(mission);
    previousTime = 0;
    previousChanges = 0;
    previousPasses = 0;
    outcome = null;
  }

  void advanceStage() {
    previousTime += run.elapsed;
    previousChanges += run.changes;
    previousPasses += run.closeCalls;
    final next = run.nextStreet(chase.stages[stage]);
    setState(() => run = next);
    if (vibration) HapticFeedback.mediumImpact();
    sound('switch');
  }

  bool get hasHeist => !training && missions[level].heist != null;
  int trainingPrize = 0;
  // The coach's current step in a lesson.
  int step = 0;
  Lesson get lesson => lessons[level];
  Coach? get coach =>
      training && step < lesson.steps.length ? lesson.steps[step] : null;
  // A coach step without a goal holds the action until it is read.
  bool readingGuide = false;
  bool get holding => coach != null && coach!.done == null;
  CarPaint get paint => progress.paint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ticker = createTicker(frame)..start();
  }

  void frame(Duration current) {
    final dt = math.min(.1, (current - (last ?? current)).inMicroseconds / 1e6);
    last = current;
    if (readingGuide || run.phase != Phase.ready && run.phase != Phase.driving)
      return;
    if (!reducedMotion && !MediaQuery.disableAnimationsOf(context)) {
      time += dt;
    } else if (run.phase == Phase.ready && !training) {
      return;
    }
    final before = run.phase;
    final wasInRange = run.canGrab;
    final offered = run.encounter?.actionable ?? false;
    if (!holding) run.tick(dt);
    if (vibration && !offered && run.encounter?.actionable == true) {
      HapticFeedback.lightImpact();
    }
    if (vibration && !wasInRange && run.canGrab)
      HapticFeedback.selectionClick();
    coachCheck();
    if (before != run.phase) {
      if (run.phase == Phase.won) {
        if (stage < chase.stages.length) {
          advanceStage();
          return;
        }
        if (training) {
          if (level == lessons.length - 1) {
            trainingPrize = progress.finishTraining();
          }
        } else {
          outcome = progress.escape(
            level,
            raceTime,
            heist: heist,
            closeCalls: racePasses,
          );
        }
        if (vibration) HapticFeedback.mediumImpact();
        sound('escape');
      } else {
        if (vibration) HapticFeedback.heavyImpact();
        sound('busted');
      }
    }
    setState(() {});
  }

  // Moves the coach on once the player has done what it asked.
  void coachCheck() {
    while (coach?.done?.call(run) ?? false) {
      step++;
      if (vibration) HapticFeedback.selectionClick();
    }
  }

  void gotIt() {
    setState(() => step++);
    coachCheck();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && run.phase == Phase.driving) {
      pause();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    player?.dispose();
    super.dispose();
  }

  Future<void> sound(String name) async {
    if (!audio) return;
    try {
      player ??= AudioPlayer();
      await player!.play(AssetSource('$name.wav'));
    } catch (e) {
      debugPrint('Audio unavailable: $e');
    }
  }

  void grab() {
    if (!run.grab()) return;
    if (vibration) HapticFeedback.mediumImpact();
    sound('switch');
    setState(() {});
  }

  void restart() => select(level, sideJob: heist);

  void select(int i, {bool sideJob = false}) {
    setState(() {
      level = i;
      beginChase(sideJob ? pool[i].heist! : pool[i]);
      outcome = null;
      step = 0;
      armedGadgets.clear();
    });
    if (!training) progress.current = i;
  }

  void activateObstacle() {
    if (run.encounter?.activate() != true) return;
    if (vibration) HapticFeedback.mediumImpact();
    sound('switch');
    setState(() {});
  }

  void toggle(int i) {
    if (run.switchesLeft == 0 || run.signals[i].cooldown > 0) return;
    setState(() => run.toggle(i));
    if (vibration) HapticFeedback.selectionClick();
    sound('switch');
  }

  void start() {
    if (run.phase == Phase.ready) {
      if (armedGadgets.contains(overtime) && progress.use(overtime))
        run.bonus = overtimeSeconds;
      if (armedGadgets.contains(jammer) && progress.use(jammer))
        run.radar = jammedRadar;
      if (stage == 0)
        run.slowMotion = armedGadgets.contains(focus) && progress.use(focus);
      armedGadgets.clear();
      sound('go');
    }
    setState(() => run.phase = Phase.driving);
  }

  void pause() => setState(() => run.phase = Phase.paused);
  void levels() async {
    if (run.phase == Phase.driving) pause();
    final chosen = await chooseLevel(context, progress, level);
    if (chosen != null && mounted) select(chosen.index, sideJob: chosen.heist);
  }

  Future<void> garage() async {
    await openGarage(context, progress);
    if (mounted) setState(() {});
  }

  // After the last lesson, go straight to the first mission.
  void toMissions() => Navigator.of(context).pushReplacement(
    PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (_, animation, secondary) =>
          GameScreen(widget.prefs, onAudioChanged: widget.onAudioChanged),
      transitionsBuilder: (_, animation, secondary, child) =>
          FadeTransition(opacity: animation, child: child),
    ),
  );

  Widget icon(IconData data, String name, VoidCallback action) =>
      IconButton.filled(
        tooltip: name,
        onPressed: action,
        icon: Icon(data, size: 22),
        style: IconButton.styleFrom(
          backgroundColor: panel,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
          fixedSize: const Size(44, 44),
        ),
      );
  bool get isGrid => !training && districtOf(level) == 9;
  Color get accent =>
      districtAccents[districtOf(level) % districtAccents.length];

  Future<void> roadGuide(Encounter event) async {
    readingGuide = true;
    try {
      await showPanel<void>(
        context,
        districtName(districtOf(level)),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(event.icon, color: accent),
                const SizedBox(width: 8),
                Text(
                  event.kind.title.toUpperCase(),
                  style: display(24, accent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              event.guide,
              style: const TextStyle(fontSize: 16, height: 1.35),
            ),
            const SizedBox(height: 18),
            Text(run.mission.name.toUpperCase(), style: label(gold)),
            const SizedBox(height: 8),
            Text(
              run.mission.tip,
              style: const TextStyle(fontSize: 15, color: cool, height: 1.35),
            ),
          ],
        ),
      );
    } finally {
      readingGuide = false;
      last = null;
    }
  }

  Widget header() => Row(
    children: [
      icon(Icons.home_rounded, 'Main menu', () {
        if (run.phase == Phase.driving) {
          pause();
        } else {
          Navigator.pop(context);
        }
      }),
      const SizedBox(width: 12),
      if (run.encounter case final event?)
        Expanded(
          child: Semantics(
            button: true,
            hint: 'Learn how this obstacle works',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => roadGuide(event),
              child: SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          districtName(districtOf(level)),
                          style: display(25, accent),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(event.icon, size: 15, color: accent),
                            const SizedBox(width: 5),
                            Text(
                              event.kind.title,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.info_outline_rounded,
                              size: 14,
                              color: cool,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        )
      else ...[
        Transform(
          transform: Matrix4.skewX(-.33),
          child: Row(
            children: [
              for (int i = 0; i < 3; i++)
                Container(
                  width: 5,
                  height: 23,
                  margin: const EdgeInsets.only(right: 3),
                  color: gold.withAlpha(95 + i * 80),
                ),
            ],
          ),
        ),
        const SizedBox(width: 3),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              child: Row(
                children: [
                  Text('${_brandFirst.toUpperCase()} ', style: display(30)),
                  Text(_brandSecond.toUpperCase(), style: display(30, gold)),
                ],
              ),
            ),
          ),
        ),
      ],
      const SizedBox(width: 6),
      icon(
        audio ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        audio ? 'Mute' : 'Enable sound',
        () {
          setState(() => audio = !audio);
          widget.prefs.setBool('audio', audio);
          widget.onAudioChanged?.call();
          if (audio) {
            sound('switch');
          } else {
            player?.stop();
          }
        },
      ),
      const SizedBox(width: 8),
      if (training)
        icon(Icons.skip_next_rounded, 'Skip training', () {
          widget.prefs.setBool('offered', true);
          Navigator.pop(context);
        })
      else
        icon(Icons.grid_view_rounded, 'Missions', levels),
    ],
  );
  Widget info() {
    final m = run.mission;
    return Row(
      children: [
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                child: Row(
                  children: [
                    Text(
                      training
                          ? 'LESSON ${level + 1} / ${lessons.length}'
                          : heist
                          ? 'HEIST ${number(districtOf(level) + 1)}'
                          : 'MISSION ${number(level + 1)}',
                      style: label(gold),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: cool,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      training ? 'TRAINING' : m.difficulty.toUpperCase(),
                      style: label(rank(m)),
                    ),
                    if (chase.stages.isNotEmpty) ...[
                      const SizedBox(width: 10),
                      Text(
                        'STAGE ${stage + 1}/${1 + chase.stages.length}',
                        style: label(accent),
                      ),
                    ],
                    if (!training && !heist && progress.stars(level) > 0) ...[
                      const SizedBox(width: 10),
                      Stars(progress.stars(level), size: 14),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 4),
              FittedBox(child: Text(m.name.toUpperCase(), style: display(36))),
            ],
          ),
        ),
        if (run.bonus > 0 || run.radar < Run.detection || run.slowMotion)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              children: [
                if (run.slowMotion) Icon(focus.icon, color: gold, size: 18),
                if (run.bonus > 0) Icon(overtime.icon, color: gold, size: 18),
                if (run.radar < Run.detection)
                  Icon(jammer.icon, color: gold, size: 18),
              ],
            ),
          ),
        Icon(
          Icons.timer_outlined,
          color: run.remaining <= 5 ? danger : cool,
          size: 21,
        ),
        const SizedBox(width: 6),
        Text(
          '00:${number(run.remaining.ceil())}',
          style: display(29, run.remaining <= 5 ? danger : Colors.white),
        ),
      ],
    );
  }

  Offset? get aim => switch (coach?.aim) {
    Aim.signal => run.signals.first.at,
    Aim.patrol => run.cops.first.at,
    Aim.goal => run.player.road.nodes.last,
    Aim.car => run.player.at,
    _ => null,
  };

  Widget map() {
    return AspectRatio(
      aspectRatio: 360 / 468,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: LayoutBuilder(
          builder: (context, limits) => Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: District(training ? 0 : level, run.mission),
                ),
              ),
              if (isGrid)
                CustomPaint(painter: RiverTraffic(level, run.mission, time)),
              CustomPaint(
                painter: OverlayMap(
                  run,
                  time,
                  paint.body,
                  paint.trim,
                  progress.kit,
                ),
              ),
              if (aim case final Offset at)
                IgnorePointer(child: CustomPaint(painter: CoachRing(at, time))),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: const Color(0xff424a61),
                    width: 1.2,
                  ),
                ),
              ),
              for (final (i, signal) in run.signals.indexed)
                Positioned(
                  left: signal.at.dx / 360 * limits.maxWidth - 29,
                  top: signal.at.dy / 468 * limits.maxHeight - 29,
                  child: Semantics(
                    button: true,
                    label:
                        'Signal ${i + 1}, ${signal.vertical ? "vertical" : "horizontal"} green'
                        '${signal.cooldown > 0 ? ", recharging" : ""}'
                        '${run.encounter?.spec.control == i ? ", firewall control" : ""}'
                        '${signal.linked ? ", linked" : ""}'
                        '${signal.duration == null ? "" : ", resets after ${signal.duration!.toInt()} seconds"}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: signal.cooldown > 0 ? null : () => toggle(i),
                      child: const SizedBox.square(dimension: 58),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget button(
    String title,
    IconData symbol,
    VoidCallback action, {
    bool glow = false,
  }) {
    final body = SizedBox(
      height: 56,
      width: double.infinity,
      child: FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: FittedBox(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(symbol, size: 26),
              const SizedBox(width: 6),
              Text(title, style: display(23, ink)),
            ],
          ),
        ),
      ),
    );
    if (!glow) return body;
    final pulse = .5 + .5 * math.sin(time * 5);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: gold.withValues(alpha: .25 + .35 * pulse),
            blurRadius: 10 + 14 * pulse,
            spreadRadius: 1 + 3 * pulse,
          ),
        ],
      ),
      child: body,
    );
  }

  // A gadget switch beside Start Run, with the number in stock.
  Widget gadget(Gadget g) {
    final armed = armedGadgets.contains(g);
    final stock = progress.stock(g);
    return Padding(
      padding: const EdgeInsets.only(left: 6),
      child: Badge(
        label: Text('$stock'),
        backgroundColor: armed ? mint : const Color(0xff3a4360),
        textColor: armed ? ink : Colors.white,
        child: IconButton.filled(
          tooltip: stock == 0
              ? '${g.name}: buy in the Garage'
              : armed
              ? '${g.name} armed'
              : 'Arm ${g.name}',
          onPressed: stock == 0
              ? garage
              : () {
                  if (vibration) HapticFeedback.selectionClick();
                  setState(() {
                    if (!armedGadgets.remove(g)) armedGadgets.add(g);
                  });
                },
          icon: Icon(g.icon, size: 22),
          style: IconButton.styleFrom(
            backgroundColor: armed ? gold : panel,
            foregroundColor: armed ? ink : (stock == 0 ? cool : Colors.white),
            side: BorderSide(color: armed ? gold : const Color(0xff3a4360)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            fixedSize: const Size(44, 56),
          ),
        ),
      ),
    );
  }

  Widget coachCard(Coach c) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
    decoration: BoxDecoration(
      color: const Color(0xff1d2134),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: gold.withAlpha(150)),
      boxShadow: const [BoxShadow(color: Color(0x33ffd037), blurRadius: 18)],
    ),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(color: gold, shape: BoxShape.circle),
          child: const Icon(Icons.support_agent_rounded, color: ink, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.centerLeft,
              children: [...previous, ?current],
            ),
            child: Text(
              c.text,
              key: ValueKey(c.text),
              style: const TextStyle(
                fontSize: 14.5,
                height: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  String get drivingHint {
    if (run.canGrab) return 'Tap GRAB before you leave the cyan zone!';
    if (run.encounter?.liveTip case final message?) return message;
    if (showCloseCall)
      return 'Close call! +$closeCallPrize coins if you escape.';
    if (collecting && !run.carrying) {
      return 'Tap GRAB in the cyan zone. Taking the diamond expands police radar.';
    }
    if (run.switchesLeft == 0 && run.player.stopped)
      return 'Out of switches. Restart to try a different sequence.';
    if (run.player.stopped)
      return 'Waiting at red. Tap the signal when the patrol clears.';
    if (collecting) return 'Radar expanded! Get the diamond to B.';
    if (run.mission.linked.isNotEmpty) {
      return run.mission.timers.isNotEmpty
          ? 'Purple lights turn together. Blue resets in 3s.'
          : 'Tap either purple signal to switch both at once.';
    }
    if (run.mission.timers.isNotEmpty)
      return 'Blue resets when the countdown ring runs out.';
    return 'Stay clear of the red circles. Follow the gold route to B.';
  }

  bool get showCloseCall => !training && run.elapsed - run.lastPass < 1.3;

  Widget controls() {
    final ready = run.phase == Phase.ready;
    final hint = ready && stage > 0 && heist && stage == 1
        ? 'Diamond delivered. Finish the getaway within the switch limit.'
        : ready
        ? run.mission.tip
        : drivingHint;
    final c = coach;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (stage > 0)
          Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                Icon(Icons.swap_calls_rounded, color: accent, size: 20),
                const SizedBox(width: 6),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${run.switchesLeft} SWITCHES LEFT',
                      style: label(run.switchesLeft == 0 ? danger : accent, 12),
                    ),
                  ),
                ),
                Text('${raceTime.toStringAsFixed(1)} s', style: display(21)),
              ],
            ),
          )
        else if (hasHeist)
          _RouteBar(
            run: run,
            completed: progress.heistCleared(level),
            heistBest: progress.heistBest(level),
            choose: (sideJob) {
              if (vibration) HapticFeedback.selectionClick();
              setState(() {
                beginChase(sideJob ? pool[level].heist! : pool[level]);
                outcome = null;
              });
            },
            grab: grab,
          ),
        if (c != null)
          coachCard(c)
        else if (run.encounter?.actionable == true)
          _RoadAction(run.encounter!, accent, activateObstacle)
        else
          SizedBox(
            height: 56,
            child: Row(
              children: [
                Icon(
                  run.canGrab
                      ? Icons.diamond_rounded
                      : showCloseCall
                      ? Icons.local_fire_department_rounded
                      : ready
                      ? Icons.touch_app_outlined
                      : Icons.radar_rounded,
                  size: 23,
                  color: run.canGrab ? diamond : gold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hint,
                    style: const TextStyle(
                      color: Color(0xffd2d8e9),
                      fontSize: 14,
                      height: 1.25,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (holding)
          button('GOT IT', Icons.check_rounded, gotIt, glow: true)
        else if (ready)
          Row(
            children: [
              Expanded(
                child: button(
                  stage == 0 ? 'START RUN' : 'DRIVE STAGE ${stage + 1}',
                  Icons.play_arrow_rounded,
                  start,
                  glow: c?.aim == Aim.start,
                ),
              ),
              if (stage > 0) ...[
                const SizedBox(width: 10),
                icon(Icons.undo_rounded, 'Reset signals', () {
                  setState(() => run = run.nextStreet(run.mission));
                }),
              ],
              if (!training && stage == 0)
                for (final g in gadgets) gadget(g),
            ],
          )
        else
          Row(
            children: [
              Expanded(child: button('PAUSE', Icons.pause_rounded, pause)),
              const SizedBox(width: 12),
              icon(Icons.refresh_rounded, 'Restart', restart),
            ],
          ),
      ],
    );
  }

  String resultDetail(bool last) {
    if (run.phase == Phase.paused) {
      if (collecting && !run.carrying)
        return 'Grab the diamond in the cyan zone and carry it to B.';
      return 'Your run is on hold.';
    }
    if (training) {
      if (run.phase != Phase.won) return lesson.retry;
      return last
          ? 'You know the streets now. Escape faster for up to three stars, and spend your coins in the Garage.'
          : 'Nicely done. On to the next lesson.';
    }
    if (run.phase == Phase.puncture)
      return 'Tap DISARM when the spike strip is in range, before your car reaches it.';
    if (run.phase == Phase.timeout && run.encounter?.scannedAt != null)
      return 'The red scan cost you 2 seconds. Time your approach to cross on green.';
    if (run.phase == Phase.missed)
      return 'Tap GRAB while your car is inside the cyan strip around the diamond.';
    if (run.phase == Phase.timeout && run.switchesLeft == 0)
      return 'Out of switches. Save a tap for the last crossing.';
    if (run.phase == Phase.timeout)
      return 'Open the next signal sooner to beat the clock.';
    if (run.phase == Phase.caught) {
      return run.carrying
          ? 'Taking the diamond expands police radar. Leave more room after the pickup.'
          : 'Your car entered a patrol’s red circle. Try letting it pass first.';
    }
    final best = heist ? progress.heistBest(level) : progress.best(level);
    final o = outcome!;
    return [
      '${raceTime.toStringAsFixed(1)} s   •   ${previousChanges + run.changes} ${previousChanges + run.changes == 1 ? "switch" : "switches"}',
      o.record
          ? 'New personal best!'
          : 'Best time  ${best!.toStringAsFixed(1)} s',
      if (o.firstHeist) 'First heist bonus  +$heistPrize',
      if (racePasses > 0) 'Close calls  $racePasses × $closeCallPrize coins',
      if (!heist && o.stars < 3)
        'Escape in ${chase.totalPar.toStringAsFixed(1)} s for three stars.',
    ].join('\n');
  }

  Widget result() {
    final paused = run.phase == Phase.paused,
        won = run.phase == Phase.won,
        last = level == pool.length - 1,
        districtEnd = !training && (level + 1) % perDistrict == 0;
    final color = paused
        ? gold
        : won
        ? (heist ? diamond : mint)
        : danger;
    final title = paused
        ? 'PAUSED'
        : won
        ? heist
              ? 'HEIST COMPLETE'
              : training
              ? (last ? 'TRAINING DONE' : 'LESSON CLEAR')
              : last
              ? 'CITY CLEARED'
              : districtEnd
              ? 'DISTRICT CLEAR'
              : 'ESCAPED'
        : run.phase == Phase.puncture
        ? 'FLAT TIRES'
        : run.phase == Phase.missed
        ? 'MISSED PICKUP'
        : run.phase == Phase.timeout
        ? 'TIME’S UP'
        : 'SPOTTED';
    final o = outcome;
    final detail = resultDetail(last);
    final next = training
        ? (last ? 'PLAY MISSIONS' : 'NEXT LESSON')
        : districtEnd
        ? 'NEXT DISTRICT'
        : 'NEXT MISSION';
    return Positioned.fill(
      child: ColoredBox(
        color: const Color(0xb0090b14),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: .9, end: 1),
              duration: Duration(milliseconds: reducedMotion ? 0 : 320),
              curve: Curves.easeOutBack,
              builder: (context, t, child) =>
                  Transform.scale(scale: t, child: child),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 340),
                decoration: BoxDecoration(
                  color: panel,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: const Color(0xff38415a)),
                ),
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (won && heist)
                      const Icon(
                        Icons.diamond_rounded,
                        color: diamond,
                        size: 46,
                      )
                    else if (won && !training && o != null)
                      Stars(o.stars, size: 46, animate: !reducedMotion)
                    else
                      Icon(
                        paused
                            ? Icons.pause_circle_outline
                            : won
                            ? (training
                                  ? Icons.school_rounded
                                  : Icons.flag_rounded)
                            : Icons.warning_amber_rounded,
                        color: color,
                        size: 44,
                      ),
                    const SizedBox(height: 16),
                    Text(
                      training
                          ? 'LESSON ${level + 1}'
                          : heist
                          ? 'HEIST ${number(districtOf(level) + 1)}'
                          : 'MISSION ${number(level + 1)}',
                      style: label(cool),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(child: Text(title, style: display(41, color))),
                    const SizedBox(height: 14),
                    Text(
                      detail,
                      textAlign: TextAlign.center,
                      style: const TextStyle(height: 1.5, fontSize: 16),
                    ),
                    if (won && (o != null || trainingPrize > 0)) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xff262b3f),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Coins(
                          o?.prize ?? trainingPrize,
                          plus: true,
                          size: 15,
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    if (paused)
                      button('RESUME', Icons.play_arrow_rounded, start)
                    else if (won && heist)
                      button(
                        'PLAY ESCAPE',
                        Icons.route_rounded,
                        () => select(level),
                      )
                    else if (won && training && last)
                      button(next, Icons.arrow_forward_rounded, toMissions)
                    else if (won && !last)
                      button(
                        next,
                        Icons.arrow_forward_rounded,
                        () => select(level + 1),
                      )
                    else if (won)
                      button('MISSIONS', Icons.grid_view, levels)
                    else
                      button('RETRY', Icons.replay_rounded, restart),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        if ((paused || won) && !(training && won))
                          TextButton(
                            onPressed: restart,
                            child: const Text('Restart'),
                          ),
                        if (!training && (!won || !last))
                          TextButton(
                            onPressed: levels,
                            child: const Text('Missions'),
                          ),
                        if (won && !training)
                          TextButton(
                            onPressed: garage,
                            child: const Text('Garage'),
                          ),
                        TextButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.home_rounded, size: 18),
                          label: const Text('Main menu'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = run.phase == Phase.ready || run.phase == Phase.driving;
    return PopScope(
      canPop: run.phase != Phase.driving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          pause();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 530),
              child: Stack(
                children: [
                  ExcludeSemantics(
                    excluding: !active,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
                      child: LayoutBuilder(
                        builder: (context, limits) {
                          final space = limits.maxHeight < 640 ? 6.0 : 14.0;
                          return Column(
                            children: [
                              header(),
                              SizedBox(height: space),
                              info(),
                              SizedBox(height: space),
                              Expanded(child: Center(child: map())),
                              if (limits.maxHeight - limits.maxWidth * 1.3 >
                                      285 &&
                                  coach == null &&
                                  !hasHeist)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      for (final (symbol, color, name) in [
                                        (
                                          Icons.directions_car_rounded,
                                          paint.body,
                                          'You',
                                        ),
                                        (Icons.radar_rounded, danger, 'Patrol'),
                                        (
                                          Icons.swap_horiz_rounded,
                                          mint,
                                          'Green lane',
                                        ),
                                      ])
                                        Row(
                                          children: [
                                            Icon(
                                              symbol,
                                              color: color,
                                              size: 19,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              name,
                                              style: const TextStyle(
                                                color: cool,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                                )
                              else
                                SizedBox(height: space),
                              controls(),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  if (!active) result(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
