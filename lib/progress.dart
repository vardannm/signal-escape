part of 'main.dart';

// A paint job for the getaway car. Body is the main colour, trim the
// darker panel inside it.
typedef CarPaint = ({String id, String name, Color body, Color trim, int price});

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
  detail: 'Shrinks police radar for one run, so you can slip past a '
      'patrol waiting at red.',
  icon: Icons.wifi_tethering_off_rounded,
  price: 120,
);
const gadgets = <Gadget>[overtime, jammer];
const overtimeSeconds = 5.0, jammedRadar = 30.0, trainingPrize = 100;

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

  int get coins => prefs.getInt('coins') ?? 0;
  set coins(int value) => prefs.setInt('coins', math.max(0, value));

  double? best(int i) => prefs.getDouble('best$i');
  int stars(int i) => missions[i].stars(best(i));
  int get totalStars => [
    for (int i = 0; i < missions.length; i++) stars(i),
  ].fold(0, (a, b) => a + b);
  int get cleared =>
      [for (int i = 0; i < missions.length; i++) best(i)].nonNulls.length;

  int districtStars(int d) => [
    for (int i = d * perDistrict; i < (d + 1) * perDistrict && i < missions.length; i++)
      stars(i),
  ].fold(0, (a, b) => a + b);
  bool districtCleared(int d) => [
    for (int i = d * perDistrict; i < (d + 1) * perDistrict && i < missions.length; i++)
      best(i),
  ].every((t) => t != null);

  // The first three missions are open. Each escape opens the next one.
  bool unlocked(int i) =>
      i < 3 || best(i) != null || (i > 0 && best(i - 1) != null);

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
    coins += trainingPrize;
    return trainingPrize;
  }

  Set<String> get owned => {'gold', ...prefs.getStringList('paints') ?? []};
  CarPaint get paint {
    final id = prefs.getString('paint');
    return carPaints.firstWhere(
      (p) => p.id == id && owned.contains(p.id),
      orElse: () => carPaints.first,
    );
  }

  void equip(CarPaint p) {
    if (owned.contains(p.id)) prefs.setString('paint', p.id);
  }

  bool buyPaint(CarPaint p) {
    if (owned.contains(p.id) || coins < p.price) return false;
    coins -= p.price;
    prefs.setStringList('paints', [...owned.where((id) => id != 'gold'), p.id]);
    equip(p);
    return true;
  }

  int stock(Gadget g) => prefs.getInt('gadget.${g.id}') ?? 0;
  bool buyGadget(Gadget g) {
    if (coins < g.price) return false;
    coins -= g.price;
    prefs.setInt('gadget.${g.id}', stock(g) + 1);
    return true;
  }

  bool use(Gadget g) {
    if (stock(g) < 1) return false;
    prefs.setInt('gadget.${g.id}', stock(g) - 1);
    return true;
  }

  // Saves an escape and pays the prize: a base for the mission's difficulty
  // and 20 coins for each new star.
  ({int prize, int stars, int before, bool record}) escape(
    int level,
    double time,
  ) {
    final old = best(level);
    final before = stars(level);
    final record = old == null || time < old;
    if (record) prefs.setDouble('best$level', time);
    final after = stars(level);
    final prize = basePrize(missions[level]) + 20 * math.max(0, after - before).toInt();
    coins += prize;
    return (
      prize: prize,
      stars: missions[level].stars(time),
      before: before,
      record: record,
    );
  }
}
