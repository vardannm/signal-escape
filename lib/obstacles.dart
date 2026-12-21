part of 'engine.dart';

enum Hazard {
  works(
    'Roadworks',
    'Cones slow you down. Allow extra time for the next light.',
  ),
  bridge(
    'Drawbridge',
    'Your car waits while the bridge is up. Watch for the green lights.',
  ),
  surge(
    'Power surge',
    'After each tap the switch needs 1.5 seconds to recharge.',
  ),
  gate('City gate', 'Tap OPEN GATE on approach to lower the bollards.'),
  freight(
    'Freight crossing',
    'Your car stops for trains. Use the wait to set your next signal.',
  ),
  ducks(
    'Duck crossing',
    'Ring the bell on approach or wait for the ducks to cross.',
  ),
  scanner(
    'Runway scan',
    'A red scanner takes 2 seconds off the clock. Cross on green.',
  ),
  taxi(
    'Slow taxi',
    'Honk to make the taxi pull over or follow it at half speed.',
  ),
  spikes('Spike strip', 'Tap DISARM before the spikes or the run ends.'),
  firewall('Firewall', 'Match the marked switch to the arrow on the barrier.');

  const Hazard(this.title, this.hint);
  final String title;
  final String hint;

  String? get action => switch (this) {
    Hazard.gate => 'OPEN GATE',
    Hazard.spikes => 'DISARM',
    Hazard.taxi => 'HONK',
    Hazard.ducks => 'RING BELL',
    _ => null,
  };
}

// Board distances are measured along the gold route. Each run gets fresh
// state, including when switching between the escape and its heist.
class Obstacle {
  final Hazard kind;
  final double at;
  final double offset;
  final int? control;
  final bool vertical;

  const Obstacle(
    this.kind,
    this.at, {
    this.offset = 0,
    this.control,
    this.vertical = false,
  });

  factory Obstacle.fromJson(Map<String, dynamic> data) => Obstacle(
    Hazard.values.byName(data['type'] as String),
    (data['at'] as num?)?.toDouble() ?? 0,
    offset: (data['offset'] as num?)?.toDouble() ?? 0,
    control: data['control'] as int?,
    vertical: data['vertical'] == true,
  );

  double get period => switch (kind) {
    Hazard.bridge => 7,
    Hazard.freight => 5,
    Hazard.scanner => 4,
    _ => 0,
  };
  double get activeFor => switch (kind) {
    Hazard.bridge => 3,
    Hazard.freight => 2.2,
    Hazard.scanner => 1.8,
    _ => 0,
  };
}

class Encounter {
  Encounter(this.run, this.spec);
  final Run run;
  final Obstacle spec;
  Hazard get kind => spec.kind;
  double get gap => spec.at - run.player.distance;
  double get cycle =>
      spec.period == 0 ? 0 : (run.elapsed + spec.offset) % spec.period;
  static const stoppingDistance = 32.0;
  static const recharge = 1.5;
  double? clearedAt;
  double? duckStart;
  double? scannedAt;
  bool committed = false;
  bool waiting = false;
  bool get cleared => clearedAt != null;
  double get duckProgress =>
      duckStart == null ? 0 : ((run.elapsed - duckStart!) / 1.6).clamp(0, 1);
  bool get closed => switch (kind) {
    Hazard.firewall => run.signals[spec.control!].vertical != spec.vertical,
    Hazard.bridge || Hazard.freight || Hazard.scanner => cycle < spec.activeFor,
    Hazard.gate || Hazard.spikes => !cleared,
    Hazard.ducks => !cleared && duckProgress < 1,
    _ => false,
  };

  bool get actionable =>
      kind.action != null &&
      !cleared &&
      run.phase == Phase.driving &&
      gap <= (kind == Hazard.spikes ? 120 : 145) &&
      switch (kind) {
        Hazard.taxi => gap >= -30,
        Hazard.ducks => duckStart == null,
        _ => gap > 0,
      };

  bool activate() {
    if (!actionable) return false;
    clearedAt = run.elapsed;
    return true;
  }

  double get speedFactor => switch (kind) {
    Hazard.works when gap.abs() <= 17 => .65,
    Hazard.taxi when !cleared && gap.abs() <= 30 => .5,
    _ => 1,
  };

  // Once admitted the driver finishes crossing even if the gate changes.
  double limit(double step) {
    waiting = false;
    if (committed ||
        kind == Hazard.scanner ||
        kind == Hazard.spikes ||
        kind == Hazard.surge ||
        kind == Hazard.works ||
        kind == Hazard.taxi) {
      return double.infinity;
    }
    final left = gap - stoppingDistance;
    if (left > run.player.road.speed * step + .00001) return double.infinity;
    if (kind == Hazard.ducks) duckStart ??= run.elapsed;
    if (!closed) {
      committed = true;
      return double.infinity;
    }
    waiting = true;
    return math.max(0, left);
  }

  void checkCrossing() {
    if (gap > 0 || committed) return;
    committed = true;
    if (!closed) return;
    if (kind == Hazard.spikes) run.phase = Phase.puncture;
    if (kind == Hazard.scanner) scannedAt = run.elapsed;
  }
}
