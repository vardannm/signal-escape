import 'dart:convert';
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
    RouteLine(
      [for (final p in route['path'] as List) _point(p)],
      (route['speed'] as num).toDouble(),
    ),
    {
      for (final s in json['signals'] as List)
        _point(s['at']): s['vertical'] as bool,
    },
    [
      for (final p in json['patrols'] as List)
        (
          road: RouteLine(
            [for (final n in p['path'] as List) _point(n)],
            (p['speed'] as num).toDouble(),
          ),
          start: (p['start'] as num).toDouble(),
        ),
    ],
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
