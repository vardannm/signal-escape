part of 'main.dart';

// A paint job for the getaway car. Body is the main colour, trim the
// darker panel inside it.
typedef CarPaint = ({
  String id,
  String name,
  Color body,
  Color trim,
  int price,
});

const carPaints = <CarPaint>[
  (
    id: 'gold',
    name: 'Getaway Gold',
    body: gold,
    trim: Color(0xffefa31b),
    price: 0,
  ),
  (
    id: 'crimson',
    name: 'Crimson Fury',
    body: Color(0xffff5a69),
    trim: Color(0xffc8283e),
    price: 200,
  ),
  (
    id: 'electric',
    name: 'Electric Blue',
    body: Color(0xff52adff),
    trim: Color(0xff2470d6),
    price: 300,
  ),
  (
    id: 'venom',
    name: 'Venom Green',
    body: mint,
    trim: Color(0xff1fae70),
    price: 400,
  ),
  (
    id: 'sunset',
    name: 'Sunset Orange',
    body: Color(0xffff9a4d),
    trim: Color(0xffdb6420),
    price: 500,
  ),
  (
    id: 'ultra',
    name: 'Ultraviolet',
    body: Color(0xffbb8cff),
    trim: Color(0xff7c4ee0),
    price: 650,
  ),
];

// Separate from paint so any body colour can wear any light kit.
const lightKits = <LightKit>[
  (
    id: 'ice',
    name: 'Ice Wire',
    glow: Color(0xff48f8ff),
    tail: Color(0xff2770ff),
    price: 75,
  ),
  (
    id: 'nova',
    name: 'Supernova',
    glow: Color(0xffffab40),
    tail: Color(0xffff305b),
    price: 150,
  ),
  (
    id: 'aurora',
    name: 'Aurora',
    glow: Color(0xff63ffc1),
    tail: Color(0xffb35bff),
    price: 250,
  ),
];

// Single-use gadgets bought in the garage and armed before a run.
typedef Gadget = ({
  String id,
  String name,
  String detail,
  IconData icon,
  int price,
});

const overtime = (
  id: 'overtime',
  name: 'Overtime',
  detail: 'Adds 5 seconds to the clock for one run.',
  icon: Icons.more_time_rounded,
  price: 60,
);
const jammer = (
  id: 'jammer',
  name: 'Radar Jammer',
  detail:
      'Shrinks police radar for one run, so you can slip past a '
      'patrol waiting at red.',
  icon: Icons.wifi_tethering_off_rounded,
  price: 120,
);
const focus = (
  id: 'focus',
  name: 'Slow Motion',
  detail: 'Cars and the clock run at 65% speed for one mission attempt.',
  icon: Icons.slow_motion_video_rounded,
  price: 45,
);
const gadgets = <Gadget>[overtime, jammer, focus];
const overtimeSeconds = 5.0, jammedRadar = 30.0, trainingPrize = 100;
const heistPrize = 100, closeCallPrize = 5;

typedef RunResult = ({
  int prize,
  int stars,
  int before,
  bool record,
  bool firstHeist,
});

int basePrize(Mission m) => switch (m.difficulty) {
  'Easy' => 10,
  'Medium' => 15,
  'Hard' => 20,
  'Expert' => 25,
  _ => 30,
};

// Everything the game saves: best times, coins, garage and training.
class Progress {
  final SharedPreferences prefs;
  Progress(this.prefs);

  // Preview purchases and equipment never touch the regular garage.
  bool get testShop => preview && (prefs.getBool('testShop') ?? true);
  String _shopKey(String key) => testShop ? 'preview.$key' : key;

  int get coins => prefs.getInt(_shopKey('coins')) ?? (testShop ? 10000 : 0);
  set coins(int value) => prefs.setInt(_shopKey('coins'), math.max(0, value));

  // Mission records and training rewards always count toward real progress.
  void _award(int amount) {
    prefs.setInt('coins', (prefs.getInt('coins') ?? 0) + amount);
  }

  String _timeKey(int i, bool side) {
    final m = side ? missions[i].heist : missions[i];
    final key = side ? 'heistBest$i' : 'best$i';
    return m != null && m.stages.isNotEmpty ? 'chase.$key' : key;
  }

  double? best(int i) => prefs.getDouble(_timeKey(i, false));
  double? heistBest(int i) => prefs.getDouble(_timeKey(i, true));
  bool clearedAt(int i) => best(i) != null || prefs.containsKey('best$i');
  bool heistCleared(int i) =>
      heistBest(i) != null || prefs.containsKey('heistBest$i');
  int get heistsCleared => missions.indexed
      .where((entry) => entry.$2.heist != null && heistCleared(entry.$1))
      .length;
  int stars(int i) => math.max(
    missions[i].stars(prefs.getDouble('best$i')),
    missions[i].chaseStars(best(i)),
  );
  int get totalStars => [
    for (int i = 0; i < missions.length; i++) stars(i),
  ].fold(0, (a, b) => a + b);
  int get cleared => [
    for (int i = 0; i < missions.length; i++)
      if (clearedAt(i)) i,
  ].length;

  int districtStars(int d) => [
    for (
      int i = d * perDistrict;
      i < (d + 1) * perDistrict && i < missions.length;
      i++
    )
      stars(i),
  ].fold(0, (a, b) => a + b);
  bool districtCleared(int d) => [
    for (
      int i = d * perDistrict;
      i < (d + 1) * perDistrict && i < missions.length;
      i++
    )
      clearedAt(i),
  ].every((t) => t);

  // The first three missions are open. Each escape opens the next one.
  static const preview = bool.fromEnvironment(
    'LEVEL_PREVIEW',
    defaultValue: !kReleaseMode,
  );
  bool get allLevels => preview && (prefs.getBool('allLevels') ?? true);
  bool unlocked(int i) =>
      allLevels || i < 3 || clearedAt(i) || (i > 0 && clearedAt(i - 1));

  int get current {
    final saved = (prefs.getInt('mission') ?? 0).clamp(0, missions.length - 1);
    return unlocked(saved) ? saved : 0;
  }

  set current(int i) => prefs.setInt('mission', i);

  bool get trained => prefs.getBool('trained') ?? false;
  // Training pays once. Returns the coins awarded.
  int finishTraining() {
    if (trained) return 0;
    prefs.setBool('trained', true);
    _award(trainingPrize);
    return trainingPrize;
  }

  Set<String> get owned => {
    'gold',
    ...prefs.getStringList(_shopKey('paints')) ?? [],
  };
  CarPaint get paint {
    final id = prefs.getString(_shopKey('paint'));
    return carPaints.firstWhere(
      (p) => p.id == id && owned.contains(p.id),
      orElse: () => carPaints.first,
    );
  }

  void equip(CarPaint p) {
    if (owned.contains(p.id)) prefs.setString(_shopKey('paint'), p.id);
  }

  bool buyPaint(CarPaint p) {
    if (owned.contains(p.id) || coins < p.price) return false;
    coins -= p.price;
    prefs.setStringList(_shopKey('paints'), [
      ...owned.where((id) => id != 'gold'),
      p.id,
    ]);
    equip(p);
    return true;
  }

  Set<String> get lights =>
      (prefs.getStringList(_shopKey('lights')) ?? []).toSet();
  LightKit? get kit {
    final id = prefs.getString(_shopKey('kit'));
    return lightKits
        .where((k) => k.id == id && lights.contains(id))
        .firstOrNull;
  }

  bool selectKit(LightKit k) {
    if (!lightKits.contains(k)) return false;
    final owned = lights;
    if (!owned.contains(k.id)) {
      if (coins < k.price) return false;
      coins -= k.price;
      prefs.setStringList(_shopKey('lights'), [...owned, k.id]);
    }
    if (kit == k) {
      prefs.remove(_shopKey('kit'));
    } else {
      prefs.setString(_shopKey('kit'), k.id);
    }
    return true;
  }

  int stock(Gadget g) => prefs.getInt(_shopKey('gadget.${g.id}')) ?? 0;
  bool buyGadget(Gadget g) {
    if (coins < g.price) return false;
    coins -= g.price;
    prefs.setInt(_shopKey('gadget.${g.id}'), stock(g) + 1);
    return true;
  }

  bool use(Gadget g) {
    if (stock(g) < 1) return false;
    prefs.setInt(_shopKey('gadget.${g.id}'), stock(g) - 1);
    return true;
  }

  // Side jobs have their own records and never open or clear regular missions.
  RunResult escape(
    int level,
    double time, {
    bool heist = false,
    int closeCalls = 0,
  }) {
    final mission = heist ? missions[level].heist! : missions[level];
    final old = heist ? heistBest(level) : best(level);
    final before = heist ? 0 : stars(level);
    final record = old == null || time < old;
    final firstHeist = heist && !heistCleared(level);
    if (record) prefs.setDouble(_timeKey(level, heist), time);
    final earnedStars = heist ? 0 : stars(level) - before;
    final prize =
        basePrize(mission) +
        20 * earnedStars +
        (firstHeist ? heistPrize : 0) +
        closeCallPrize * closeCalls;
    _award(prize);
    return (
      prize: prize,
      stars: heist ? 0 : mission.chaseStars(time),
      before: before,
      record: record,
      firstHeist: firstHeist,
    );
  }
}
