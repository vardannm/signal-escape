import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

part 'obstacles.dart';

enum Phase { ready, driving, paused, caught, missed, puncture, timeout, won }

class Signal {
  final Offset at;
  bool vertical;
  final bool linked;
  final double? duration;
  double timer = 0;
  double cooldown = 0;
  Signal(this.at, this.vertical, {this.linked = false, this.duration});

  void flip() {
    vertical = !vertical;
    // A second touch cancels a timed change, restoring the original lane.
    timer = timer > 0 ? 0 : duration ?? 0;
  }

  void tick(double dt) {
    if (cooldown > 0) cooldown = math.max(0, cooldown - dt);
    if (timer == 0) return;
    timer -= dt;
    if (timer <= 1e-9) {
      timer = 0;
      vertical = !vertical;
    }
  }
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

  void advance(
    double dt,
    List<Signal> signals, {
    double limit = double.infinity,
  }) {
    final sample = road.sample(distance);
    double move = math.min(road.speed * dt, limit);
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
  final Set<int> linked;
  final Map<int, double> timers;
  // An optional side mission with a different route and a diamond pickup.
  final Obstacle? obstacle;
  final Mission? heist;
  final List<Mission> stages;
  final int? switchLimit;
  final int stageIndex;
  double get totalPar => stages.fold(par, (sum, m) => sum + m.par);
  int get totalClock => stages.fold(seconds, (sum, m) => sum + m.seconds);
  int chaseStars(double? time) => time == null
      ? 0
      : time <= totalPar + .0001
      ? 3
      : time <= (totalPar + totalClock) / 2
      ? 2
      : 1;
  final double? pickup;
  // Escape within par seconds for three stars. The solver in
  // .tools/bfs_test.dart finds the fastest escape; par adds a little slack.
  final double par;
  // A tap list that escapes: (seconds into the run, signal index).
  final List<(double, int)> solution;
  Mission(
    this.name,
    this.difficulty,
    this.seconds,
    this.tip,
    this.path,
    this.lights,
    this.patrols, {
    required this.par,
    this.solution = const [],
    this.linked = const {},
    this.timers = const {},
    this.heist,
    this.stages = const [],
    this.stageIndex = 0,
    this.switchLimit,
    this.obstacle,
    this.pickup,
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
const districts = [
  'DOWNTOWN',
  'HARBOR',
  'NEON HEIGHTS',
  'OLD QUARTER',
  'RAIL YARDS',
  'PARKSIDE',
  'AIRPORT',
  'MIDTOWN',
  'RED ZONE',
  'THE GRID',
];
const perDistrict = 5;
int districtOf(int level) => level ~/ perDistrict;
// Extra level files beyond the named districts open numbered ones.
int get districtCount => (missions.length + perDistrict - 1) ~/ perDistrict;
String districtName(int d) =>
    d < districts.length ? districts[d] : 'DISTRICT ${d + 1}';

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
// Every mission is a JSON file in assets/levels, played in file-name order.
// The README describes the format.
List<Mission> missions = [];

Offset _point(Object? p) {
  final xy = p as List;
  return Offset((xy[0] as num).toDouble(), (xy[1] as num).toDouble());
}

Mission missionFromJson(Map<String, dynamic> json) {
  final route = json['route'] as Map<String, dynamic>;
  return Mission(
    json['name'] as String,
    json['difficulty'] as String,
    json['clock'] as int,
    json['tip'] as String,
    RouteLine([
      for (final p in route['path'] as List) _point(p),
    ], (route['speed'] as num).toDouble()),
    {
      for (final s in json['signals'] as List)
        _point(s['at']): s['vertical'] as bool,
    },
    [
      for (final p in json['patrols'] as List)
        (
          road: RouteLine([
            for (final n in p['path'] as List) _point(n),
          ], (p['speed'] as num).toDouble()),
          start: (p['start'] as num).toDouble(),
        ),
    ],
    linked: (json['linked'] as List?)?.cast<int>().toSet() ?? const {},
    timers: {
      for (final (i, light) in (json['signals'] as List).indexed)
        if (light['timer'] case final num seconds) i: seconds.toDouble(),
    },
    obstacle: json['obstacle'] == null
        ? null
        : Obstacle.fromJson(json['obstacle']),
    pickup: (json['pickup'] as num?)?.toDouble(),
    switchLimit: json['switches'] as int?,
    stageIndex: json['stageIndex'] as int? ?? 0,
    stages: [
      for (final (i, stage) in ((json['stages'] as List?) ?? []).indexed)
        missionFromJson({
          'name': json['name'],
          'difficulty': json['difficulty'],
          'tip':
              'Reach B within the switch limit. Taps before launch count too.',
          'stageIndex': i + 1,
          ...stage as Map<String, dynamic>,
        }),
    ],
    heist: json['heist'] == null ? null : missionFromJson(json['heist']),
    par: (json['par'] as num).toDouble(),
    solution: [
      for (final t in (json['solution'] as List?) ?? const [])
        ((t[0] as num).toDouble(), t[1] as int),
    ],
  );
}

// Reads the level files (path to JSON text), sorted by path.
List<Mission> parseLevels(Map<String, String> files) => [
  for (final path in files.keys.toList()..sort())
    missionFromJson(jsonDecode(files[path]!) as Map<String, dynamic>),
];

class Run {
  final Mission mission;
  Phase phase = Phase.ready;
  late final player = Vehicle(mission.path);
  late final Encounter? encounter = mission.obstacle == null
      ? null
      : Encounter(this, mission.obstacle!);
  late final cops = [
    for (final p in mission.patrols) Vehicle(p.road, p.start, true),
  ];
  late final signals = [
    for (final (i, entry) in mission.lights.entries.indexed)
      Signal(
        entry.key,
        entry.value,
        linked: mission.linked.contains(i),
        duration: mission.timers[i],
      ),
  ];
  int changes = 0;
  double elapsed = 0;
  static const detection = 43.0;
  // Gadgets: Overtime adds seconds to the clock, a Jammer shrinks the radar.
  double bonus = 0;
  double _radar = detection;
  double get radar => _radar + (carrying ? 7 : 0);
  set radar(double value) => _radar = value;
  bool carrying = false;
  static const pickupRadius = 48.0;
  double get toPickup => (mission.pickup ?? double.infinity) - player.distance;
  bool get canGrab =>
      phase == Phase.driving && !carrying && toPickup.abs() <= pickupRadius;

  bool grab() {
    if (!canGrab) return false;
    carrying = true;
    return true;
  }

  // A close pass counts once, only after the player is safely clear.
  static const nearBand = 10.0;
  final _near = <Vehicle>{};
  final _passed = <Vehicle>{};
  int get closeCalls => _passed.length;
  double lastPass = double.negativeInfinity;
  bool slowMotion = false;
  Run(this.mission);

  // The diamond is delivered at the first exit. Overtime applies to the
  // first clock, while equipment stays active for the entire chase.
  Run nextStreet(Mission next) => Run(next)
    ..slowMotion = slowMotion
    ..radar = _radar;
  double get clock =>
      mission.seconds + bonus - (encounter?.scannedAt == null ? 0 : 2);
  double get remaining => math.max(0, clock - elapsed);
  int? get switchesLeft =>
      mission.switchLimit == null ? null : mission.switchLimit! - changes;
  void toggle(int index) {
    if (switchesLeft == 0) return;
    if (phase != Phase.driving && phase != Phase.ready) return;
    final signal = signals[index];
    if (signal.cooldown > 0) return;
    for (final other in signals) {
      if (other == signal || (signal.linked && other.linked)) {
        other.flip();
        if (phase == Phase.driving && encounter?.kind == Hazard.surge) {
          other.cooldown = Encounter.recharge;
        }
      }
    }
    changes++;
  }

  void tick(double dt) {
    if (phase != Phase.driving) return;
    if (slowMotion) dt *= .65;
    // Small steps keep stop lines and detection reliable even on slower devices.
    while (dt > 0 && phase == Phase.driving) {
      final step = math.min(dt, 1 / 90);
      dt -= step;
      elapsed += step;
      for (final signal in signals) {
        signal.tick(step);
      }
      final event = encounter;
      player.advance(
        step * (event?.speedFactor ?? 1),
        signals,
        limit: event?.limit(step) ?? double.infinity,
      );
      event?.checkCrossing();
      if (phase == Phase.puncture) return;
      final at = player.at;
      for (final police in cops) {
        police.advance(step, signals);
        final gap = (at - police.at).distance - radar;
        if (gap < 0) {
          phase = Phase.caught;
        } else if (gap <= nearBand) {
          _near.add(police);
        } else if (_near.remove(police) && _passed.add(police)) {
          lastPass = elapsed;
        }
      }
      if (phase == Phase.caught) return;
      if (!carrying && toPickup < -pickupRadius) {
        phase = Phase.missed;
      } else if (player.distance >= player.road.length) {
        phase = Phase.won;
      } else if (remaining <= 0) {
        phase = Phase.timeout;
      }
    }
  }
}
