part of 'main.dart';

// The selector and its live replacement share the same space. Signals stay
// under the player's fingers when a run starts or the pickup becomes active.
class _RouteBar extends StatelessWidget {
  final Run run;
  final double? heistBest;
  final bool completed;
  final ValueChanged<bool> choose;
  final VoidCallback grab;
  const _RouteBar({
    required this.run,
    required this.heistBest,
    required this.completed,
    required this.choose,
    required this.grab,
  });

  bool get heist => run.mission.pickup != null;

  Widget tab(bool sideJob) {
    final on = heist == sideJob;
    final color = sideJob ? diamond : gold;
    final text = !sideJob
        ? 'ESCAPE'
        : heistBest == null
        ? completed
              ? 'HEIST'
              : 'HEIST +$heistPrize'
        : 'HEIST  ${heistBest!.toStringAsFixed(1)} s';
    return Expanded(
      child: Semantics(
        selected: on,
        child: Material(
          color: on ? color.withAlpha(32) : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: on ? color : Colors.transparent),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              if (!on) choose(sideJob);
            },
            child: Center(
              child: FittedBox(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      sideJob ? Icons.diamond_rounded : Icons.route_rounded,
                      color: color,
                      size: 18,
                    ),
                    const SizedBox(width: 7),
                    Text(text, style: label(on || sideJob ? color : cool, 12)),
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
    final ready = run.phase == Phase.ready;
    final canGrab = run.canGrab;
    final distance = run.toPickup;
    final approaching = heist && !run.carrying;
    final progress = approaching
        ? (canGrab
              ? (distance + Run.pickupRadius) / (2 * Run.pickupRadius)
              : run.player.distance / (run.mission.pickup! - Run.pickupRadius))
        : run.player.distance / run.player.road.length;
    final accent = heist ? diamond : gold;
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(13),
      ),
      child: ready
          ? Row(children: [tab(false), tab(true)])
          : Row(
              children: [
                const SizedBox(width: 12),
                Icon(
                  heist ? Icons.diamond_rounded : Icons.flag_rounded,
                  color: accent,
                  size: 21,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        child: Text(
                          !heist
                              ? 'ESCAPE  •  PAR ${run.mission.totalPar.toStringAsFixed(1)} s'
                              : run.carrying
                              ? 'DIAMOND SECURED'
                              : canGrab
                              ? 'GRAB NOW'
                              : 'PICKUP IN ${(distance - Run.pickupRadius).ceil()} m',
                          style: label(accent, 11),
                        ),
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                        minHeight: 4,
                        color: accent,
                        backgroundColor: const Color(0xff343d54),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (approaching)
                  SizedBox(
                    height: 46,
                    width: 102,
                    child: FilledButton(
                      onPressed: canGrab ? grab : null,
                      style: FilledButton.styleFrom(
                        padding: EdgeInsets.zero,
                        backgroundColor: diamond,
                        disabledBackgroundColor: const Color(0xff26394e),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'GRAB',
                        style: display(22, canGrab ? ink : cool),
                      ),
                    ),
                  )
                else ...[
                  Icon(
                    heist
                        ? Icons.radar_rounded
                        : Icons.local_fire_department_rounded,
                    color: heist ? danger : gold,
                    size: 19,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    heist
                        ? 'RADAR +'
                        : '${run.closeCalls} CLOSE ${run.closeCalls == 1 ? 'CALL' : 'CALLS'}',
                    style: label(heist ? danger : gold, 10),
                  ),
                  const SizedBox(width: 12),
                ],
              ],
            ),
    );
  }
}

extension _RoadGuide on Encounter {
  IconData get icon => switch (kind) {
    Hazard.works => Icons.construction_rounded,
    Hazard.bridge => Icons.directions_boat_filled_rounded,
    Hazard.surge => Icons.bolt_rounded,
    Hazard.gate => Icons.lock_open_rounded,
    Hazard.freight => Icons.train_rounded,
    Hazard.ducks => Icons.notifications_active_rounded,
    Hazard.scanner => Icons.radar_rounded,
    Hazard.taxi => Icons.campaign_rounded,
    Hazard.spikes => Icons.warning_amber_rounded,
    Hazard.firewall => Icons.memory_rounded,
  };
  String get guide {
    if (kind != Hazard.firewall) return kind.hint;
    return 'Set the switch with the cyan square to ${spec.vertical ? "vertical" : "horizontal"} green. The barrier stays open while the arrows match.';
  }

  String? get liveTip {
    if (scannedAt != null && run.elapsed - scannedAt! < 1.8)
      return 'Red scan! You lost 2 seconds.';
    if (clearedAt != null && run.elapsed - clearedAt! < 1.1) {
      return switch (kind) {
        Hazard.gate => 'Gate open. Check the next light.',
        Hazard.spikes => 'Spikes disarmed. Road clear!',
        Hazard.taxi => 'The taxi pulled over.',
        Hazard.ducks => 'The ducks heard your bell!',
        _ => null,
      };
    }
    if (waiting) {
      if (kind == Hazard.firewall)
        return 'Set the cyan switch to ${spec.vertical ? "vertical" : "horizontal"} green to open the barrier.';
      if (kind == Hazard.ducks) return 'Waiting for the ducklings to cross…';
      if (kind == Hazard.freight || kind == Hazard.bridge) {
        final left = (spec.activeFor - cycle).toStringAsFixed(1);
        return kind == Hazard.bridge
            ? 'Bridge up. Crossing in $left s.'
            : 'Train passing. Crossing in $left s.';
      }
    }
    if (kind == Hazard.surge &&
        (run.elapsed < 2.5 || run.signals.any((s) => s.cooldown > 0)))
      return kind.hint;
    if (kind == Hazard.taxi && speedFactor < 1)
      return 'Following the taxi at half speed.';
    if (kind == Hazard.works && speedFactor < 1)
      return 'Slowing down through the roadworks.';
    if (cleared || committed || gap > 156) return null;
    return switch (kind) {
      Hazard.firewall when closed =>
        'Match the cyan arrows. Set the marked signal to ${spec.vertical ? "vertical" : "horizontal"} green.',
      Hazard.scanner =>
        closed
            ? 'Scanner red. Cross on green to save 2 seconds.'
            : 'Scanner green. The beam is safe to cross.',
      Hazard.freight || Hazard.bridge || Hazard.works => kind.hint,
      _ => null,
    };
  }
}

// Keep road actions separate from the diamond pickup. A late pickup can
// overlap the next obstacle on a heist.
class _RoadAction extends StatelessWidget {
  final Encounter event;
  final Color accent;
  final VoidCallback activate;
  const _RoadAction(this.event, this.accent, this.activate);
  @override
  Widget build(BuildContext context) {
    final color = event.kind == Hazard.spikes ? danger : accent;
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: FilledButton(
          onPressed: activate,
          style: FilledButton.styleFrom(
            foregroundColor: ink,
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
          child: Row(
            children: [
              Icon(event.icon, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    child: Text(event.kind.action!, style: display(23, ink)),
                  ),
                ),
              ),
              Text(
                event.waiting
                    ? 'STOPPED'
                    : event.gap <= 30
                    ? 'NOW'
                    : '${event.gap.ceil()} m',
                style: label(ink, 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
