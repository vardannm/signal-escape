part of 'main.dart';

// What the coach points at on the map or below it.
enum Aim { none, start, signal, patrol, goal, car }

// One instruction. A step with a goal moves on by itself once done returns
// true. A step without one pauses the action until the player taps Got It.
typedef Coach = ({String text, Aim aim, bool Function(Run)? done});
typedef Lesson = ({Mission mission, List<Coach> steps, String retry});

bool never(Run run) => false;
bool moving(Run run) => run.phase == Phase.driving;

// Four short practice runs, each teaching one rule.
final lessons = <Lesson>[
  (
    mission: Mission(
      'The Getaway',
      'Training',
      14,
      'Get from A to B.',
      RouteLine([const Offset(180, 432), const Offset(180, 36)], 52),
      {e: true},
      [],
      par: 14,
    ),
    steps: [
      (
        text: 'Your getaway car waits at A. Get it to B without being seen.',
        aim: Aim.goal,
        done: null,
      ),
      (text: 'Tap START RUN to hit the gas.', aim: Aim.start, done: moving),
      (
        text: 'The green arrows on a signal show which way may cross. '
            'Your lane is green, so keep rolling to B.',
        aim: Aim.signal,
        done: never,
      ),
    ],
    retry: 'Tap Start Run and follow the gold route to B.',
  ),
  (
    mission: Mission(
      'Red Means Wait',
      'Training',
      16,
      'Switch the signal.',
      RouteLine([const Offset(28, 234), const Offset(332, 234)], 50),
      {e: true},
      [],
      par: 16,
    ),
    steps: [
      (
        text: 'This time the signal is red for you. Tap START RUN.',
        aim: Aim.start,
        done: moving,
      ),
      (
        text: 'Your driver stops at the line and waits for green…',
        aim: Aim.car,
        done: (r) => r.player.stopped || !r.signals.first.vertical,
      ),
      (
        text: 'Tap the signal to swing the green arrows to your lane.',
        aim: Aim.signal,
        done: (r) => !r.signals.first.vertical,
      ),
      (text: 'That is all it takes. Drive on to B.', aim: Aim.goal, done: never),
    ],
    retry: 'Tap the signal so its green arrows point along your road.',
  ),
  (
    mission: Mission(
      'Police Radar',
      'Training',
      22,
      'Let the patrol pass.',
      RouteLine([const Offset(180, 432), const Offset(180, 36)], 46),
      {e: false},
      [patrol(const Offset(-18, 234), const Offset(378, 234), 40, 30)],
      par: 22,
    ),
    steps: [
      (
        text: 'Red circles are police radar. If your car touches one, '
            'you are spotted.',
        aim: Aim.patrol,
        done: null,
      ),
      (
        text: 'Tap START RUN. Your driver will stop at the red light.',
        aim: Aim.start,
        done: moving,
      ),
      (
        text: 'Wait! Let the patrol cross in front of you first.',
        aim: Aim.patrol,
        done: (r) =>
            r.signals.first.vertical ||
            (r.cops.first.at.dx > 236 && r.player.stopped),
      ),
      (
        text: 'The road is clear. Tap the signal now!',
        aim: Aim.signal,
        done: (r) => r.signals.first.vertical,
      ),
      (text: 'Clean getaway. Head for B.', aim: Aim.goal, done: never),
    ],
    retry: 'Wait at the red light until the patrol has crossed, then tap '
        'the signal.',
  ),
  (
    mission: Mission(
      'Hold Them Back',
      'Training',
      16,
      'Stop the patrol at red.',
      RouteLine([const Offset(28, 234), const Offset(332, 234)], 42),
      {b: true},
      [patrol(const Offset(180, -18), const Offset(180, 486), 60, 40)],
      par: 16,
    ),
    steps: [
      (
        text: 'This patrol will reach your road at the same moment you do.',
        aim: Aim.patrol,
        done: null,
      ),
      (
        text: 'Red lights stop patrols too. Tap its signal to turn it red '
            'for the patrol.',
        aim: Aim.signal,
        done: (r) => !r.signals.first.vertical,
      ),
      (text: 'Now tap START RUN.', aim: Aim.start, done: moving),
      (
        text: 'The patrol waits at red. A waiting patrol can still spot you '
            'if you pass right beside it, so hold it away from your road.',
        aim: Aim.goal,
        done: never,
      ),
    ],
    retry: 'Before you start, tap the top signal so the patrol has a red '
        'light.',
  ),
];

// A pulsing target ring around what the coach is talking about.
class CoachRing extends CustomPainter {
  final Offset at;
  final double time;
  CoachRing(this.at, this.time);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 360, size.height / 468);
    final pulse = (time * 1.4) % 1;
    canvas.drawCircle(
      at,
      30 + 22 * pulse,
      stroke(gold.withValues(alpha: .9 * (1 - pulse)), 3),
    );
    canvas.drawCircle(at, 31, stroke(gold, 2.4));
    // Four corner ticks, like a viewfinder.
    for (int i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(i * math.pi / 2 + time * .8);
      canvas.drawLine(const Offset(36, 0), const Offset(44, 0), stroke(gold, 3));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(CoachRing old) => old.at != at || old.time != time;
}
