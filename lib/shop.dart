part of 'main.dart';

// The garage sells paint jobs for the getaway car and single-use gadgets.
Future<void> openGarage(BuildContext context, Progress p) => showPanel<void>(
  context,
  'GARAGE',
  StatefulBuilder(
    builder: (sheet, update) {
      final vibrate = p.prefs.getBool('vibration') ?? true;
      void done(bool bought) {
        if (bought) {
          if (vibrate) HapticFeedback.mediumImpact();
        } else if (vibrate) {
          HapticFeedback.heavyImpact();
        }
        update(() {});
      }

      Widget heading(String text, String detail) => Padding(
        padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
        child: Row(
          children: [
            Text(text, style: label(gold, 12)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                detail,
                style: const TextStyle(color: cool, fontSize: 12.5),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );

      Widget priceTag(int price, VoidCallback? buy) => FilledButton(
        onPressed: buy,
        style: FilledButton.styleFrom(
          backgroundColor: gold,
          foregroundColor: ink,
          disabledBackgroundColor: const Color(0xff2a3047),
          disabledForegroundColor: cool,
          minimumSize: const Size(0, 36),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.attach_money_rounded, size: 17),
            Text('$price', style: display(19, buy == null ? cool : ink)),
          ],
        ),
      );

      final equipped = p.paint;
      final kit = p.kit;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                colors: [Color(0xff2b2a2a), Color(0xff1b2032)],
              ),
              border: Border.all(color: gold.withAlpha(90)),
            ),
            child: Row(
              children: [
                Coins(p.coins, size: 20),
                const Spacer(),
                Flexible(
                  child: Text(
                    p.testShop
                        ? 'Test coins only.\nWins pay your regular balance.'
                        : 'Earn coins by escaping.\nNew stars pay extra.',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: cool,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
          heading('PAINT JOBS', 'Change the colour of your getaway car'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: .62,
            children: [
              for (final paint in carPaints)
                Builder(
                  builder: (context) {
                    final own = p.owned.contains(paint.id);
                    final on = equipped.id == paint.id;
                    return Material(
                      color: on ? const Color(0xff292837) : panel,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: on ? gold : const Color(0xff30394f),
                          width: on ? 1.6 : 1,
                        ),
                      ),
                      child: InkWell(
                        onTap: own && !on
                            ? () {
                                p.equip(paint);
                                done(true);
                              }
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
                          child: Column(
                            children: [
                              Expanded(
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: CarPreview(paint),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                paint.name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              SizedBox(
                                height: 36,
                                child: Center(
                                  child: on
                                      ? Text('EQUIPPED', style: label(mint, 10))
                                      : own
                                      ? Text('EQUIP', style: label(cool, 10))
                                      : priceTag(
                                          paint.price,
                                          p.coins >= paint.price
                                              ? () => done(p.buyPaint(paint))
                                              : null,
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          heading('NEON TRAILS', 'Permanent · works with any paint'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisExtent: 158,
            children: [
              for (final k in lightKits)
                Builder(
                  builder: (context) {
                    final own = p.lights.contains(k.id);
                    final active = kit == k;
                    void select() => done(p.selectKit(k));
                    return Material(
                      color: panel,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: active ? k.glow : const Color(0xff30394f),
                        ),
                      ),
                      child: InkWell(
                        onTap: own ? select : null,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Column(
                            children: [
                              Expanded(
                                child: CustomPaint(
                                  size: Size.infinite,
                                  painter: CarPreview(equipped, k),
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                child: Text(
                                  k.name,
                                  style: TextStyle(
                                    color: k.glow,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              SizedBox(
                                height: 46,
                                child: Center(
                                  child: own
                                      ? FittedBox(
                                          child: Text(
                                            active ? 'REMOVE' : 'EQUIP',
                                            style: label(
                                              active ? mint : cool,
                                              10,
                                            ),
                                          ),
                                        )
                                      : Semantics(
                                          container: true,
                                          label: 'Buy ${k.name}',
                                          child: priceTag(
                                            k.price,
                                            p.coins >= k.price ? select : null,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          heading('GADGETS', 'Arm before starting a run'),
          for (final g in gadgets)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xff30394f)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: gold.withAlpha(28),
                      border: Border.all(color: gold.withAlpha(120)),
                    ),
                    child: Icon(g.icon, color: gold, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                g.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xff2c3450),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '×${p.stock(g)}',
                                style: label(Colors.white, 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          g.detail,
                          style: const TextStyle(
                            color: cool,
                            fontSize: 12.5,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Semantics(
                    label: 'Buy ${g.name}',
                    child: priceTag(
                      g.price,
                      p.coins >= g.price ? () => done(p.buyGadget(g)) : null,
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    },
  ),
);

// A paint job shown on a short stretch of night road.
class CarPreview extends CustomPainter {
  final CarPaint job;
  final LightKit? kit;
  const CarPreview(this.job, [this.kit]);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(10)),
      fill(const Color(0xff222b41)),
    );
    for (double y = 4; y < size.height; y += 13) {
      canvas.drawRect(
        Rect.fromLTWH(size.width / 2 - .6, y, 1.2, 6),
        fill(const Color(0xff596078)),
      );
    }
    final scale = math.min(
      size.width / 34,
      size.height / (kit == null ? 62 : 94),
    );
    canvas.save();
    canvas.translate(
      size.width / 2,
      size.height / 2 + (kit == null ? 6 : -13) * scale,
    );
    canvas.scale(scale);
    halo(canvas, Offset.zero, 30, job.body.withAlpha(80));
    if (kit != null) {
      paintLights(
        canvas,
        kit!,
        RouteLine([const Offset(0, 60), Offset.zero], 1),
        60,
      );
    }
    paintCar(canvas, Offset.zero, -math.pi / 2, false, 0, job.body, job.trim);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CarPreview old) => old.job != job || old.kit != kit;
}
