import 'package:flutter_test/flutter_test.dart';
import 'package:night_run/engine.dart';

// An empty straightaway isolates the district rule from patrols and junctions.
Run drive(Hazard kind, {double offset = 0}) => Run(
  Mission(
    'Road test',
    'Easy',
    20,
    '',
    RouteLine([Offset.zero, const Offset(320, 0)], 40),
    {const Offset(120, 120): false},
    [],
    par: 12,
    obstacle: Obstacle(
      kind,
      100,
      offset: offset,
      control: kind == Hazard.firewall ? 0 : null,
      vertical: true,
    ),
  ),
)..phase = Phase.driving;

void main() {
  test('Roadworks slow the driver only between the cones', () {
    final run = drive(Hazard.works)..tick(2.5);
    expect(run.player.distance, closeTo(94, .5));
    expect(run.encounter!.speedFactor, .65);
    run.tick(1);
    expect(run.encounter!.speedFactor, 1);
  });
  for (final kind in [Hazard.bridge, Hazard.freight]) {
    test(
      '${kind.title} holds at the stop line then releases automatically',
      () {
        final run = drive(kind)..tick(2);
        final event = run.encounter!;
        expect(event.gap, closeTo(Encounter.stoppingDistance, .001));
        expect(event.waiting, isTrue);
        run.phase = Phase.paused;
        run.tick(10);
        expect(event.cycle, closeTo(2, .001));
        run.phase = Phase.driving;
        run.tick(event.spec.activeFor - 2 + .2);
        expect(event.committed, isTrue);
        expect(event.waiting, isFalse);
        expect(run.player.distance, greaterThan(68));
        run.tick(10);
        expect(run.phase, Phase.won);
      },
    );
  }

  test('Neon switches recharge only in driving time', () {
    final run = drive(Hazard.surge)..phase = Phase.ready;
    run.toggle(0);
    run.toggle(0);
    expect(run.signals.first.vertical, isFalse);
    run.phase = Phase.driving;
    run.slowMotion = true;
    run.toggle(0);
    run.tick(2);
    run.toggle(0);
    expect(run.changes, 3);
    run.tick(.4);
    run.toggle(0);
    expect(run.changes, 4);
  });

  test('A gate opens once and resets on retry', () {
    final run = drive(Hazard.gate)..tick(3);
    expect(run.encounter!.waiting, isTrue);
    run.phase = Phase.paused;
    expect(run.encounter!.activate(), isFalse);
    run.phase = Phase.driving;
    expect(run.encounter!.activate(), isTrue);
    expect(run.encounter!.activate(), isFalse);
    run.tick(9);
    expect(run.phase, Phase.won);
    expect(Run(run.mission).encounter!.closed, isTrue);
  });

  test('The bell saves a wait at the duck crossing', () {
    final waiting = drive(Hazard.ducks)..tick(2);
    expect(waiting.encounter!.waiting, isTrue);
    expect(waiting.encounter!.activate(), isFalse);
    final clear = drive(Hazard.ducks);
    expect(clear.encounter!.activate(), isTrue);
    clear.tick(4);
    waiting.tick(2);
    expect(waiting.encounter!.waiting, isFalse);
    expect(clear.player.distance - waiting.player.distance, closeTo(64, .6));
  });

  test('The runway scanner charges exactly once and only on red', () {
    final red = drive(Hazard.scanner, offset: 2)..tick(3);
    expect(red.clock, 18);
    red.tick(2);
    expect(red.clock, 18);
    expect(red.remaining, closeTo(13, .01));
    final green = drive(Hazard.scanner)..tick(3);
    expect(green.clock, 20);
  });
  test('Honking lets the driver pass the taxi at full speed', () {
    final slow = drive(Hazard.taxi)..tick(3);
    final fast = drive(Hazard.taxi);
    fast.encounter!.activate();
    fast.tick(3);
    expect(slow.encounter!.speedFactor, .5);
    expect(fast.player.distance, closeTo(120, .01));
    expect(slow.player.distance, closeTo(95, .5));
  });
  test('Spikes end the run unless disarmed on approach', () {
    final flat = drive(Hazard.spikes)..tick(3);
    expect(flat.phase, Phase.puncture);
    expect(flat.encounter!.activate(), isFalse);
    final clear = drive(Hazard.spikes)..tick(2);
    expect(clear.encounter!.activate(), isTrue);
    clear.tick(8);
    expect(clear.phase, Phase.won);
  });
  test('The firewall admits the car on a match and cannot trap it inside', () {
    final run = drive(Hazard.firewall)..tick(2);
    expect(run.encounter!.waiting, isTrue);
    run.toggle(0);
    run.tick(.1);
    expect(run.encounter!.committed, isTrue);
    run.toggle(0);
    run.tick(10);
    expect(run.phase, Phase.won);
  });
}
