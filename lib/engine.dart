import 'dart:math' as math;
import 'dart:ui';

enum Phase { ready, driving, paused, caught, timeout, won }

class Signal {
  final Offset at;
  bool vertical;
  Signal(this.at, this.vertical);
}

class RouteLine {
  final List<Offset> nodes;
  final double speed;
  RouteLine(this.nodes, this.speed);
  late final double length = [
    for (var i = 1; i < nodes.length; i++) (nodes[i] - nodes[i - 1]).distance,
  ].reduce((a, b) => a + b);

  ({Offset at, Offset heading}) sample(double distance) {
    for (int i = 1; i < nodes.length; i++) {
      final delta = nodes[i] - nodes[i - 1];
      final length = delta.distance;
      if (distance < length || i == nodes.length - 1) {
        final direction = delta / length;
        return (at: nodes[i - 1] + direction * distance, heading: direction);
      }
      distance -= length;
    }
    throw StateError('Empty route');
  }
}

class Vehicle {
  final RouteLine road;
  final bool cop;
  double distance;
  bool stopped = false;
  Vehicle(this.road, [this.distance = 0, this.cop = false]);
  Offset get at => road.sample(distance).at;
  Offset get heading => road.sample(distance).heading;

  void advance(double dt, List<Signal> signals) {
    final sample = road.sample(distance);
    double move = road.speed * dt;
    final gap = cop ? 32.0 : 51.0;
    for (final light in signals) {
      if (light.vertical == (sample.heading.dx == 0)) continue;
      final delta = light.at - sample.at;
      final ahead = delta.dx * sample.heading.dx + delta.dy * sample.heading.dy;
      if ((delta - sample.heading * ahead).distance > .01 ||
          ahead < gap - .00001)
        continue;
      move = math.min(move, math.max(0, ahead - gap));
    }
    stopped = move < .000001;
    distance += move;
    if (distance >= road.length) {
      distance = cop ? distance - road.length : road.length;
    }
  }
}

class Mission {
  final String name, difficulty, tip;
  final int seconds;
  final RouteLine path;
  final Map<Offset, bool> lights;
  final List<({RouteLine road, double start})> patrols;
  // Escape within par seconds for three stars. The solver in
  // .tools/bfs_test.dart finds the fastest escape; par adds a little slack.
  final double par;
  Mission(
    this.name,
    this.difficulty,
    this.seconds,
    this.tip,
    this.path,
    this.lights,
    this.patrols, {
    required this.par,
  });

  // Three stars at par, two stars halfway between par and the clock.
  int stars(double? time) => time == null
      ? 0
      : time <= par + .0001
      ? 3
      : time <= (par + seconds) / 2
      ? 2
      : 1;
}

// Missions are grouped into districts of five, each with its own look.
const districts = ['DOWNTOWN', 'HARBOR', 'NEON HEIGHTS'];
const perDistrict = 5;
int districtOf(int level) => level ~/ perDistrict;

({RouteLine road, double start}) patrol(
  Offset start,
  Offset end,
  double speed,
  double travelled,
) => (road: RouteLine([start, end], speed), start: travelled);

// A patrol that turns at one or more crossings before leaving the map.
({RouteLine road, double start}) turning(
  List<Offset> nodes,
  double speed,
  double travelled,
) => (road: RouteLine(nodes, speed), start: travelled);
const a = Offset(66, 100),
    b = Offset(180, 100),
    c = Offset(294, 100),
    d = Offset(66, 234),
    e = Offset(180, 234),
    f = Offset(294, 234),
    g = Offset(66, 368),
    h = Offset(180, 368),
    j = Offset(294, 368);
final missions = [
  Mission(
    'First Shift',
    'Easy',
    23,
    'Let the patrol pass, then tap the signal to open your lane.',
    RouteLine([const Offset(66, 432), d, f, const Offset(294, 36)], 40),
    {e: true},
    [patrol(const Offset(180, -18), const Offset(180, 486), 28, 96)],
    par: 17.0,
  ),
  Mission(
    'Cross Traffic',
    'Easy',
    24,
    'Watch the red circles. Wait outside them until the road clears.',
    RouteLine([const Offset(294, 432), c, const Offset(30, 100)], 43),
    {f: false, b: true},
    [
      patrol(const Offset(-18, 234), const Offset(378, 234), 44, 66),
      patrol(const Offset(180, 486), const Offset(180, -18), 32, 32),
    ],
    par: 18.0,
  ),
  Mission(
    'Double Take',
    'Medium',
    25,
    'The same patrol can come back. Check both crossings.',
    RouteLine([const Offset(28, 368), j, c, const Offset(28, 100)], 48),
    {h: true, f: false, b: false},
    [
      patrol(const Offset(180, 486), const Offset(180, -18), 42, 33),
      patrol(const Offset(-18, 234), const Offset(378, 234), 38, 54),
    ],
    par: 18.5,
  ),
  Mission(
    'Rush Hour',
    'Hard',
    23,
    'Release the middle patrol early so it clears your path.',
    RouteLine([const Offset(66, 432), d, f, c, const Offset(28, 100)], 49),
    {g: false, e: false, f: true, b: false},
    [
      patrol(const Offset(378, 368), const Offset(-18, 368), 58, 90),
      patrol(const Offset(180, 486), const Offset(180, -18), 44, 38),
      patrol(const Offset(378, 100), const Offset(-18, 100), 55, 78),
    ],
    par: 18.5,
  ),
  Mission(
    'Last Exit',
    'Expert',
    26,
    'Keep the patrols moving. A cruiser waiting at red can still spot you.',
    RouteLine([const Offset(28, 368), j, f, d, a, const Offset(332, 100)], 54),
    {h: false, j: true, e: false, d: true, b: false},
    [
      patrol(const Offset(180, 486), const Offset(180, -18), 43, 46),
      patrol(const Offset(294, 486), const Offset(294, -18), 49, 45),
      patrol(const Offset(66, -18), const Offset(66, 486), 47, 45),
    ],
    par: 21.0,
  ),
  // Harbor. Missions from here on were found by .tools/gen_test.dart and
  // checked with .tools/bfs_test.dart: each needs switching, and every tap of
  // the reference solution still works a quarter second early or late.
  Mission(
    'Harbor Lights',
    'Medium',
    22,
    'A patrol drives the bottom road the same way you do. Stay well behind it.',
    RouteLine([const Offset(294, 36), j, h, const Offset(180, 36)], 50),
    {f: false, e: true, b: true},
    [
      patrol(const Offset(-18, 100), const Offset(378, 100), 35, 159),
      patrol(const Offset(378, 368), const Offset(-18, 368), 50, 331),
    ],
    par: 17.0,
  ),
  Mission(
    'Dock Gate',
    'Medium',
    22,
    'One patrol turns up your street at the middle crossing. Do not meet it there.',
    RouteLine([const Offset(28, 368), h, b, c, const Offset(294, 432)], 54),
    {c: false, g: true, f: false},
    [
      patrol(const Offset(294, -18), const Offset(294, 486), 44, 57),
      turning([const Offset(-18, 234), e, const Offset(180, -18)], 30, 369),
    ],
    par: 17.5,
  ),
  Mission(
    'Cargo Run',
    'Medium',
    24,
    'You share the east street with a patrol heading your way. Keep your distance.',
    RouteLine([const Offset(66, 432), g, j, c, const Offset(28, 100)], 46),
    {h: true, j: false, a: true, b: false},
    [
      patrol(const Offset(-18, 234), const Offset(378, 234), 50, 94),
      patrol(const Offset(294, 486), const Offset(294, -18), 45, 456),
    ],
    par: 19.5,
  ),
  Mission(
    'Tide Turn',
    'Hard',
    17,
    'A patrol swings off the west street and across your path. Watch where it turns.',
    RouteLine([const Offset(180, 432), b, const Offset(332, 100)], 44),
    {c: false, e: true},
    [
      patrol(const Offset(294, -18), const Offset(294, 486), 52, 315),
      turning([const Offset(66, 486), d, const Offset(378, 234)], 54, 264),
    ],
    par: 12.5,
  ),
  Mission(
    'Pier Pressure',
    'Hard',
    20,
    'Two patrols run the bottom road in convoy. Hold them before you cross.',
    RouteLine([const Offset(28, 100), c, const Offset(294, 432)], 44),
    {a: true, j: true, b: true, f: false},
    [
      patrol(const Offset(-18, 368), const Offset(378, 368), 33, 12),
      patrol(const Offset(-18, 368), const Offset(378, 368), 37, 44),
      turning([const Offset(180, -18), e, const Offset(378, 234)], 50, 211),
    ],
    par: 15.0,
  ),
  // Neon Heights.
  Mission(
    'Neon Alley',
    'Hard',
    17,
    'A patrol takes the same corner you do. Never be side by side.',
    RouteLine([const Offset(332, 368), j, f, e, const Offset(180, 36)], 44),
    {b: true, e: true, j: true},
    [
      turning([const Offset(378, 368), j, const Offset(294, -18)], 37, 286),
      patrol(const Offset(378, 100), const Offset(-18, 100), 33, 371),
      patrol(const Offset(378, 368), const Offset(-18, 368), 51, 321),
    ],
    par: 12.5,
  ),
  Mission(
    'Skyline Shuffle',
    'Hard',
    21,
    'Three patrols on three roads. Switch early and keep rolling.',
    RouteLine([const Offset(294, 432), c, b, e, const Offset(28, 234)], 49),
    {d: false, f: false, j: true, e: false},
    [
      patrol(const Offset(-18, 234), const Offset(378, 234), 48, 317),
      patrol(const Offset(66, -18), const Offset(66, 486), 51, 76),
      patrol(const Offset(378, 368), const Offset(-18, 368), 52, 343),
    ],
    par: 16.5,
  ),
  Mission(
    'Midnight Convoy',
    'Expert',
    20,
    'Two patrols climb the street you finish on, at different speeds. Watch both.',
    RouteLine([const Offset(332, 100), b, e, d, const Offset(66, 36)], 43),
    {b: true, d: false, a: false, c: false},
    [
      patrol(const Offset(66, 486), const Offset(66, -18), 30, 116),
      patrol(const Offset(66, 486), const Offset(66, -18), 51, 498),
      patrol(const Offset(378, 234), const Offset(-18, 234), 38, 277),
    ],
    par: 15.5,
  ),
  Mission(
    'Blackout',
    'Expert',
    15,
    'Four patrols and a short clock. Set your first signals before you start.',
    RouteLine([const Offset(294, 36), f, e, const Offset(180, 432)], 54),
    {c: false, h: true, f: false, e: true},
    [
      patrol(const Offset(294, -18), const Offset(294, 486), 49, 257),
      patrol(const Offset(-18, 368), const Offset(378, 368), 55, 160),
      patrol(const Offset(-18, 234), const Offset(378, 234), 33, 297),
      patrol(const Offset(-18, 100), const Offset(378, 100), 34, 96),
    ],
    par: 11.0,
  ),
  Mission(
    'Vanishing Point',
    'Expert',
    24,
    'The last run. Every street is watched, so plan the whole route first.',
    RouteLine([const Offset(66, 432), a, b, const Offset(180, 432)], 44),
    {a: true, d: false, b: true, e: false},
    [
      patrol(const Offset(378, 368), const Offset(-18, 368), 48, 100),
      turning([const Offset(-18, 368), j, const Offset(294, -18)], 46, 482),
      patrol(const Offset(-18, 368), const Offset(378, 368), 55, 256),
      patrol(const Offset(-18, 100), const Offset(378, 100), 44, 242),
    ],
    par: 19.0,
  ),
];

class Run {
  final Mission mission;
  Phase phase = Phase.ready;
  late final player = Vehicle(mission.path);
  late final cops = [
    for (final p in mission.patrols) Vehicle(p.road, p.start, true),
  ];
  late final signals = [
    for (final entry in mission.lights.entries) Signal(entry.key, entry.value),
  ];
  int changes = 0;
  double elapsed = 0;
  static const detection = 43.0;
  // Gadgets: Overtime adds seconds to the clock, a Jammer shrinks the radar.
  double bonus = 0;
  double radar = detection;
  Run(this.mission);
  double get clock => mission.seconds + bonus;
  double get remaining => math.max(0, clock - elapsed);
  void toggle(int index) {
    if (phase != Phase.driving && phase != Phase.ready) return;
    signals[index].vertical = !signals[index].vertical;
    changes++;
  }

  void tick(double dt) {
    if (phase != Phase.driving) return;
    // Small steps keep stop lines and detection reliable even on slower devices.
    while (dt > 0 && phase == Phase.driving) {
      final step = math.min(dt, 1 / 90);
      dt -= step;
      elapsed += step;
      player.advance(step, signals);
      for (final police in cops) {
        police.advance(step, signals);
        if ((player.at - police.at).distance < radar) phase = Phase.caught;
      }
      if (phase == Phase.caught) return;
      if (player.distance >= player.road.length)
        phase = Phase.won;
      else if (remaining <= 0)
        phase = Phase.timeout;
    }
  }
}
